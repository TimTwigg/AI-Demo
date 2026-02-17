*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_F02
*&---------------------------------------------------------------------*
*& Forms - Data Processing
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form execute_download
*&---------------------------------------------------------------------*
*& Text: Execute download operation
*&---------------------------------------------------------------------*
FORM execute_download.
  DATA: lt_csv_data TYPE TABLE OF string,
        lv_filename TYPE string,
        lv_count    TYPE i,
        lv_msg      TYPE string.

  " Load data from database
  PERFORM load_table_data.

  " Check if table has data
  IF gt_config IS INITIAL.
    MESSAGE 'No data found in selected table to download' TYPE 'I'.
    RETURN.
  ENDIF.

  " Convert to CSV format
  PERFORM convert_to_csv CHANGING lt_csv_data.

  " Prompt for file path in download mode
  PERFORM f4_file_path.

  IF p_file IS NOT INITIAL.
    lv_filename = p_file.

    " Write CSV file
    PERFORM write_csv_file USING lv_filename lt_csv_data.

    " Success message
    lv_count = lines( gt_config ).
    lv_msg = |Successfully downloaded { lv_count } records to { p_file } |
          && |using '{ gv_delimiter }' as delimiter|.
    MESSAGE lv_msg TYPE 'S'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form execute_upload
*&---------------------------------------------------------------------*
*& Text: Execute upload operation with change preview
*&---------------------------------------------------------------------*
FORM execute_upload.
  DATA: lt_csv_data   TYPE TABLE OF string,
        lt_upload_data TYPE tt_config,
        lv_filename   TYPE string,
        lv_duplicates TYPE i.

  lv_filename = p_file.

  " Read CSV file
  PERFORM read_csv_file USING lv_filename CHANGING lt_csv_data.

  IF lt_csv_data IS INITIAL.
    MESSAGE 'File is empty' TYPE 'E'.
    RETURN.
  ENDIF.

  " Parse CSV data
  PERFORM parse_csv_data
    USING    lt_csv_data
    CHANGING lt_upload_data.

  IF lt_upload_data IS INITIAL.
    MESSAGE 'No valid data found in file' TYPE 'E'.
    RETURN.
  ENDIF.

  " Check for duplicates in upload file
  PERFORM check_upload_duplicates
    USING    lt_upload_data
    CHANGING lv_duplicates.

  IF lv_duplicates > 0.
    MESSAGE |Warning: { lv_duplicates } duplicate key(s) found in upload file. Only last occurrence will be used.| TYPE 'I'.
  ENDIF.

  " Compare and build change log
  PERFORM compare_data
    USING lt_upload_data.

  " Check if there are changes
  IF gt_change_log IS INITIAL.
    MESSAGE 'No changes detected. All records are identical to existing data.' TYPE 'S'.
    RETURN.
  ENDIF.

  " Display changes and get user confirmation
  gv_user_confirmed = abap_false.
  PERFORM display_changes.

  " Apply changes if confirmed
  IF gv_user_confirmed = abap_true.
    PERFORM apply_changes.
  ELSE.
    MESSAGE 'Upload cancelled by user' TYPE 'S'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form execute_drop_table
*&---------------------------------------------------------------------*
*& Text: Execute drop table operation with confirmation
*&---------------------------------------------------------------------*
FORM execute_drop_table.
  DATA: lv_answer     TYPE c,
        lv_table_name TYPE string,
        lv_count      TYPE i,
        lv_msg        TYPE string.

  " Get table name and count
  lv_table_name = lcl_data_manager=>get_table_name( p_int ).

  IF p_int = abap_true.
    SELECT COUNT(*) FROM zsnap_config INTO lv_count.
  ELSE.
    SELECT COUNT(*) FROM zsnap_usr_config INTO lv_count.
  ENDIF.

  " Confirmation popup
  CALL FUNCTION 'POPUP_TO_CONFIRM'
    EXPORTING
      titlebar              = 'Confirm Table Drop'
      text_question         = |Are you sure you want to delete ALL { lv_count } |
                           && |records from { lv_table_name }?|
      text_button_1         = 'Yes'
      text_button_2         = 'No'
      default_button        = '2'
      display_cancel_button = 'X'
    IMPORTING
      answer                = lv_answer
    EXCEPTIONS
      text_not_found        = 1
      OTHERS                = 2.

  IF sy-subrc <> 0 OR lv_answer <> '1'.
    MESSAGE 'Table drop cancelled' TYPE 'S'.
    RETURN.
  ENDIF.

  " Delete all records
  IF p_int = abap_true.
    DELETE FROM zsnap_config.
  ELSE.
    DELETE FROM zsnap_usr_config.
  ENDIF.

  IF sy-subrc = 0.
    COMMIT WORK.
    lv_msg = |Successfully deleted { lv_count } records from { lv_table_name }|.
    MESSAGE lv_msg TYPE 'S'.
  ELSE.
    ROLLBACK WORK.
    MESSAGE 'Error dropping table' TYPE 'E'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form load_table_data
