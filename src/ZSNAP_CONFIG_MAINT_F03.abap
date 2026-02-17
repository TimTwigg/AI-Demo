*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_F03
*&---------------------------------------------------------------------*
*& Forms - Display & Apply Changes
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form display_changes
*&---------------------------------------------------------------------*
*& Text: Display changes in ALV popup with statistics and buttons
*&---------------------------------------------------------------------*
FORM display_changes.
  DATA: lv_insert_cnt TYPE i,
        lv_update_cnt TYPE i,
        lv_delete_cnt TYPE i,
        lv_title      TYPE lvc_title,
        lv_answer     TYPE c.

  " Count changes by type
  LOOP AT gt_change_log ASSIGNING <fs_change>.
    CASE <fs_change>-change_type.
      WHEN gc_action_insert.
        ADD 1 TO lv_insert_cnt.
      WHEN gc_action_update.
        ADD 1 TO lv_update_cnt.
      WHEN gc_action_delete.
        ADD 1 TO lv_delete_cnt.
    ENDCASE.
  ENDLOOP.

  " Build title with statistics - THIS IS ON THE SAME SCREEN
  lv_title = |CHANGE PREVIEW - Inserts: { lv_insert_cnt } | &&
             |/ Updates: { lv_update_cnt } / Deletes: { lv_delete_cnt }|.

  " Display in ALV list with statistics in title and color coding
  PERFORM show_changes_list USING lv_title.

  CALL FUNCTION 'POPUP_TO_CONFIRM_STEP'
    EXPORTING
      titel          = 'Confirm Changes'
      textline1      = 'Do you want to apply these changes?'
      textline2      = |Inserts: { lv_insert_cnt } Updates: { lv_update_cnt } Deletes: { lv_delete_cnt }|
      cancel_display = ''
    IMPORTING
      answer         = lv_answer
    EXCEPTIONS
      OTHERS         = 1.

  IF sy-subrc = 0 AND lv_answer = 'J'.
    gv_user_confirmed = abap_true.
  ELSE.
    gv_user_confirmed = abap_false.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form show_changes_list
*&---------------------------------------------------------------------*
*& Text: Show changes in ALV list format with custom title and colors
*&---------------------------------------------------------------------*
FORM show_changes_list USING pv_title TYPE lvc_title.
  DATA: lt_fieldcat TYPE slis_t_fieldcat_alv,
        ls_layout   TYPE slis_layout_alv.

  " Build field catalog
  PERFORM build_classic_fieldcat CHANGING lt_fieldcat.

  " Set layout with title and color coding
  ls_layout-colwidth_optimize = 'X'.
  ls_layout-zebra = 'X'.
  ls_layout-window_titlebar = pv_title.
  ls_layout-info_fieldname = 'LINE_COLOR'.  " Enable color coding

  " Display using classic ALV list
  CALL FUNCTION 'REUSE_ALV_LIST_DISPLAY'
    EXPORTING
      i_callback_program    = sy-repid
      is_layout             = ls_layout
      it_fieldcat           = lt_fieldcat
      i_screen_start_column = 5
      i_screen_start_line   = 3
      i_screen_end_column   = 120
      i_screen_end_line     = 20
    TABLES
      t_outtab              = gt_change_log
    EXCEPTIONS
      program_error         = 1
      OTHERS                = 2.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_classic_fieldcat
