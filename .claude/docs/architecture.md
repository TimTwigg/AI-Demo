# Architecture: ZSNAP_CONFIG_MAINT

## Overview

Classic ABAP executable report that maintains two custom configuration tables (`ZSNAP_CONFIG` and `ZSNAP_USR_CONFIG`) via CSV upload/download. The report is structured using includes — one main program and six includes — with local classes providing event handling and utility logic.

## Include Structure

```text
ZSNAP_CONFIG_MAINT (main)
│
├── ZSNAP_CONFIG_MAINT_TOP   Global types, constants, data declarations
├── ZSNAP_CONFIG_MAINT_CLS   Local class definitions (event handler, data manager)
├── ZSNAP_CONFIG_MAINT_SCI   Selection screen (4 blocks: table, action, delimiter, file)
├── ZSNAP_CONFIG_MAINT_F01   File operations  (F4 help, PBO/PAI, GUI upload/download)
├── ZSNAP_CONFIG_MAINT_F02   Data processing  (upload/download/drop, CSV parse, diff)
└── ZSNAP_CONFIG_MAINT_F03   Display & apply  (ALV field catalog, DB writes)
```

## Upload Flow

```text
START-OF-SELECTION (p_up)
        │
        ▼
  read_csv_file           ← CL_GUI_FRONTEND_SERVICES=>GUI_UPLOAD (ASC)
        │
        ▼
  parse_csv_data          ← Splits each line by delimiter; handles MANDT column presence
        │
        ▼
  check_upload_duplicates ← Warns if same key appears more than once in the file
        │
        ▼
  compare_data            ← Loads current DB rows; builds gt_change_log (INSERT/UPDATE/DELETE)
        │                    SCOPED: only VARIABLE_NAMEs present in CSV are evaluated
        ▼
  display_changes         ← REUSE_ALV_LIST_DISPLAY with colour-coded rows + stats in title
        │
        ▼
  POPUP_TO_CONFIRM_STEP   ← User confirms or cancels
        │
   [confirmed]
        ▼
  apply_changes           ← Processes gt_change_log; DELETE then INSERT for updates; COMMIT/ROLLBACK
```

## Local Classes

### `lcl_alv_event_handler`

Handles the `CL_GUI_ALV_GRID` `toolbar` and `user_command` events. Adds **Confirm & Apply** and **Cancel** buttons to the ALV toolbar. On button press, sets `gv_user_confirmed` and calls `LEAVE TO SCREEN 0` to return control to the calling form.

### `lcl_data_manager`

Static utility class with two methods:

| Method             | Purpose                                                                 |
| ------------------ | ----------------------------------------------------------------------- |
| `has_data_changed` | Compares two `ty_config` structures, ignoring key fields and timestamps |
| `get_table_name`   | Returns `'ZSNAP_CONFIG'` or `'ZSNAP_USR_CONFIG'` as a string            |

## Design Decisions

### Why Delete-Then-Insert for Updates?

Updates are implemented as a delete of the old record followed by an insert of the new record, rather than a SQL `UPDATE` statement. This is because the composite key (`RECORD_ID` + `VARIABLE_NAME` + `SUB_CATEGORY`) means a standard `UPDATE ... WHERE key = ...` would need all three key fields explicitly set anyway. The delete-then-insert approach also ensures `LAST_CHANGED_BY` and `LAST_CHANGED_AT` are always written fresh at apply time via a single code path, with no risk of partial timestamp updates.

### Why Classic ALV, Not CL_SALV_TABLE?

Row colour coding in `CL_SALV_TABLE` requires the `CL_SALV_FUNCTIONAL_SETTINGS` colour API, which does not support the simple `LINE_COLOR` field-based approach. The classic `REUSE_ALV_LIST_DISPLAY` function module supports the `INFO_FIELDNAME` layout option, which reads a colour code directly from a field in the output table (`C510` = green, `C310` = yellow, `C610` = red). This is simpler and sufficient for a preview display.

### Why Scoped Upload?

The upload intentionally only evaluates `VARIABLE_NAME` values that appear in the CSV. Records with other variable names in the database are left completely untouched. This allows a team to own a subset of configuration rows and upload changes to just their section without risk of accidentally deleting another team's rows. See [scoped-upload.md](scoped-upload.md) for a full explanation.

### Timestamps

`LAST_CHANGED_BY` and `LAST_CHANGED_AT` are never stored in the change log and are never copied from the CSV. They are set exclusively in `apply_changes` using `SY-UNAME` and `GET TIME STAMP FIELD` at the moment of writing. This prevents stale or user-supplied timestamps from reaching the database.

## Database Tables

| Table              | Description                          |
| ------------------ | ------------------------------------ |
| `ZSNAP_CONFIG`     | Internal (system-wide) configuration |
| `ZSNAP_USR_CONFIG` | User-level configuration overrides   |

Both share the same logical structure (`ty_config`) and are accessed through the same upload/download logic, selected by the `p_int` / `p_usr` radio buttons on the selection screen.
