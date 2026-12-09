CLASS zcl_send_excel_mail DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_apj_dt_exec_object .
    INTERFACES if_apj_rt_exec_object .
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.

    CONSTANTS:
      BEGIN OF ls_param_name,
        c_id_reporte TYPE c LENGTH 8 VALUE 'S_IDREP',
        c_sociedad   TYPE c LENGTH 8 VALUE 'P_BURKS',
        c_fecha      TYPE c LENGTH 8 VALUE 'P_DATE',
        c_correo     TYPE c LENGTH 8 VALUE 'P_MAIL',            " NUEVO
      END OF ls_param_name,
      BEGIN OF ls_rango,                                        " NUEVO
        c_sign_incluir TYPE c LENGTH 1 VALUE 'I',
        c_option_igual TYPE c LENGTH 2 VALUE 'EQ',
      END OF ls_rango,
      c_subject    TYPE c LENGTH 21 VALUE 'Reporte de residentes'.

    TYPES tt_idreporte TYPE STANDARD TABLE OF zde_reporte_res.

    METHODS:
      get_excel_files
        IMPORTING
          it_reportid     TYPE tt_idreporte
          iv_company_code TYPE bukrs
          iv_date         TYPE fis_budat_from
        EXPORTING
          et_excel        TYPE zcl_mm_util_pfa=>tt_xstring_table,

      get_mailto
        EXPORTING et_mail TYPE zcl_mm_util_pfa=>tt_email_addresses,

      get_report_name
        IMPORTING iv_idreport    TYPE zde_reporte_res
        RETURNING VALUE(rv_name) TYPE string.


ENDCLASS.