*&---------------------------------------------------------------------*
*& Text: Load data from selected database table
*&---------------------------------------------------------------------*
FORM load_table_data.
  CLEAR: gt_config, gt_zsnap, gt_zsnap_usr.

  IF p_int = abap_true.
    SELECT * FROM zsnap_config INTO TABLE gt_zsnap.
    LOOP AT gt_zsnap INTO DATA(ls_zsnap).
      CLEAR gs_config.
      MOVE-CORRESPONDING ls_zsnap TO gs_config.
      APPEND gs_config TO gt_config.
    ENDLOOP.
  ELSE.
    SELECT * FROM zsnap_usr_config INTO TABLE gt_zsnap_usr.
    LOOP AT gt_zsnap_usr INTO DATA(ls_zsnap_usr).
      CLEAR gs_config.
      MOVE-CORRESPONDING ls_zsnap_usr TO gs_config.
      APPEND gs_config TO gt_config.
    ENDLOOP.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form convert_to_csv
*&---------------------------------------------------------------------*
*& Text: Convert internal table to CSV format
*&---------------------------------------------------------------------*
FORM convert_to_csv CHANGING pt_csv_data TYPE STANDARD TABLE.
  DATA: lv_csv_line TYPE string,
        lv_header   TYPE string.

  CLEAR pt_csv_data.

  " Create CSV header
  CONCATENATE 'RECORD_ID' gv_delimiter
              'VARIABLE_NAME' gv_delimiter
              'SUB_CATEGORY' gv_delimiter
              'TEXT_ATTRIBUTE1' gv_delimiter
              'TEXT_ATTRIBUTE2' gv_delimiter
              'NUMBER_ATTRIBUTE' gv_delimiter
              'DESCRIPTION' gv_delimiter
              'LAST_CHANGED_BY' gv_delimiter
              'LAST_CHANGED_AT'
         INTO lv_header.
  APPEND lv_header TO pt_csv_data.

  " Convert data rows
  LOOP AT gt_config INTO gs_config.
    PERFORM format_csv_line
      USING    gs_config
      CHANGING lv_csv_line.
    APPEND lv_csv_line TO pt_csv_data.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form format_csv_line
*&---------------------------------------------------------------------*
*& Text: Format a single config record as CSV line
*&---------------------------------------------------------------------*
FORM format_csv_line
  USING    is_config TYPE ty_config
  CHANGING pv_csv_line TYPE string.

  DATA: lv_record_id_str   TYPE string,
        lv_number_str      TYPE string,
        lv_timestamp_str   TYPE string,
        lv_desc_formatted  TYPE string.

  " Convert fields to strings
  lv_record_id_str = is_config-record_id.
  CONDENSE lv_record_id_str.

  lv_number_str = is_config-number_attribute.
  CONDENSE lv_number_str.

  lv_timestamp_str = is_config-last_changed_at.

  " Handle description - add quotes if contains delimiter
  lv_desc_formatted = is_config-description.
  IF lv_desc_formatted CS gv_delimiter.
    CONCATENATE '"' lv_desc_formatted '"' INTO lv_desc_formatted.
  ENDIF.

  " Build CSV line
  CONCATENATE lv_record_id_str gv_delimiter
              is_config-variable_name gv_delimiter
              is_config-sub_category gv_delimiter
              is_config-text_attribute1 gv_delimiter
              is_config-text_attribute2 gv_delimiter
              lv_number_str gv_delimiter
              lv_desc_formatted gv_delimiter
              is_config-last_changed_by gv_delimiter
              lv_timestamp_str
         INTO pv_csv_line.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form parse_csv_data
