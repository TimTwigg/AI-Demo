# CLAUDE.md

**CRITICAL**: When answering questions about ABAP, you MUST read the documentation in `.claude/docs/` before examining source code. The docs contain design decisions and domain context that are not obvious from code alone.

## Project Overview

Configuration table maintenance report (`ZSNAP_CONFIG_MAINT`). Allows administrators to download, upload, and drop all records from two custom configuration tables (`ZSNAP_CONFIG` and `ZSNAP_USR_CONFIG`) via CSV files. Uploads include a change preview with colour-coded diff before any data is written.

## Tech Stack

- Language: ABAP 7.50+
- UI: Classic ALV (`REUSE_ALV_LIST_DISPLAY`) for change preview; `CL_GUI_FRONTEND_SERVICES` for file dialogs
- Database: SAP HANA (via Open SQL)
- Structure: Classic report with includes — no standalone class pool

## Program Structure (Includes)

| Include | Purpose |
| ---------------------------- | --------------------------------------- |
| `ZSNAP_CONFIG_MAINT_TOP` | Global type definitions and data |
| `ZSNAP_CONFIG_MAINT_CLS` | Local class definitions and implementations |
| `ZSNAP_CONFIG_MAINT_SCI` | Selection screen |
| `ZSNAP_CONFIG_MAINT_F01` | File operations (read/write CSV, F4 help, screen PBO/PAI) |
| `ZSNAP_CONFIG_MAINT_F02` | Data processing (upload/download/drop logic, CSV parsing, change comparison) |
| `ZSNAP_CONFIG_MAINT_F03` | Display and apply changes (ALV field catalog, DB writes) |

## Naming Conventions

- Reports: `Z` prefix, e.g. `ZSNAP_CONFIG_MAINT`
- Includes: report name + `_TOP` / `_CLS` / `_SCI` / `_F01` etc.
- Local classes: `lcl_` prefix, e.g. `lcl_data_manager`
- Variables: Hungarian notation — `lv_` local value, `lt_` local table, `ls_` local structure, `lo_` local object, `gv_` global value, `gt_` global table, `gs_` global structure, `pv_` / `pt_` / `ps_` subroutine parameters
- Types: `ty_` for structures, `tt_` for table types, `gc_` for constants

## Coding Standards

- Local classes for event handling and utility logic — no new global classes
- Subroutines (`FORM`/`ENDFORM`) for all procedural logic — consistent with existing include structure
- Always handle `SY-SUBRC` after database operations
- Always `COMMIT WORK` or `ROLLBACK WORK` after any write sequence
- No `SELECT *` except in `load_table_data` where full-row reads are required

## Architecture

See [.claude/docs/architecture.md](.claude/docs/architecture.md) for full details including the upload flow and component diagram.

**Critical**: The upload applies a **scoped** change — only `VARIABLE_NAME` values present in the CSV are affected. Existing records with other variable names are never touched. See [.claude/docs/scoped-upload.md](.claude/docs/scoped-upload.md) before modifying any upload logic.

## Do This

- Read `.claude/docs/` before modifying upload or comparison logic
- Follow the existing include structure — new file operations go in `_F01`, new data processing in `_F02`, new display/apply logic in `_F03`
- Set `LAST_CHANGED_BY` / `LAST_CHANGED_AT` only in `apply_changes`, never earlier in the pipeline
- Use `COMMIT WORK` / `ROLLBACK WORK` as a pair — never commit without a matching rollback path

## Don't Do This

- Don't change the update strategy from delete-then-insert to SQL `UPDATE` — see architecture doc for why
- Don't add direct DB writes outside of `apply_changes` / `execute_drop_table`
- Don't modify the scoped-upload logic to affect variable names not present in the CSV — this is intentional behaviour
- Don't use `CL_SALV_TABLE` for the change preview — the classic ALV is required for row colour coding via `LINE_COLOR`
