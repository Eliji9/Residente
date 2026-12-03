"! Envío por correo de los Reportes Residentes seleccionados en la app.
"! - Correo del diálogo diligenciado: se envía a ese correo.
"! - Correo vacío: se envía a todos los correos del CBO ZZ1_MAIL_REP_RESIDENTES_HN.
CLASS zcl_fi_rep_res_envio DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_correo TYPE c LENGTH 241.
    TYPES tt_correos TYPE STANDARD TABLE OF ty_correo WITH EMPTY KEY.

    TYPES: BEGIN OF ty_reporte,
             reporte     TYPE zr_fi_rep_residente-Reporte,
             descripcion TYPE zr_fi_rep_residente-Descripcion,
           END OF ty_reporte,
           tt_reportes TYPE STANDARD TABLE OF ty_reporte WITH EMPTY KEY.

    TYPES: BEGIN OF ty_solicitud,
             sociedad       TYPE bukrs,
             fecha          TYPE d,
             correo_dialogo TYPE ty_correo,
             destinatarios  TYPE tt_correos,
             reportes       TYPE tt_reportes,
           END OF ty_solicitud.

    "! Devuelve los destinatarios: el correo del diálogo o, si viene vacío,
    "! los correos registrados en el CBO.
    METHODS obtener_destinatarios
      IMPORTING iv_correo         TYPE ty_correo
      RETURNING VALUE(rt_correos) TYPE tt_correos.

    "! Arma y envía el correo. Se llama desde el SAVE del BO.
    METHODS enviar
      IMPORTING is_solicitud TYPE ty_solicitud
      RAISING   cx_bcs_mail.

  PRIVATE SECTION.
    "! Remitente del correo (ajustar al buzón autorizado en el sistema)
    CONSTANTS c_remitente TYPE ty_correo VALUE 'no-reply@[DOMINIO]'.

    METHODS armar_asunto
      IMPORTING is_solicitud     TYPE ty_solicitud
      RETURNING VALUE(rv_asunto) TYPE string.

    METHODS armar_cuerpo
      IMPORTING is_solicitud     TYPE ty_solicitud
      RETURNING VALUE(rv_cuerpo) TYPE string.

    "! Punto de integración con la clase que genera cada reporte.
    METHODS adjuntar_reportes
      IMPORTING io_mail      TYPE REF TO cl_bcs_mail_message
                is_solicitud TYPE ty_solicitud
      RAISING   cx_bcs_mail.

ENDCLASS.



CLASS zcl_fi_rep_res_envio IMPLEMENTATION.

  METHOD obtener_destinatarios.
    DATA(lv_correo) = condense( CONV string( iv_correo ) ).

    IF lv_correo IS NOT INITIAL.
      rt_correos = VALUE #( ( CONV #( lv_correo ) ) ).
      RETURN.
    ENDIF.

    " Correos del CBO (vista CDS generada por el Custom Business Object)
    SELECT FROM zz1_mail_rep_residentes_hn
      FIELDS mail
      WHERE mail <> ''
      INTO TABLE @DATA(lt_mail).

    rt_correos = VALUE #( FOR ls_mail IN lt_mail
                          ( CONV #( condense( CONV string( ls_mail-mail ) ) ) ) ).

    SORT rt_correos.
    DELETE ADJACENT DUPLICATES FROM rt_correos.
  ENDMETHOD.


  METHOD enviar.
    CHECK is_solicitud-destinatarios IS NOT INITIAL.

    DATA(lo_mail) = cl_bcs_mail_message=>create_instance( ).

    lo_mail->set_sender( iv_address = CONV #( c_remitente ) ).

    LOOP AT is_solicitud-destinatarios INTO DATA(lv_destinatario).
      lo_mail->add_recipient( iv_address = CONV #( lv_destinatario ) ).
    ENDLOOP.

    lo_mail->set_subject( iv_subject = CONV #( armar_asunto( is_solicitud ) ) ).

    lo_mail->set_main( io_main = cl_bcs_mail_textpart=>create_instance(
                         iv_content      = armar_cuerpo( is_solicitud )
                         iv_content_type = 'text/html' ) ).

    adjuntar_reportes( io_mail      = lo_mail
                       is_solicitud = is_solicitud ).

    lo_mail->send( ).
  ENDMETHOD.


  METHOD armar_asunto.
    rv_asunto = |Reportes Residentes - Sociedad { is_solicitud-sociedad } - { is_solicitud-fecha DATE = USER }|.
  ENDMETHOD.


  METHOD armar_cuerpo.
    DATA(lv_filas) = REDUCE string(
      INIT f = ``
      FOR ls_rep IN is_solicitud-reportes
      NEXT f = f && |<tr><td>{ ls_rep-reporte }</td><td>{ ls_rep-descripcion }</td></tr>| ).

    rv_cuerpo =
      |<p>Buen día,</p>| &&
      |<p>Se envían los Reportes Residentes de la sociedad <b>{ is_solicitud-sociedad }</b> | &&
      |con fecha <b>{ is_solicitud-fecha DATE = USER }</b>:</p>| &&
      |<table border="1" cellpadding="4" cellspacing="0">| &&
      |<tr><th>Reporte</th><th>Descripción</th></tr>{ lv_filas }</table>| &&
      |<p>Este correo fue generado automáticamente.</p>|.
  ENDMETHOD.


  METHOD adjuntar_reportes.
    " TODO: llamar aquí la clase que genera cada reporte (pendiente de definir).
    " Por cada reporte de is_solicitud-reportes, generar el archivo con
    " is_solicitud-sociedad y is_solicitud-fecha y adjuntarlo, por ejemplo:
    "
    "   LOOP AT is_solicitud-reportes INTO DATA(ls_rep).
    "     DATA(lv_xlsx) = <clase_reporte>=>generar( iv_reporte  = ls_rep-reporte
    "                                               iv_sociedad = is_solicitud-sociedad
    "                                               iv_fecha    = is_solicitud-fecha ).
    "     io_mail->add_attachment( io_attachment = cl_bcs_mail_binarypart=>create_instance(
    "       iv_content      = lv_xlsx
    "       iv_content_type = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    "       iv_filename     = |Reporte_{ ls_rep-reporte }.xlsx| ) ).
    "   ENDLOOP.
    RETURN.
  ENDMETHOD.

ENDCLASS.
