# Documentation Index

This directory contains reference documentation for `ZSNAP_CONFIG_MAINT`. Claude Code is instructed (via `CLAUDE.md`) to read these docs before examining source code.

## Documents

| Document                             | Purpose                                                                                          |
| ------------------------------------ | ------------------------------------------------------------------------------------------------ |
| [architecture.md](architecture.md)   | Include structure, upload flow diagram, local classes, and key design decisions                  |
| [scoped-upload.md](scoped-upload.md) | Concept note on scoped upload semantics — critical reading before modifying any comparison logic |

## Why Docs Live Here

The `.claude/docs/` directory is read by Claude Code as project context. Placing architectural and concept documentation here ensures that Claude understands _why_ the code is structured the way it is before suggesting changes — not just _what_ the code does.

This is particularly important for ABAP projects where:

- Code lives in an SAP system, not in local files — the local source files are reference copies
- Non-obvious design decisions (like scoped uploads) look like bugs if encountered without context
- SAP-specific patterns (transaction codes, transport management, ALV variants) carry implicit constraints not visible in the code alone
