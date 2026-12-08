@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Root'
define root view entity ZR_FI_REP_RESIDENTE
  as select from ztfi_reporte_vh as Reporte

    // Usuario en sesión con Business User (BP de empleado)
    left outer to one join I_BusinessUserBasic as _Usuario
      on _Usuario.UserID = $session.user

    // Usuario en sesión con dirección clásica (SU01): USR21 -> ADR6
    left outer to one join usr21 as _Usr21
      on _Usr21.bname = $session.user

    left outer to one join adr6 as _Adr6
      on  _Adr6.addrnumber = _Usr21.addrnumber
      and _Adr6.persnumber = _Usr21.persnumber
      and _Adr6.flgdefault = 'X'
{
      @EndUserText.label: 'Reporte'
  key Reporte.reporte                                   as Reporte,

      @EndUserText.label: 'Descripción'
      Reporte.descripcion                               as Descripcion,

      // Valor por defecto del parámetro "Correo electrónico":
      // 1) correo del Business User; 2) si no tiene, correo de la dirección clásica (SU01)
      @EndUserText.label: 'Correo del usuario'
      coalesce( _Usuario._WorkplaceAddress.DefaultEmailAddress,
                _Adr6.smtp_addr )                       as CorreoUsuario,

      // Valor por defecto del parámetro "Fecha"
      @EndUserText.label: 'Fecha actual'
      $session.system_date                              as FechaActual
}
