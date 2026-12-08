@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Root'
define root view entity ZR_FI_REP_RESIDENTE
  as select from ztfi_reporte_vh as Reporte

    // Usuario en sesión (vista CDS sobre USR21)
    left outer to one join I_User as _Usuario
      on _Usuario.UserID = $session.user

    // Correo por defecto de la dirección del usuario (vista CDS sobre ADR6)
    left outer to one join I_AddressEmailAddress as _Correo
      on  _Correo.AddressID             = _Usuario.AddressID
      and _Correo.Person                = _Usuario.AddressPersonID
      and _Correo.IsDefaultEmailAddress = 'X'
{
      @EndUserText.label: 'Reporte'
  key Reporte.reporte      as Reporte,

      @EndUserText.label: 'Descripción'
      Reporte.descripcion  as Descripcion,

      // Valor por defecto del parámetro "Correo electrónico": correo del usuario en SU01
      @EndUserText.label: 'Correo del usuario'
      _Correo.EmailAddress as CorreoUsuario,

      // Valor por defecto del parámetro "Fecha"
      @EndUserText.label: 'Fecha actual'
      $session.system_date as FechaActual
}