*&---------------------------------------------------------------------*
*& Text: Build field catalog for classic ALV with color coding
*&---------------------------------------------------------------------*
FORM build_classic_fieldcat CHANGING pt_fieldcat TYPE slis_t_fieldcat_alv.
  DATA: ls_fieldcat TYPE slis_fieldcat_alv.

  CLEAR pt_fieldcat.

  " Change Type - with emphasis
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'CHANGE_TYPE'.
  ls_fieldcat-seltext_s = 'Action'.
  ls_fieldcat-seltext_m = 'Change Type'.
  ls_fieldcat-seltext_l = 'Change Type'.
  ls_fieldcat-outputlen = 10.
  ls_fieldcat-col_pos = 1.
  ls_fieldcat-emphasize = 'C110'.  " Color coding
  APPEND ls_fieldcat TO pt_fieldcat.

  " Record ID
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'RECORD_ID'.
  ls_fieldcat-seltext_s = 'Rec ID'.
  ls_fieldcat-seltext_m = 'Record ID'.
  ls_fieldcat-seltext_l = 'Record ID'.
  ls_fieldcat-outputlen = 10.
  ls_fieldcat-col_pos = 2.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Variable Name
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'VARIABLE_NAME'.
  ls_fieldcat-seltext_s = 'Variable'.
  ls_fieldcat-seltext_m = 'Variable Name'.
  ls_fieldcat-seltext_l = 'Variable Name'.
  ls_fieldcat-outputlen = 30.
  ls_fieldcat-col_pos = 3.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Sub Category
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'SUB_CATEGORY'.
  ls_fieldcat-seltext_s = 'Sub Cat'.
  ls_fieldcat-seltext_m = 'Sub Category'.
  ls_fieldcat-seltext_l = 'Sub Category'.
  ls_fieldcat-outputlen = 30.
  ls_fieldcat-col_pos = 4.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Text Attr 1
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_TEXT_ATTR1'.
  ls_fieldcat-seltext_s = 'Old Txt1'.
  ls_fieldcat-seltext_m = 'Old Text Attr 1'.
  ls_fieldcat-seltext_l = 'Old Text Attribute 1'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 5.
  APPEND ls_fieldcat TO pt_fieldcat.

  " New Text Attr 1
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'NEW_TEXT_ATTR1'.
  ls_fieldcat-seltext_s = 'New Txt1'.
  ls_fieldcat-seltext_m = 'New Text Attr 1'.
  ls_fieldcat-seltext_l = 'New Text Attribute 1'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 6.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Text Attr 2
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_TEXT_ATTR2'.
  ls_fieldcat-seltext_s = 'Old Txt2'.
  ls_fieldcat-seltext_m = 'Old Text Attr 2'.
  ls_fieldcat-seltext_l = 'Old Text Attribute 2'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 7.
  APPEND ls_fieldcat TO pt_fieldcat.

  " New Text Attr 2
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'NEW_TEXT_ATTR2'.
  ls_fieldcat-seltext_s = 'New Txt2'.
  ls_fieldcat-seltext_m = 'New Text Attr 2'.
  ls_fieldcat-seltext_l = 'New Text Attribute 2'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 8.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Number Attr
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_NUMBER_ATTR'.
  ls_fieldcat-seltext_s = 'Old Num'.
  ls_fieldcat-seltext_m = 'Old Number Attr'.
  ls_fieldcat-seltext_l = 'Old Number Attribute'.
  ls_fieldcat-outputlen = 15.
  ls_fieldcat-col_pos = 9.
  APPEND ls_fieldcat TO pt_fieldcat.

  " New Number Attr
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'NEW_NUMBER_ATTR'.
  ls_fieldcat-seltext_s = 'New Num'.
  ls_fieldcat-seltext_m = 'New Number Attr'.
  ls_fieldcat-seltext_l = 'New Number Attribute'.
  ls_fieldcat-outputlen = 15.
  ls_fieldcat-col_pos = 10.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Description
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_DESCRIPTION'.
  ls_fieldcat-seltext_s = 'Old Desc'.
  ls_fieldcat-seltext_m = 'Old Description'.
  ls_fieldcat-seltext_l = 'Old Description'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 11.
  APPEND ls_fieldcat TO pt_fieldcat.

  " New Description
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'NEW_DESCRIPTION'.
  ls_fieldcat-seltext_s = 'New Desc'.
  ls_fieldcat-seltext_m = 'New Description'.
  ls_fieldcat-seltext_l = 'New Description'.
  ls_fieldcat-outputlen = 50.
  ls_fieldcat-col_pos = 12.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Changed By
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_CHANGED_BY'.
  ls_fieldcat-seltext_s = 'Chg By'.
  ls_fieldcat-seltext_m = 'Changed By'.
  ls_fieldcat-seltext_l = 'Last Changed By'.
  ls_fieldcat-outputlen = 12.
  ls_fieldcat-col_pos = 13.
  APPEND ls_fieldcat TO pt_fieldcat.

  " Old Changed At
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = 'OLD_CHANGED_AT'.
  ls_fieldcat-seltext_s = 'Chg At'.
  ls_fieldcat-seltext_m = 'Changed At'.
  ls_fieldcat-seltext_l = 'Last Changed At'.
  ls_fieldcat-outputlen = 20.
  ls_fieldcat-col_pos = 14.
  APPEND ls_fieldcat TO pt_fieldcat.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form apply_changes
