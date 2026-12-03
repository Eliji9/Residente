*======================================================================
* Cambios en la clase existente ZCL_SEND_EXCEL_MAIL
* Objetivo: reutilizar la generación de Excel y el envío desde la app RAP
*           (botón "Enviar por correo") sin COMMIT WORK.
*======================================================================

*----------------------------------------------------------------------
* 1) DEFINICIÓN – agregar en la PUBLIC SECTION
*    IT_REPORTID: usar EL MISMO TIPO del parámetro IT_REPORTID
*    del método GET_EXCEL_FILES.
*----------------------------------------------------------------------
    METHODS send_reports
      IMPORTING it_reportid     TYPE <tipo_de_IT_REPORTID_en_GET_EXCEL_FILES>
                iv_company_code TYPE bukrs
                iv_date         TYPE d
                iv_mail         TYPE string OPTIONAL
      RAISING   cx_bcs.

*----------------------------------------------------------------------
* 2) IMPLEMENTACIÓN – método nuevo
*    - Si IV_MAIL viene lleno: se envía solo a ese correo.
*    - Si viene vacío: se envía a los correos del CBO (GET_MAILTO).
*    - NO hace COMMIT WORK (lo hace quien llama: el job o RAP).
*----------------------------------------------------------------------
  METHOD send_reports.

    get_excel_files(
      EXPORTING
        it_reportid     = it_reportid
        iv_company_code = iv_company_code
        iv_date         = iv_date
      IMPORTING
        et_excel        = DATA(lt_excel) ).

    get_mailto( IMPORTING et_mail = DATA(lt_mailto) ).

    IF iv_mail IS NOT INITIAL.
      lt_mailto = VALUE #( ( CONV #( iv_mail ) ) ).
    ENDIF.

    DATA lt_body TYPE bcsy_text.

    zcl_man_con_mix_data=>send_email(
      it_recipients   = lt_mailto
      iv_subject      = CONV #( c_subject )
      it_body         = lt_body
      iv_sender_email = c_sender_email
      it_attachments  = lt_excel ).

  ENDMETHOD.

*----------------------------------------------------------------------
* 3) Constante del remitente – agregar en la PRIVATE SECTION
*    (hoy el remitente está escrito directamente en EXECUTE)
*----------------------------------------------------------------------
    CONSTANTS c_sender_email TYPE string VALUE '<correo remitente>'.

*----------------------------------------------------------------------
* 4) IF_APJ_RT_EXEC_OBJECT~EXECUTE – reemplazar desde "get_excel_files("
*    hasta el ENDTRY por:
*    (el job sigue funcionando igual: correos del CBO + COMMIT WORK)
*----------------------------------------------------------------------
    TRY.
        send_reports( it_reportid     = lt_reportId
                      iv_company_code = lv_company_code
                      iv_date         = lv_date ).
        COMMIT WORK.
      CATCH cx_bcs.
        "handle exception
    ENDTRY.
