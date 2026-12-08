"! Envío manual de Reportes Residentes (botón "Enviar por correo" de la app).
"! - IV_MAIL lleno: se envía solo a ese correo.
"! - IV_MAIL vacío: se envía a los correos del CBO ZZ1_MAIL_REP_RESIDENTES_HN.
"! No hace COMMIT WORK: se llama desde el SAVE de RAP, que hace el commit.
CLASS zcl_send_excel_mail_res DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES tt_reportid TYPE STANDARD TABLE OF zr_fi_rep_residente-Reporte WITH EMPTY KEY.

    METHODS send_reports
      IMPORTING it_reportid     TYPE tt_reportid
                iv_company_code TYPE bukrs
                iv_date         TYPE d
                iv_mail         TYPE string OPTIONAL
      RAISING   cx_bcs.

  PRIVATE SECTION.
    CONSTANTS c_subject      TYPE string VALUE 'Reportes Residentes'.
    CONSTANTS c_sender_email TYPE string VALUE '<correo remitente>'.

    TYPES tt_correos TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    "! Correos receptores registrados en el CBO
    METHODS get_mailto
      RETURNING VALUE(rt_mail) TYPE tt_correos.

    "! Nombre del archivo Excel de cada reporte
    METHODS get_report_name
      IMPORTING iv_reportid    TYPE zr_fi_rep_residente-Reporte
      RETURNING VALUE(rv_name) TYPE string.

ENDCLASS.



CLASS zcl_send_excel_mail_res IMPLEMENTATION.

  METHOD send_reports.
    CHECK it_reportid IS NOT INITIAL.

    " Destinatarios: correo del diálogo o, si está vacío, correos del CBO
    DATA(lt_mailto) = COND tt_correos(
      WHEN iv_mail IS NOT INITIAL THEN VALUE #( ( iv_mail ) )
      ELSE get_mailto( ) ).

    CHECK lt_mailto IS NOT INITIAL.

    DATA lt_body TYPE bcsy_text.

    " Los tipos de IT_RECIPIENTS e IT_ATTACHMENTS se toman de SEND_EMAIL
    " (VALUE # en la llamada), así no dependemos de sus nombres de tipo.
    zcl_man_con_mix_data=>send_email(
      it_recipients   = VALUE #( FOR lv_mail IN lt_mailto ( CONV #( lv_mail ) ) )
      iv_subject      = CONV #( c_subject )
      it_body         = lt_body
      iv_sender_email = CONV #( c_sender_email )
      it_attachments  = VALUE #( FOR lv_rep IN it_reportid
                                 ( attachment = zcl_rep_res_main=>get_excel_report(
                                                  iv_idreporte = CONV #( lv_rep )
                                                  iv_date      = iv_date
                                                  iv_bukrs     = iv_company_code )
                                   att_type   = 'BIN'
                                   filename   = |{ get_report_name( lv_rep ) }.xlsx| ) ) ).
  ENDMETHOD.


  METHOD get_mailto.
    SELECT FROM zz1_mail_rep_residentes_hn
      FIELDS mail
      WHERE mail <> ''
      INTO TABLE @DATA(lt_mail).

    rt_mail = VALUE #( FOR ls_mail IN lt_mail
                       ( condense( CONV string( ls_mail-mail ) ) ) ).

    SORT rt_mail.
    DELETE ADJACENT DUPLICATES FROM rt_mail.
  ENDMETHOD.


  METHOD get_report_name.
    SELECT SINGLE FROM zr_fi_rep_residente
      FIELDS Descripcion
      WHERE Reporte = @iv_reportid
      INTO @DATA(lv_descripcion).

    rv_name = COND #( WHEN lv_descripcion IS NOT INITIAL
                      THEN |{ iv_reportid }_{ lv_descripcion }|
                      ELSE |Reporte_{ iv_reportid }| ).
  ENDMETHOD.

ENDCLASS.
