*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_SCI
*&---------------------------------------------------------------------*
*& Selection Screen Definition
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*

" Block 1: Table Selection
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_int RADIOBUTTON GROUP grp1 DEFAULT 'X' USER-COMMAND rad,
              p_usr RADIOBUTTON GROUP grp1.
SELECTION-SCREEN END OF BLOCK b1.

" Block 2: Action Selection
SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_down RADIOBUTTON GROUP grp2 DEFAULT 'X' USER-COMMAND rad2,
              p_up   RADIOBUTTON GROUP grp2,
              p_drop RADIOBUTTON GROUP grp2.
SELECTION-SCREEN END OF BLOCK b2.

" Block 3: CSV Delimiter
SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_delim TYPE char1 DEFAULT ',' OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b3.

" Block 4: File Path
SELECTION-SCREEN BEGIN OF BLOCK b4 WITH FRAME TITLE TEXT-004.
  PARAMETERS: p_file TYPE rlgrap-filename LOWER CASE MODIF ID upl.
SELECTION-SCREEN END OF BLOCK b4.

*----------------------------------------------------------------------*
* TEXT SYMBOLS
*----------------------------------------------------------------------*
* Define in SE61 or program text elements:
* TEXT-001: 'Table Selection'
* TEXT-002: 'Action Selection'
* TEXT-003: 'CSV Delimiter'
* TEXT-004: 'File Path'
*----------------------------------------------------------------------*