*&---------------------------------------------------------------------*
*& Text: Parse CSV data into internal table
*&---------------------------------------------------------------------*
FORM parse_csv_data
  USING    pt_csv_data TYPE STANDARD TABLE
  CHANGING pt_upload_data TYPE tt_config.

  DATA: lv_csv_line      TYPE string,
        lt_fields        TYPE TABLE OF string,
        lv_field         TYPE string,
        ls_upload        TYPE ty_config,
        lv_has_mandt     TYPE abap_bool,
        lv_start_index   TYPE i,
        lv_offset        TYPE i,
        lv_timestamp     TYPE timestamp,
        lv_errors        TYPE i.

  CLEAR pt_upload_data.
  GET TIME STAMP FIELD lv_timestamp.

  " Check header for MANDT column
  READ TABLE pt_csv_data INTO lv_csv_line INDEX 1.
  IF sy-subrc = 0.
    IF lv_csv_line CS 'MANDT'.
      lv_has_mandt = abap_true.
      lv_start_index = 2.
    ELSEIF lv_csv_line CS 'RECORD_ID'.
      lv_start_index = 2.
    ELSE.
      lv_start_index = 1.
    ENDIF.
  ENDIF.

  " Process data lines
  LOOP AT pt_csv_data INTO lv_csv_line FROM lv_start_index.
    IF lv_csv_line IS INITIAL.
      CONTINUE.
    ENDIF.

    CLEAR: ls_upload, lt_fields.
    SPLIT lv_csv_line AT gv_delimiter INTO TABLE lt_fields.

    " Determine field offset
    IF lv_has_mandt = abap_true.
      lv_offset = 1.
    ELSE.
      lv_offset = 0.
    ENDIF.

    " Parse fields
    PERFORM parse_csv_fields
      USING    lt_fields
               lv_offset
               lv_timestamp
      CHANGING ls_upload.

    " Validate and append
    IF ls_upload-record_id IS NOT INITIAL AND
       ls_upload-variable_name IS NOT INITIAL AND
       ls_upload-sub_category IS NOT INITIAL.
      ls_upload-mandt = sy-mandt.
      APPEND ls_upload TO pt_upload_data.
    ELSE.
      ADD 1 TO lv_errors.
    ENDIF.
  ENDLOOP.

  IF lv_errors > 0.
    MESSAGE |{ lv_errors } records skipped due to validation errors| TYPE 'I'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form parse_csv_fields
*&---------------------------------------------------------------------*
*& Text: Parse individual fields from CSV line
*&---------------------------------------------------------------------*
FORM parse_csv_fields
  USING    pt_fields TYPE STANDARD TABLE
           pv_offset TYPE i
           pv_timestamp TYPE timestamp
  CHANGING ps_upload TYPE ty_config.

  DATA: lv_field TYPE string.

  " Record ID
  READ TABLE pt_fields INTO lv_field INDEX ( 1 + pv_offset ).
  IF sy-subrc = 0.
    ps_upload-record_id = lv_field.
  ENDIF.

  " Variable Name
  READ TABLE pt_fields INTO lv_field INDEX ( 2 + pv_offset ).
  IF sy-subrc = 0.
    ps_upload-variable_name = lv_field.
    CONDENSE ps_upload-variable_name.
  ENDIF.

  " Sub Category
  READ TABLE pt_fields INTO lv_field INDEX ( 3 + pv_offset ).
  IF sy-subrc = 0.
    ps_upload-sub_category = lv_field.
    CONDENSE ps_upload-sub_category.
  ENDIF.

  " Text Attribute 1
  READ TABLE pt_fields INTO lv_field INDEX ( 4 + pv_offset ).
  IF sy-subrc = 0.
    ps_upload-text_attribute1 = lv_field.
    CONDENSE ps_upload-text_attribute1.
  ENDIF.

  " Text Attribute 2
  READ TABLE pt_fields INTO lv_field INDEX ( 5 + pv_offset ).
  IF sy-subrc = 0.
    ps_upload-text_attribute2 = lv_field.
    CONDENSE ps_upload-text_attribute2.
  ENDIF.

  " Number Attribute
  READ TABLE pt_fields INTO lv_field INDEX ( 6 + pv_offset ).
  IF sy-subrc = 0.
    REPLACE ALL OCCURRENCES OF ',' IN lv_field WITH '.'.
    CONDENSE lv_field.
    ps_upload-number_attribute = lv_field.
  ENDIF.

  " Description
  READ TABLE pt_fields INTO lv_field INDEX ( 7 + pv_offset ).
  IF sy-subrc = 0.
    REPLACE ALL OCCURRENCES OF '"' IN lv_field WITH ''.
    ps_upload-description = lv_field.
    CONDENSE ps_upload-description.
  ENDIF.

  " DO NOT set change tracking fields here - they should only be set
  " when actually inserting/updating records
  " ps_upload-last_changed_by and ps_upload-last_changed_at will be
  " set in apply_changes form
