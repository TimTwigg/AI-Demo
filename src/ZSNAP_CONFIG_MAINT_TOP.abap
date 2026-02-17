*&---------------------------------------------------------------------*
*& Include          ZSNAP_CONFIG_MAINT_TOP
*&---------------------------------------------------------------------*
*& Global Data Declarations
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* CONSTANTS
*----------------------------------------------------------------------*
CONSTANTS:
  gc_table_int TYPE char1 VALUE 'I',     " Internal table identifier
  gc_table_usr TYPE char1 VALUE 'U',     " User table identifier
  gc_action_insert TYPE char10 VALUE 'INSERT',
  gc_action_update TYPE char10 VALUE 'UPDATE',
  gc_action_delete TYPE char10 VALUE 'DELETE',
  gc_delimiter_default TYPE char1 VALUE ','.

*----------------------------------------------------------------------*
* TYPE DEFINITIONS
*----------------------------------------------------------------------*

" Generic config structure
TYPES: BEGIN OF ty_config,
         mandt           TYPE mandt,
         record_id       TYPE i,
         variable_name   TYPE char30,
         sub_category    TYPE char30,
         text_attribute1 TYPE char50,
         text_attribute2 TYPE char50,
         number_attribute TYPE p LENGTH 15 DECIMALS 3,
         description     TYPE char50,
         last_changed_by TYPE syuname,
         last_changed_at TYPE timestamp,
       END OF ty_config.

" Change log structure for tracking modifications
TYPES: BEGIN OF ty_change_log,
         change_type     TYPE char10,  " INSERT/UPDATE/DELETE
         line_color(4)   TYPE c,       " Color code for ALV
         record_id       TYPE i,
         variable_name   TYPE char30,
         sub_category    TYPE char30,
         old_text_attr1  TYPE char50,
         new_text_attr1  TYPE char50,
         old_text_attr2  TYPE char50,
         new_text_attr2  TYPE char50,
         old_number_attr TYPE p LENGTH 15 DECIMALS 3,
         new_number_attr TYPE p LENGTH 15 DECIMALS 3,
         old_description TYPE char50,
         new_description TYPE char50,
         old_changed_by  TYPE syuname,
         new_changed_by  TYPE syuname,
         old_changed_at  TYPE timestamp,
         new_changed_at  TYPE timestamp,
       END OF ty_change_log.

" Table types
TYPES: tt_config TYPE STANDARD TABLE OF ty_config
                 WITH NON-UNIQUE DEFAULT KEY,
       tt_change_log TYPE STANDARD TABLE OF ty_change_log
                     WITH NON-UNIQUE DEFAULT KEY,
       tt_zsnap_config TYPE STANDARD TABLE OF zsnap_config
                       WITH NON-UNIQUE DEFAULT KEY,
       tt_zsnap_usr_config TYPE STANDARD TABLE OF zsnap_usr_config
                           WITH NON-UNIQUE DEFAULT KEY.

*----------------------------------------------------------------------*
* GLOBAL DATA
*----------------------------------------------------------------------*

" Working tables
DATA: gt_config     TYPE tt_config,
      gt_change_log TYPE tt_change_log,
      gt_zsnap      TYPE tt_zsnap_config,
      gt_zsnap_usr  TYPE tt_zsnap_usr_config.

" Working structures
DATA: gs_config TYPE ty_config.

" File handling variables
DATA: gv_filename   TYPE string,
      gv_path       TYPE string,
      gv_fullpath   TYPE string,
      gv_delimiter  TYPE char1.

" Control flags
DATA: gv_user_confirmed TYPE abap_bool.

*----------------------------------------------------------------------*
* FIELD-SYMBOLS
*----------------------------------------------------------------------*
FIELD-SYMBOLS: <fs_config> TYPE ty_config,
               <fs_change> TYPE ty_change_log.