CLASS zcl_send_excel_mail IMPLEMENTATION.


  METHOD if_apj_dt_exec_object~get_parameters.
    et_parameter_def = VALUE #(
                ( selname        = ls_param_name-c_id_reporte
                  kind           = if_apj_dt_exec_object=>select_option
                  datatype       = 'CHAR'
                  length         = 5
                  param_text     = 'IdReporte'
                  mandatory_ind  = abap_true
                  changeable_ind = abap_true )
                ( selname        = ls_param_name-c_sociedad
                  kind           = if_apj_dt_exec_object=>parameter
                  datatype       = 'CHAR'
                  length         = 4
                  param_text     = 'Sociedad'
                  mandatory_ind  = abap_true
                  changeable_ind = abap_true )
                ( selname        = ls_param_name-c_fecha
                  kind           = if_apj_dt_exec_object=>parameter
                  datatype       = 'DATS'
                  length         = 8
                  param_text     = 'Fecha'
                  mandatory_ind  = abap_false
                  changeable_ind = abap_true )
                " NUEVO: correo opcional. Vacío = correos del CBO
                ( selname        = ls_param_name-c_correo
                  kind           = if_apj_dt_exec_object=>parameter
                  datatype       = 'CHAR'
                  length         = 132
                  param_text     = 'Correo (vacío = CBO)'
                  lowercase_ind  = abap_true
                  mandatory_ind  = abap_false
                  changeable_ind = abap_true ) ).

    et_parameter_val = VALUE #( (
        selname = ls_param_name-c_fecha
        kind    = if_apj_dt_exec_object=>parameter
        sign    = ls_rango-c_sign_incluir
        option  = ls_rango-c_option_igual
        low     = cl_abap_context_info=>get_system_date( ) ) ).
  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.
    DATA: lt_reportid     TYPE tt_idreporte,
          lv_date         TYPE fis_budat_from,
          lv_company_code TYPE bukrs,
          lv_mail         TYPE string.                          " NUEVO

    LOOP AT it_parameters INTO DATA(ls_parameter).
      CASE ls_parameter-selname.
        WHEN ls_param_name-c_id_reporte.
          IF ls_parameter-sign   = ls_rango-c_sign_incluir
         AND ls_parameter-option = ls_rango-c_option_igual.
            APPEND CONV #( ls_parameter-low ) TO lt_reportid.
          ENDIF.
        WHEN ls_param_name-c_sociedad.
          lv_company_code = ls_parameter-low.
        WHEN ls_param_name-c_fecha.
          lv_date = ls_parameter-low.
        WHEN ls_param_name-c_correo.                            " NUEVO
          lv_mail = condense( CONV string( ls_parameter-low ) ).
      ENDCASE.
    ENDLOOP.

    IF lv_date IS INITIAL.
      lv_date = cl_abap_context_info=>get_system_date( ).
    ENDIF.

    get_excel_files(
      EXPORTING
        it_reportid     = lt_reportid
        iv_company_code = lv_company_code
        iv_date         = lv_date
      IMPORTING
        et_excel        = DATA(lt_excel) ).

    get_mailto( IMPORTING et_mail = DATA(lt_mailto) ).
    APPEND 'estiven.fernandez@baccredomatic.com' TO lt_mailto.

    " NUEVO: si viene correo (envío desde la app), se envía solo a ese correo
    IF lv_mail IS NOT INITIAL.
      lt_mailto = VALUE #( ( CONV #( lv_mail ) ) ).
    ENDIF.

    TRY.
        DATA: lt_body TYPE bcsy_text.
        IF lt_excel[] IS INITIAL.
          APPEND |No existen prefijos cargados para la creación de los archivos| TO lt_body.
        ENDIF.
        zcl_man_con_mix_data=>send_email(
          it_recipients   = lt_mailto
          iv_subject      = CONV #( c_subject )
          it_body         = lt_body
*         iv_type         = 'RAW'
          iv_sender_email = 'estiven.fernandez@baccredomatic.com'
          it_attachments  = lt_excel
        ).
        COMMIT WORK.
      CATCH cx_bcs.
        "handle exception
    ENDTRY.

  ENDMETHOD.


  METHOD get_excel_files.
    LOOP AT it_reportid INTO DATA(lv_reportid).
      DATA ls_attachment TYPE zcl_mm_util_pfa=>st_attachment_emails.
      ls_attachment-attachment = zcl_rep_res_main=>get_excel_report(
                                   iv_idreporte = lv_reportid
                                   iv_date      = iv_date
                                   iv_bukrs     = iv_company_code ).
      ls_attachment-att_type = 'BIN'.
      ls_attachment-filename = |{ get_report_name( lv_reportid ) }.xlsx|.
      APPEND ls_attachment TO et_excel.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_mailto.
    SELECT FROM zz1_mail_rep_residentes_hn
      FIELDS mail
      INTO TABLE @et_mail.
  ENDMETHOD.


  METHOD get_report_name.
    SELECT SINGLE
      FROM ztfi_reporte_vh
      FIELDS descripcion
      WHERE reporte = @iv_idreport
      INTO @rv_name.

    IF rv_name IS INITIAL.
      rv_name = |Reporte { iv_idreport }|.
    ENDIF.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    TRY.
        DATA lt_reportid TYPE tt_idreporte.
        lt_reportid = VALUE #( ( '7' ) ).
        cl_apj_rt_api=>schedule_job(
          EXPORTING
            iv_job_template_name   = 'ZJT_REP_RESIDENTES_JOB'
            iv_job_text            = 'Ejecutar reporte residentes'
            is_start_info          = VALUE #( start_immediately = abap_true )
            iv_username            = 'ZJOBPROCESOS'
            it_job_parameter_value = VALUE #(
              ( name    = ls_param_name-c_id_reporte
                t_value = VALUE #( FOR ls_report IN lt_reportid
                                   ( sign   = ls_rango-c_sign_incluir
                                     option = ls_rango-c_option_igual
                                     low    = ls_report ) ) )
              ( name    = ls_param_name-c_sociedad
                t_value = VALUE #( ( sign   = ls_rango-c_sign_incluir
                                     option = ls_rango-c_option_igual
                                     low    = 'HN01' ) ) )
              ( name    = ls_param_name-c_fecha
                t_value = VALUE #( ( sign   = ls_rango-c_sign_incluir
                                     option = ls_rango-c_option_igual
                                     low    = '20261125' ) ) ) ) ).
      CATCH cx_apj_rt.
        DATA(error) = 'Error'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