ENDFORM.

*&---------------------------------------------------------------------*
*& Form check_upload_duplicates
*&---------------------------------------------------------------------*
*& Text: Check for duplicate keys in upload data
*&---------------------------------------------------------------------*
FORM check_upload_duplicates
  USING    pt_upload_data TYPE tt_config
  CHANGING pv_duplicates TYPE i.

  DATA: lt_sorted TYPE tt_config,
        ls_current TYPE ty_config,
        ls_previous TYPE ty_config,
        lv_index TYPE i.

  CLEAR pv_duplicates.
  lt_sorted = pt_upload_data.

  " Sort by key fields
  SORT lt_sorted BY record_id variable_name sub_category.

  " Check for duplicates
  LOOP AT lt_sorted INTO ls_current.
    lv_index = sy-tabix.
    IF lv_index > 1.
      IF ls_current-record_id = ls_previous-record_id AND
         ls_current-variable_name = ls_previous-variable_name AND
         ls_current-sub_category = ls_previous-sub_category.
        ADD 1 TO pv_duplicates.
      ENDIF.
    ENDIF.
    ls_previous = ls_current.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form compare_data
*&---------------------------------------------------------------------*
*& Text: Compare upload data with existing data and build change log
*&      Matching by: RECORD_ID + VARIABLE_NAME + SUB_CATEGORY
*&      Only VARIABLE_NAMEs present in the upload are affected -
*&      existing records with other VARIABLE_NAMEs remain untouched.
*&---------------------------------------------------------------------*
FORM compare_data
  USING pt_upload_data TYPE tt_config.

  DATA: lt_existing       TYPE tt_config,
        ls_existing       TYPE ty_config,
        ls_upload         TYPE ty_config,
        ls_change         TYPE ty_change_log,
        lv_found          TYPE abap_bool,
        lt_upload_varnames TYPE SORTED TABLE OF char30 WITH UNIQUE KEY table_line.

  CLEAR gt_change_log.

  " Collect distinct VARIABLE_NAME values from upload data
  " Only these variable names will be affected by the upload
  LOOP AT pt_upload_data INTO ls_upload.
    INSERT ls_upload-variable_name INTO TABLE lt_upload_varnames.
  ENDLOOP.

  " Load existing data
  PERFORM load_table_data.
  lt_existing = gt_config.

  " Check for INSERTS and UPDATES
  LOOP AT pt_upload_data INTO ls_upload.
    CLEAR: ls_change, ls_existing, lv_found.

    " Find matching record by RECORD_ID + VARIABLE_NAME + SUB_CATEGORY
    lv_found = abap_false.
    LOOP AT lt_existing INTO ls_existing
      WHERE record_id = ls_upload-record_id
        AND variable_name = ls_upload-variable_name
        AND sub_category = ls_upload-sub_category.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_found = abap_true.
      " Check for UPDATE
      IF lcl_data_manager=>has_data_changed(
           is_old = ls_existing
           is_new = ls_upload ) = abap_true.
        PERFORM build_update_change
          USING    ls_existing
                   ls_upload
          CHANGING ls_change.
        APPEND ls_change TO gt_change_log.
      ENDIF.
    ELSE.
      " INSERT
      PERFORM build_insert_change
        USING    ls_upload
        CHANGING ls_change.
      APPEND ls_change TO gt_change_log.
    ENDIF.
  ENDLOOP.

  " Check for DELETES - only for VARIABLE_NAMEs that are in the upload
  LOOP AT lt_existing INTO ls_existing.
    " Skip existing records whose VARIABLE_NAME is not in the upload
    " These should remain untouched
    READ TABLE lt_upload_varnames
      WITH KEY table_line = ls_existing-variable_name
      TRANSPORTING NO FIELDS.
    IF sy-subrc <> 0.
      CONTINUE.  " Variable name not in upload, leave this record alone
    ENDIF.

    CLEAR: ls_upload, lv_found.

    lv_found = abap_false.
    LOOP AT pt_upload_data INTO ls_upload
      WHERE record_id = ls_existing-record_id
        AND variable_name = ls_existing-variable_name
        AND sub_category = ls_existing-sub_category.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_found = abap_false.
      " DELETE - record has a VARIABLE_NAME from upload but wasn't in the upload
      PERFORM build_delete_change
        USING    ls_existing
        CHANGING ls_change.
      APPEND ls_change TO gt_change_log.
    ENDIF.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_insert_change
