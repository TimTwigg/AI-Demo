# Concept: Scoped Upload Semantics

## What It Is

The upload operation in `ZSNAP_CONFIG_MAINT` does **not** treat the CSV as a full replacement of the table. Instead, it applies a **scoped** change: only the `VARIABLE_NAME` values present in the uploaded CSV are considered for insert, update, or delete. All other rows in the database — those belonging to variable names not mentioned in the CSV — are left completely untouched.

## Why This Matters

Without scoped uploads, any team uploading their section of configuration would risk deleting rows owned by other teams if those rows were not included in the file. The scoped approach means each team can maintain their own slice of the configuration table independently.

**Example:**

| VARIABLE_NAME | SUB_CATEGORY | Owned by |
| ------------- | ------------ | -------- |
| `PRICING`     | `EU`         | Finance  |
| `PRICING`     | `US`         | Finance  |
| `SNAPSHOT`    | `DAILY`      | Ops      |
| `SNAPSHOT`    | `WEEKLY`     | Ops      |

If Finance uploads a CSV containing only `PRICING` rows, the `SNAPSHOT` rows are never evaluated and are never deleted — even if they are absent from the file.

## How It Is Implemented

The logic lives in `compare_data` (in `ZSNAP_CONFIG_MAINT_F02`):

1. Before comparing records, a sorted table of distinct `VARIABLE_NAME` values is built from the upload data:

    ```abap
    LOOP AT pt_upload_data INTO ls_upload.
    INSERT ls_upload-variable_name INTO TABLE lt_upload_varnames.
    ENDLOOP.
    ```

2. When scanning existing DB records for potential deletes, any record whose `VARIABLE_NAME` is **not** in `lt_upload_varnames` is skipped with `CONTINUE`:

    ```abap
    READ TABLE lt_upload_varnames
    WITH KEY table_line = ls_existing-variable_name
    TRANSPORTING NO FIELDS.
    IF sy-subrc <> 0.
    CONTINUE.  " Variable name not in upload, leave this record alone
    ENDIF.
    ```

Only after passing this check is the record evaluated for deletion (i.e. it has a variable name that was in the upload, but that specific key combination is absent from the upload data).

## What the Upload Can Do

For each `VARIABLE_NAME` present in the CSV:

| Scenario                                            | Action                     |
| --------------------------------------------------- | -------------------------- |
| Key exists in CSV and in DB, data changed           | UPDATE (delete + insert)   |
| Key exists in CSV and in DB, data unchanged         | No action                  |
| Key exists in CSV but not in DB                     | INSERT                     |
| Key exists in DB but not in CSV, same variable name | DELETE                     |
| Key exists in DB, variable name not in CSV          | **No action** (scoped out) |

## Common Mistakes to Avoid

- **Do not remove the `lt_upload_varnames` filter** in `compare_data`. Doing so would cause any CSV upload to delete all DB rows that are absent from the file, turning every upload into a full table replacement.
- **Do not infer from an empty CSV row being absent** that the whole variable name should be deleted. The filter acts at the `VARIABLE_NAME` level, not the individual record level.
- **Do not copy this logic** to the drop-table operation (`execute_drop_table`). The drop is intentionally unscoped — it deletes all records from the selected table after explicit confirmation.
