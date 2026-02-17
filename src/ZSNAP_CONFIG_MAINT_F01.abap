*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_F01
*&---------------------------------------------------------------------*
*& Forms - File Operations
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form f4_file_path
*&---------------------------------------------------------------------*
*& Text: F4 help for file selection
*&---------------------------------------------------------------------*
FORM f4_file_path.
  DATA: lt_filetable TYPE filetable,
        lv_rc        TYPE i,
        lv_default_filename TYPE string.

  IF p_up = abap_true.
    " File open dialog for upload
    CALL METHOD cl_gui_frontend_services=>file_open_dialog
      EXPORTING
        window_title            = 'Select CSV File for Upload'
        default_extension       = 'csv'
        file_filter             = 'CSV Files (*.csv)|*.csv|All Files (*.*)|*.*'
      CHANGING
        file_table              = lt_filetable
        rc                      = lv_rc
      EXCEPTIONS
        file_open_dialog_failed = 1
        cntl_error              = 2
        error_no_gui            = 3
        not_supported_by_gui    = 4
        OTHERS                  = 5.

    IF sy-subrc = 0 AND lv_rc = 1.
      READ TABLE lt_filetable INTO DATA(ls_file) INDEX 1.
      IF sy-subrc = 0.
        p_file = ls_file-filename.
      ENDIF.
    ENDIF.

  ELSE.
    " File save dialog for download
    " Create default filename with table name and timestamp
    IF p_int = abap_true.
      lv_default_filename = 'ZSNAP_CONFIG_'.
    ELSE.
      lv_default_filename = 'ZSNAP_USR_CONFIG_'.
    ENDIF.

    CONCATENATE lv_default_filename sy-datum '_' sy-uzeit '.csv'
      INTO lv_default_filename.

    CALL METHOD cl_gui_frontend_services=>file_save_dialog
      EXPORTING
        window_title              = 'Save CSV File'
        default_extension         = 'csv'
        default_file_name         = lv_default_filename
        file_filter               = 'CSV Files (*.csv)|*.csv'
      CHANGING
        filename                  = gv_filename
        path                      = gv_path
        fullpath                  = gv_fullpath
      EXCEPTIONS
        cntl_error                = 1
        error_no_gui              = 2
        not_supported_by_gui      = 3
        invalid_default_file_name = 4
        OTHERS                    = 5.

    IF sy-subrc = 0.
      p_file = gv_fullpath.
    ENDIF.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form pbo_modify_screen
*&---------------------------------------------------------------------*
*& Text: Modify screen based on selected action
*&---------------------------------------------------------------------*
FORM pbo_modify_screen.
  LOOP AT SCREEN.
    IF screen-group1 = 'UPL'.
      IF p_up = abap_true.
        " Upload mode - make field active and editable
        screen-active = '1'.
        screen-invisible = '0'.
        screen-input = '1'.
      ELSE.
        " Download mode - make field visible but read-only
        screen-active = '1'.
        screen-invisible = '0'.
        screen-input = '0'.
      ENDIF.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form pai_validate_input
*&---------------------------------------------------------------------*
*& Text: Validate user input on selection screen
*&---------------------------------------------------------------------*
FORM pai_validate_input.
  " Validate delimiter
  IF p_delim IS INITIAL.
    MESSAGE 'Delimiter cannot be empty' TYPE 'E'.
  ENDIF.

  " Validate file for upload
  IF p_up = abap_true AND sy-ucomm = 'ONLI'.
    IF p_file IS INITIAL.
      MESSAGE 'Please select a file for upload' TYPE 'E'.
    ENDIF.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form read_csv_file
*&---------------------------------------------------------------------*
*& Text: Read CSV file from frontend
*&---------------------------------------------------------------------*
FORM read_csv_file
  USING    pv_filename TYPE string
  CHANGING pt_csv_data TYPE STANDARD TABLE.

  " Check file exists
  CALL METHOD cl_gui_frontend_services=>file_exist
    EXPORTING
      file                 = pv_filename
    RECEIVING
      result               = DATA(lv_exists)
    EXCEPTIONS
      cntl_error           = 1
      error_no_gui         = 2
      wrong_parameter      = 3
      not_supported_by_gui = 4
      OTHERS               = 5.

  IF sy-subrc <> 0 OR lv_exists = abap_false.
    MESSAGE 'File does not exist' TYPE 'E'.
    RETURN.
  ENDIF.

  " Upload file as raw text
  CALL METHOD cl_gui_frontend_services=>gui_upload
    EXPORTING
      filename                = pv_filename
      filetype                = 'ASC'
    CHANGING
      data_tab                = pt_csv_data
    EXCEPTIONS
      file_open_error         = 1
      file_read_error         = 2
      no_batch                = 3
      gui_refuse_filetransfer = 4
      invalid_type            = 5
      no_authority            = 6
      unknown_error           = 7
      bad_data_format         = 8
      header_not_allowed      = 9
      separator_not_allowed   = 10
      header_too_long         = 11
      unknown_dp_error        = 12
      access_denied           = 13
      dp_out_of_memory        = 14
      disk_full               = 15
      dp_timeout              = 16
      not_supported_by_gui    = 17
      error_no_gui            = 18
      OTHERS                  = 19.

  IF sy-subrc <> 0.
    MESSAGE 'Error uploading file' TYPE 'E'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form write_csv_file
*&---------------------------------------------------------------------*
*& Text: Write CSV file to frontend
*&---------------------------------------------------------------------*
FORM write_csv_file
  USING pv_filename TYPE string
        pt_csv_data TYPE STANDARD TABLE.

  CALL METHOD cl_gui_frontend_services=>gui_download
    EXPORTING
      filename                = pv_filename
      filetype                = 'ASC'
    CHANGING
      data_tab                = pt_csv_data
    EXCEPTIONS
      file_write_error        = 1
      no_batch                = 2
      gui_refuse_filetransfer = 3
      invalid_type            = 4
      no_authority            = 5
      unknown_error           = 6
      header_not_allowed      = 7
      separator_not_allowed   = 8
      filesize_not_allowed    = 9
      header_too_long         = 10
      dp_error_create         = 11
      dp_error_send           = 12
      dp_error_write          = 13
      unknown_dp_error        = 14
      access_denied           = 15
      dp_out_of_memory        = 16
      disk_full               = 17
      dp_timeout              = 18
      file_not_found          = 19
      dataprovider_exception  = 20
      control_flush_error     = 21
      not_supported_by_gui    = 22
      error_no_gui            = 23
      OTHERS                  = 24.

  IF sy-subrc <> 0.
    MESSAGE 'Error downloading file' TYPE 'E'.
  ENDIF.
ENDFORM.