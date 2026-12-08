*======================================================================
* Cambio en la clase existente ZCL_SEND_EXCEL_MAIL (job ZJT_REP_RESIDENTES_JOB)
* Objetivo: nuevo parámetro opcional P_MAIL para el envío desde la app.
*   - P_MAIL lleno  -> se envía solo a ese correo.
*   - P_MAIL vacío  -> se envía a los correos del CBO (GET_MAILTO), como hoy.
* Las ejecuciones actuales del job (sin P_MAIL) siguen funcionando igual.
*======================================================================

*----------------------------------------------------------------------
* 1) IF_APJ_DT_EXEC_OBJECT~GET_PARAMETERS
*    Agregar esta línea a ET_PARAMETER_DEF, junto a S_IDREP, P_BURKS, P_DATE:
*----------------------------------------------------------------------
      ( selname        = 'P_MAIL'
        kind           = if_apj_dt_exec_object=>parameter
        datatype       = 'C'
        length         = 241
        param_text     = 'Correo destinatario (vacío = CBO)'
        lowercase_ind  = abap_true
        changeable_ind = abap_true )

*----------------------------------------------------------------------
* 2) IF_APJ_RT_EXEC_OBJECT~EXECUTE
*----------------------------------------------------------------------

* 2.1 Declarar la variable junto a lv_company_code / lv_date:
    DATA lv_mail TYPE string.

* 2.2 En el CASE ls_parameter-selname, agregar el WHEN:
        WHEN 'P_MAIL'.
          lv_mail = condense( CONV string( ls_parameter-low ) ).

* 2.3 Justo DESPUÉS de:
*       get_mailto( IMPORTING et_mail = DATA(lt_mailto) ).
*       APPEND '...' TO lt_mailto.
*     agregar:
    IF lv_mail IS NOT INITIAL.
      lt_mailto = VALUE #( ( CONV #( lv_mail ) ) ).
    ENDIF.

*----------------------------------------------------------------------
* 3) Después de activar la clase, abrir el Job Catalog Entry
*    ZCE_REP_RESIDENTES_JOB y confirmar que aparece el parámetro P_MAIL
*    (si no aparece, actualizar/volver a guardar la entrada del catálogo).
*----------------------------------------------------------------------
