@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Root'
define root view entity ZR_FI_REP_RESIDENTE
  as select from ztfi_reporte_vh as Reporte

    // Dirección clásica del usuario en sesión (SU01): USR21 -> ADR6
    left outer to one join usr21 as _Usr21
      on _Usr21.bname = $session.user

    left outer to one join adr6 as _Adr6
      on  _Adr6.addrnumber = _Usr21.addrnumber
      and _Adr6.persnumber = _Usr21.persnumber
      and _Adr6.flgdefault = 'X'
{
      @EndUserText.label: 'Reporte'
  key Reporte.reporte     as Reporte,

      @EndUserText.label: 'Descripción'
      Reporte.descripcion as Descripcion,

      // Valor por defecto del parámetro "Correo electrónico": correo del usuario en SU01
      @EndUserText.label: 'Correo del usuario'
      _Adr6.smtp_addr     as CorreoUsuario,

      // Valor por defecto del parámetro "Fecha"
      @EndUserText.label: 'Fecha actual'
      $session.system_date as FechaActual
}
