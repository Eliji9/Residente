*"* Implementación local del behavior pool ZBP_R_FI_REP_RESIDENTE

"! Buffer de la transacción: guarda la solicitud de envío
"! entre la acción (fase de interacción) y el SAVE.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-DATA gs_solicitud TYPE zcl_fi_rep_res_envio=>ty_solicitud.
    CLASS-DATA gv_pendiente TYPE abap_boolean.
ENDCLASS.


CLASS lhc_reporteresidente DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ReporteResidente RESULT result.

    METHODS read FOR READ
      IMPORTING keys FOR READ ReporteResidente RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK ReporteResidente.

    METHODS enviarcorreo FOR MODIFY
      IMPORTING keys FOR ACTION ReporteResidente~enviarCorreo.

ENDCLASS.


CLASS lhc_reporteresidente IMPLEMENTATION.

  METHOD get_global_authorizations.
    IF requested_authorizations-%action-enviarCorreo = if_abap_behv=>mk-on.
      result-%action-enviarCorreo = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.


  METHOD read.
    CHECK keys IS NOT INITIAL.

    SELECT FROM zr_fi_rep_residente
      FIELDS Reporte, Descripcion, CorreoUsuario, FechaActual
      FOR ALL ENTRIES IN @keys
      WHERE Reporte = @keys-Reporte
      INTO TABLE @DATA(lt_reportes).

    LOOP AT keys INTO DATA(ls_key).
      READ TABLE lt_reportes INTO DATA(ls_reporte)
           WITH KEY Reporte = ls_key-Reporte.
      IF sy-subrc = 0.
        APPEND CORRESPONDING #( ls_reporte ) TO result.
      ELSE.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-reporteresidente.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD lock.
    " Entidad de solo lectura: la acción no modifica datos, no se requiere bloqueo.
    RETURN.
  ENDMETHOD.


  METHOD enviarcorreo.
    CHECK keys IS NOT INITIAL.

    " Con selección múltiple, Fiori envía la acción una vez por reporte
    " (mismo changeset y mismos parámetros). Se toma el parámetro del primero.
    DATA(ls_param) = keys[ 1 ]-%param.

    " 1) Validación de parámetros obligatorios
    IF ls_param-Sociedad IS INITIAL OR ls_param-Fecha IS INITIAL.
      LOOP AT keys INTO DATA(ls_key_err).
        APPEND VALUE #( %tky = ls_key_err-%tky ) TO failed-reporteresidente.
      ENDLOOP.
      APPEND VALUE #( %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = 'Sociedad y Fecha son obligatorias' ) )
             TO reported-%other.
      RETURN.
    ENDIF.

    " 2) Validación de la sociedad
    SELECT SINGLE FROM I_CompanyCode
      FIELDS @abap_true
      WHERE CompanyCode = @ls_param-Sociedad
      INTO @DATA(lv_existe).
    IF lv_existe = abap_false.
      LOOP AT keys INTO ls_key_err.
        APPEND VALUE #( %tky = ls_key_err-%tky ) TO failed-reporteresidente.
      ENDLOOP.
      APPEND VALUE #( %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = |La sociedad { ls_param-Sociedad } no existe| ) )
             TO reported-%other.
      RETURN.
    ENDIF.

    " 3) Destinatarios: correo del diálogo o, si está vacío, correos del CBO
    DATA(lo_envio) = NEW zcl_fi_rep_res_envio( ).
    DATA(lt_destinatarios) = lo_envio->obtener_destinatarios( CONV #( ls_param-Correo ) ).

    IF lt_destinatarios IS INITIAL.
      LOOP AT keys INTO ls_key_err.
        APPEND VALUE #( %tky = ls_key_err-%tky ) TO failed-reporteresidente.
      ENDLOOP.
      APPEND VALUE #( %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = 'No hay correos configurados en ZZ1_MAIL_REP_RESIDENTES_HN' ) )
             TO reported-%other.
      RETURN.
    ENDIF.

    " 4) Reportes seleccionados (con descripción)
    SELECT FROM zr_fi_rep_residente
      FIELDS Reporte, Descripcion
      FOR ALL ENTRIES IN @keys
      WHERE Reporte = @keys-Reporte
      INTO TABLE @DATA(lt_reportes).

    " 5) Se deja la solicitud en el buffer; el envío real se hace en el SAVE
    lcl_buffer=>gs_solicitud = VALUE #(
      sociedad       = ls_param-Sociedad
      fecha          = ls_param-Fecha
      correo_dialogo = ls_param-Correo
      destinatarios  = lt_destinatarios
      reportes       = VALUE #( FOR r IN lt_reportes
                                ( reporte = r-Reporte descripcion = r-Descripcion ) ) ).
    lcl_buffer=>gv_pendiente = abap_true.

    " 6) Mensaje de confirmación (uno solo, no uno por reporte)
    DATA(lv_cantidad) = lines( lt_reportes ).
    DATA(lv_destino) = COND string(
      WHEN ls_param-Correo IS NOT INITIAL THEN condense( CONV string( ls_param-Correo ) )
      ELSE `los destinatarios de ZZ1_MAIL_REP_RESIDENTES_HN` ).

    APPEND VALUE #( %msg = new_message_with_text(
                             severity = if_abap_behv_message=>severity-success
                             text     = COND #(
                               WHEN lv_cantidad = 1 THEN |1 reporte enviado a { lv_destino }|
                               ELSE |{ lv_cantidad } reportes enviados a { lv_destino }| ) ) )
           TO reported-%other.
  ENDMETHOD.

ENDCLASS.


CLASS lsc_zr_fi_rep_residente DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS finalize          REDEFINITION.
    METHODS check_before_save REDEFINITION.
    METHODS save              REDEFINITION.
    METHODS cleanup           REDEFINITION.
    METHODS cleanup_finalize  REDEFINITION.
ENDCLASS.


CLASS lsc_zr_fi_rep_residente IMPLEMENTATION.

  METHOD finalize.
    RETURN.
  ENDMETHOD.

  METHOD check_before_save.
    RETURN.
  ENDMETHOD.

  METHOD save.
    CHECK lcl_buffer=>gv_pendiente = abap_true.

    TRY.
        NEW zcl_fi_rep_res_envio( )->enviar( lcl_buffer=>gs_solicitud ).
      CATCH cx_bcs_mail INTO DATA(lx_mail).
        APPEND VALUE #( %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |Error al enviar el correo: { lx_mail->get_text( ) }| ) )
               TO reported-%other.
    ENDTRY.
  ENDMETHOD.

  METHOD cleanup.
    CLEAR: lcl_buffer=>gs_solicitud, lcl_buffer=>gv_pendiente.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR: lcl_buffer=>gs_solicitud, lcl_buffer=>gv_pendiente.
  ENDMETHOD.

ENDCLASS.
