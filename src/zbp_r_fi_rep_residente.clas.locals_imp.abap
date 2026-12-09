*"* Implementación local del behavior pool ZBP_R_FI_REP_RESIDENTE

"! Buffer de la transacción: guarda la solicitud de envío
"! entre la acción (fase de interacción) y el SAVE.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES tt_reportes TYPE STANDARD TABLE OF zr_fi_rep_residente-Reporte WITH EMPTY KEY.

    TYPES: BEGIN OF ty_solicitud,
             sociedad TYPE bukrs,
             fecha    TYPE d,
             correo   TYPE string,
             reportes TYPE tt_reportes,
           END OF ty_solicitud.

    CLASS-DATA gs_solicitud TYPE ty_solicitud.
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

    "! Valores por defecto del diálogo "Enviar por correo" (Fecha y Correo)
    METHODS getdefaultsforenviarcorreo FOR READ
      IMPORTING keys FOR FUNCTION ReporteResidente~GetDefaultsForEnviarCorreo RESULT result.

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


  METHOD getdefaultsforenviarcorreo.
    CHECK keys IS NOT INITIAL.

    " El correo del usuario en sesión es el mismo para todos los reportes
    SELECT SINGLE FROM zr_fi_rep_residente
      FIELDS CorreoUsuario
      WHERE Reporte = @keys[ 1 ]-Reporte
      INTO @DATA(lv_correo).

    DATA(lv_fecha) = cl_abap_context_info=>get_system_date( ).

    " Un resultado por cada reporte seleccionado (todos con los mismos valores)
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %tky          = ls_key-%tky
                      %param-Fecha  = lv_fecha
                      %param-Correo = lv_correo ) TO result.
    ENDLOOP.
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
      APPEND new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = 'Sociedad y Fecha son obligatorias' )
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
      APPEND new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = |La sociedad { ls_param-Sociedad } no existe| )
             TO reported-%other.
      RETURN.
    ENDIF.

    " 3) Se deja la solicitud en el buffer; el job se programa en el SAVE
    DATA(lt_reportes) = VALUE lcl_buffer=>tt_reportes( FOR k IN keys ( k-Reporte ) ).
    SORT lt_reportes BY table_line.
    DELETE ADJACENT DUPLICATES FROM lt_reportes COMPARING table_line.

    lcl_buffer=>gs_solicitud = VALUE #(
      sociedad = ls_param-Sociedad
      fecha    = ls_param-Fecha
      correo   = condense( CONV string( ls_param-Correo ) )
      reportes = lt_reportes ).
    lcl_buffer=>gv_pendiente = abap_true.

    " 4) Mensaje de confirmación (uno solo, no uno por reporte)
    DATA(lv_cantidad) = lines( lt_reportes ).
    DATA(lv_destino) = COND string(
      WHEN lcl_buffer=>gs_solicitud-correo IS NOT INITIAL THEN lcl_buffer=>gs_solicitud-correo
      ELSE `los destinatarios de ZZ1_MAIL_REP_RESIDENTES_HN` ).

    APPEND new_message_with_text(
                             severity = if_abap_behv_message=>severity-success
                             text     = COND #(
                               WHEN lv_cantidad = 1
                               THEN |Envío programado: 1 reporte a { lv_destino }|
                               ELSE |Envío programado: { lv_cantidad } reportes a { lv_destino }| ) )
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

  PRIVATE SECTION.
    "! Job existente que genera los Excel y envía el correo (ZCL_SEND_EXCEL_MAIL)
    CONSTANTS c_job_template TYPE cl_apj_rt_api=>ty_template_name VALUE 'ZJT_REP_RESIDENTES_JOB'.
    "! Usuario técnico con el que corre el job
    CONSTANTS c_job_user     TYPE c LENGTH 12 VALUE 'ZJOBPROCESOS'.

    "! Valores de los rangos de los parámetros del job
    CONSTANTS: BEGIN OF c_rango,
                 sign_incluir TYPE c LENGTH 1 VALUE 'I',
                 option_igual TYPE c LENGTH 2 VALUE 'EQ',
               END OF c_rango.

    "! Nombres de los parámetros del job (GET_PARAMETERS de ZCL_SEND_EXCEL_MAIL)
    CONSTANTS: BEGIN OF c_param,
                 reportes TYPE c LENGTH 8 VALUE 'S_IDREP',
                 sociedad TYPE c LENGTH 8 VALUE 'P_BURKS',
                 fecha    TYPE c LENGTH 8 VALUE 'P_DATE',
                 correo   TYPE c LENGTH 8 VALUE 'P_MAIL',
               END OF c_param.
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

    DATA(ls_sol) = lcl_buffer=>gs_solicitud.

    " Programa el job existente con los valores ingresados en la app.
    " El job genera los Excel, toma los destinatarios y hace su propio COMMIT.
    TRY.
        cl_apj_rt_api=>schedule_job(
          EXPORTING
            iv_job_template_name   = c_job_template
            iv_job_text            = |Envío Reportes Residentes { ls_sol-sociedad } { ls_sol-fecha DATE = ISO }|
            is_start_info          = VALUE #( start_immediately = abap_true )
            iv_username            = c_job_user
            it_job_parameter_value = VALUE #(
              ( name    = c_param-reportes
                t_value = VALUE #( FOR lv_rep IN ls_sol-reportes
                                   ( sign   = c_rango-sign_incluir
                                     option = c_rango-option_igual
                                     low    = lv_rep ) ) )
              ( name    = c_param-sociedad
                t_value = VALUE #( ( sign   = c_rango-sign_incluir
                                     option = c_rango-option_igual
                                     low    = ls_sol-sociedad ) ) )
              ( name    = c_param-fecha
                t_value = VALUE #( ( sign   = c_rango-sign_incluir
                                     option = c_rango-option_igual
                                     low    = ls_sol-fecha ) ) )
              " Vacío = el job usa los correos del CBO (GET_MAILTO)
              ( name    = c_param-correo
                t_value = VALUE #( ( sign   = c_rango-sign_incluir
                                     option = c_rango-option_igual
                                     low    = ls_sol-correo ) ) ) )
          IMPORTING
            ev_jobname             = DATA(lv_jobname)
            ev_jobcount            = DATA(lv_jobcount) ).

      CATCH cx_apj_rt INTO DATA(lx_apj).
        APPEND new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |No se pudo programar el envío: { lx_apj->get_text( ) }| )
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