*&---------------------------------------------------------------------*
*& Text: Apply confirmed changes to database
*&---------------------------------------------------------------------*
FORM apply_changes.
  DATA: lv_timestamp  TYPE timestamp,
        lv_insert_cnt TYPE i,
        lv_update_cnt TYPE i,
        lv_delete_cnt TYPE i,
        lv_msg        TYPE string,
        lt_insert     TYPE tt_config,
        lt_update     TYPE tt_config,
        ls_config     TYPE ty_config,
        lv_error      TYPE abap_bool.

  GET TIME STAMP FIELD lv_timestamp.
  lv_error = abap_false.

  " Process each change
  LOOP AT gt_change_log ASSIGNING <fs_change>.
    CLEAR ls_config.

    ls_config-mandt = sy-mandt.
    ls_config-record_id = <fs_change>-record_id.
    ls_config-variable_name = <fs_change>-variable_name.
    ls_config-sub_category = <fs_change>-sub_category.

    CASE <fs_change>-change_type.
      WHEN gc_action_insert.
        " Prepare for insert
        ls_config-text_attribute1 = <fs_change>-new_text_attr1.
        ls_config-text_attribute2 = <fs_change>-new_text_attr2.
        ls_config-number_attribute = <fs_change>-new_number_attr.
        ls_config-description = <fs_change>-new_description.
        ls_config-last_changed_by = sy-uname.
        ls_config-last_changed_at = lv_timestamp.
        APPEND ls_config TO lt_insert.
        ADD 1 TO lv_insert_cnt.

      WHEN gc_action_update.
        " Prepare for update (delete + insert)
        ls_config-text_attribute1 = <fs_change>-new_text_attr1.
        ls_config-text_attribute2 = <fs_change>-new_text_attr2.
        ls_config-number_attribute = <fs_change>-new_number_attr.
        ls_config-description = <fs_change>-new_description.
        ls_config-last_changed_by = sy-uname.
        ls_config-last_changed_at = lv_timestamp.
        APPEND ls_config TO lt_update.
        ADD 1 TO lv_update_cnt.

      WHEN gc_action_delete.
        " Delete immediately using all 3 key fields
        PERFORM delete_record USING <fs_change>-record_id
                                    <fs_change>-variable_name
                                    <fs_change>-sub_category.
        IF sy-subrc <> 0.
          lv_error = abap_true.
        ENDIF.
        ADD 1 TO lv_delete_cnt.
    ENDCASE.
  ENDLOOP.

  " Process updates (delete old records first using all 3 keys)
  LOOP AT lt_update INTO ls_config.
    PERFORM delete_record USING ls_config-record_id
                                ls_config-variable_name
                                ls_config-sub_category.
    IF sy-subrc <> 0.
      lv_error = abap_true.
    ENDIF.
  ENDLOOP.

  " Insert all new/updated records
  DATA: lt_all_inserts TYPE tt_config.
  APPEND LINES OF lt_insert TO lt_all_inserts.
  APPEND LINES OF lt_update TO lt_all_inserts.

  IF lt_all_inserts IS NOT INITIAL.
    PERFORM insert_records USING lt_all_inserts.
    IF sy-subrc <> 0.
      lv_error = abap_true.
    ENDIF.
  ENDIF.

  " Check success and commit/rollback
  IF lv_error = abap_false.
    COMMIT WORK.
    lv_msg = |Changes applied successfully: { lv_insert_cnt } inserted, |
          && |{ lv_update_cnt } updated, { lv_delete_cnt } deleted|.
    MESSAGE lv_msg TYPE 'S'.
  ELSE.
    ROLLBACK WORK.
    MESSAGE 'Error applying changes to database' TYPE 'E'.
  ENDIF.

  " Clear change log
  CLEAR gt_change_log.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form delete_record
*&---------------------------------------------------------------------*
*& Text: Delete a single record by RECORD_ID + VARIABLE_NAME + SUB_CATEGORY
*&---------------------------------------------------------------------*
FORM delete_record
  USING pv_record_id TYPE i
        pv_variable_name TYPE char30
        pv_sub_category TYPE char30.

  IF p_int = abap_true.
    DELETE FROM zsnap_config
      WHERE record_id = pv_record_id
        AND variable_name = pv_variable_name
        AND sub_category = pv_sub_category.
  ELSE.
    DELETE FROM zsnap_usr_config
      WHERE record_id = pv_record_id
        AND variable_name = pv_variable_name
        AND sub_category = pv_sub_category.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form insert_records
*&---------------------------------------------------------------------*
*& Text: Insert multiple records into database
*&---------------------------------------------------------------------*
FORM insert_records
  USING pt_config TYPE tt_config.

  IF p_int = abap_true.
    DATA: lt_zsnap_insert TYPE tt_zsnap_config,
          ls_zsnap        TYPE zsnap_config.

    LOOP AT pt_config INTO DATA(ls_config).
      CLEAR ls_zsnap.
      MOVE-CORRESPONDING ls_config TO ls_zsnap.
      APPEND ls_zsnap TO lt_zsnap_insert.
    ENDLOOP.

    IF lt_zsnap_insert IS NOT INITIAL.
      INSERT zsnap_config FROM TABLE lt_zsnap_insert.
    ENDIF.

  ELSE.
    DATA: lt_zsnap_usr_insert TYPE tt_zsnap_usr_config,
          ls_zsnap_usr        TYPE zsnap_usr_config.

    LOOP AT pt_config INTO ls_config.
      CLEAR ls_zsnap_usr.
      MOVE-CORRESPONDING ls_config TO ls_zsnap_usr.
      APPEND ls_zsnap_usr TO lt_zsnap_usr_insert.
    ENDLOOP.

    IF lt_zsnap_usr_insert IS NOT INITIAL.
      INSERT zsnap_usr_config FROM TABLE lt_zsnap_usr_insert.
    ENDIF.
  ENDIF.
ENDFORM.