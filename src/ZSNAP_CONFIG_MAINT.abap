*&---------------------------------------------------------------------*
*& Report ZSNAP_CONFIG_MAINT
*&---------------------------------------------------------------------*
*& Program for maintaining ZSNAP_CONFIG and ZSNAP_USR_CONFIG tables
*& with CSV upload/download functionality
*& Enhanced with change preview and confirmation
*&---------------------------------------------------------------------*

REPORT zsnap_config_maint.

*----------------------------------------------------------------------*
* INCLUDES
*----------------------------------------------------------------------*
INCLUDE zsnap_config_maint_top.    " Global Data
INCLUDE zsnap_config_maint_cls.    " Class Definitions
INCLUDE zsnap_config_maint_sci.    " Selection Screen
INCLUDE zsnap_config_maint_f01.    " Forms - File Operations
INCLUDE zsnap_config_maint_f02.    " Forms - Data Processing
INCLUDE zsnap_config_maint_f03.    " Forms - Display & Apply

*----------------------------------------------------------------------*
* INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  " Set default delimiter
  p_delim = ','.

*----------------------------------------------------------------------*
* AT SELECTION-SCREEN EVENTS
*----------------------------------------------------------------------*
AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.
  PERFORM f4_file_path.

AT SELECTION-SCREEN OUTPUT.
  PERFORM pbo_modify_screen.

AT SELECTION-SCREEN.
  PERFORM pai_validate_input.

*----------------------------------------------------------------------*
* START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.

  " Set delimiter
  gv_delimiter = p_delim.

  " Execute selected action
  CASE abap_true.
    WHEN p_down.
      PERFORM execute_download.

    WHEN p_up.
      IF p_file IS INITIAL.
        MESSAGE 'Please select a file for upload' TYPE 'E'.
      ELSE.
        PERFORM execute_upload.
      ENDIF.

    WHEN p_drop.
      PERFORM execute_drop_table.
  ENDCASE.

*----------------------------------------------------------------------*
* END-OF-SELECTION
*----------------------------------------------------------------------*
END-OF-SELECTION.
  " Clean up if needed
  CLEAR: gt_config, gt_change_log, gt_zsnap, gt_zsnap_usr.