*&---------------------------------------------------------------------*
FORM build_insert_change
  USING    is_new TYPE ty_config
  CHANGING ps_change TYPE ty_change_log.

  CLEAR ps_change.
  ps_change-change_type = gc_action_insert.
  ps_change-line_color = 'C510'.  " Green for INSERT
  ps_change-record_id = is_new-record_id.
  ps_change-variable_name = is_new-variable_name.
  ps_change-sub_category = is_new-sub_category.
  ps_change-new_text_attr1 = is_new-text_attribute1.
  ps_change-new_text_attr2 = is_new-text_attribute2.
  ps_change-new_number_attr = is_new-number_attribute.
  ps_change-new_description = is_new-description.
  " Don't store timestamps - they will be set at insert time
ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_update_change
*&---------------------------------------------------------------------*
FORM build_update_change
  USING    is_old TYPE ty_config
           is_new TYPE ty_config
  CHANGING ps_change TYPE ty_change_log.

  CLEAR ps_change.
  ps_change-change_type = gc_action_update.
  ps_change-line_color = 'C310'.  " Yellow for UPDATE
  ps_change-record_id = is_new-record_id.
  ps_change-variable_name = is_new-variable_name.
  ps_change-sub_category = is_new-sub_category.
  ps_change-old_text_attr1 = is_old-text_attribute1.
  ps_change-new_text_attr1 = is_new-text_attribute1.
  ps_change-old_text_attr2 = is_old-text_attribute2.
  ps_change-new_text_attr2 = is_new-text_attribute2.
  ps_change-old_number_attr = is_old-number_attribute.
  ps_change-new_number_attr = is_new-number_attribute.
  ps_change-old_description = is_old-description.
  ps_change-new_description = is_new-description.
  " Show old timestamp info for reference
  ps_change-old_changed_by = is_old-last_changed_by.
  ps_change-old_changed_at = is_old-last_changed_at.
  " New timestamps will be set at update time, not stored in change log
ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_delete_change
*&---------------------------------------------------------------------*
FORM build_delete_change
  USING    is_old TYPE ty_config
  CHANGING ps_change TYPE ty_change_log.

  CLEAR ps_change.
  ps_change-change_type = gc_action_delete.
  ps_change-line_color = 'C610'.  " Red for DELETE
  ps_change-record_id = is_old-record_id.
  ps_change-variable_name = is_old-variable_name.
  ps_change-sub_category = is_old-sub_category.
  ps_change-old_text_attr1 = is_old-text_attribute1.
  ps_change-old_text_attr2 = is_old-text_attribute2.
  ps_change-old_number_attr = is_old-number_attribute.
  ps_change-old_description = is_old-description.
  ps_change-old_changed_by = is_old-last_changed_by.
  ps_change-old_changed_at = is_old-last_changed_at.
ENDFORM.