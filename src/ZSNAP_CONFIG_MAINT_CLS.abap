*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_CLS
*&---------------------------------------------------------------------*
*& Class Definitions
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* CLASS lcl_alv_event_handler DEFINITION
*----------------------------------------------------------------------*
* Event handler for ALV Grid toolbar and user commands
*----------------------------------------------------------------------*
CLASS lcl_alv_event_handler DEFINITION.
  PUBLIC SECTION.
    METHODS:
      handle_toolbar
        FOR EVENT toolbar OF cl_gui_alv_grid
        IMPORTING e_object e_interactive,
      handle_user_command
        FOR EVENT user_command OF cl_gui_alv_grid
        IMPORTING e_ucomm.
ENDCLASS.

*----------------------------------------------------------------------*
* CLASS lcl_alv_event_handler IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_alv_event_handler IMPLEMENTATION.
  METHOD handle_toolbar.
    DATA: ls_toolbar TYPE stb_button.

    " Add separator
    CLEAR ls_toolbar.
    ls_toolbar-butn_type = 3.  " Separator
    APPEND ls_toolbar TO e_object->mt_toolbar.

    " Add Confirm button
    CLEAR ls_toolbar.
    ls_toolbar-function  = 'CONFIRM'.
    ls_toolbar-icon      = '@01@'.  " Green checkmark
    ls_toolbar-quickinfo = 'Confirm and Apply Changes'.
    ls_toolbar-text      = 'Confirm & Apply'.
    ls_toolbar-butn_type = 0.       " Normal button
    APPEND ls_toolbar TO e_object->mt_toolbar.

    " Add Cancel button
    CLEAR ls_toolbar.
    ls_toolbar-function  = 'CANCEL'.
    ls_toolbar-icon      = '@02@'.  " Red X
    ls_toolbar-quickinfo = 'Cancel without Applying Changes'.
    ls_toolbar-text      = 'Cancel'.
    ls_toolbar-butn_type = 0.       " Normal button
    APPEND ls_toolbar TO e_object->mt_toolbar.
  ENDMETHOD.

  METHOD handle_user_command.
    CASE e_ucomm.
      WHEN 'CONFIRM'.
        " User confirmed - set flag and leave screen
        gv_user_confirmed = abap_true.
        LEAVE TO SCREEN 0.

      WHEN 'CANCEL'.
        " User cancelled - set flag and leave screen
        gv_user_confirmed = abap_false.
        LEAVE TO SCREEN 0.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
* CLASS lcl_data_manager DEFINITION
*----------------------------------------------------------------------*
* Business logic for data operations
*----------------------------------------------------------------------*
CLASS lcl_data_manager DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS:
      " Check if record has data changes (excluding timestamps)
      has_data_changed
        IMPORTING
          is_old TYPE ty_config
          is_new TYPE ty_config
        RETURNING
          VALUE(rv_changed) TYPE abap_bool,

      " Get current table name as string
      get_table_name
        IMPORTING
          iv_is_internal TYPE abap_bool
        RETURNING
          VALUE(rv_table_name) TYPE string.
ENDCLASS.

*----------------------------------------------------------------------*
* CLASS lcl_data_manager IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_data_manager IMPLEMENTATION.
  METHOD has_data_changed.
    " Compare all data fields except key fields and timestamps
    " Key fields: RECORD_ID, VARIABLE_NAME, SUB_CATEGORY (already matched)
    " Excluded: LAST_CHANGED_BY, LAST_CHANGED_AT (set automatically)
    IF is_old-text_attribute1 <> is_new-text_attribute1 OR
       is_old-text_attribute2 <> is_new-text_attribute2 OR
       is_old-number_attribute <> is_new-number_attribute OR
       is_old-description <> is_new-description.
      rv_changed = abap_true.
    ELSE.
      rv_changed = abap_false.
    ENDIF.
  ENDMETHOD.

  METHOD get_table_name.
    IF iv_is_internal = abap_true.
      rv_table_name = 'ZSNAP_CONFIG'.
    ELSE.
      rv_table_name = 'ZSNAP_USR_CONFIG'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.