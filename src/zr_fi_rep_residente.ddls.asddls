@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Root'
define root view entity ZR_FI_REP_RESIDENTE
  as select from ztfi_reporte_vh as Reporte

    // Usuario en sesión: se usa para precargar el correo en el diálogo de envío
    left outer to one join I_BusinessUserBasic as _Usuario
      on _Usuario.UserID = $session.user
{
      @EndUserText.label: 'Reporte'
  key Reporte.reporte                                   as Reporte,

      @EndUserText.label: 'Descripción'
      Reporte.descripcion                               as Descripcion,

      // Valor por defecto del parámetro "Correo electrónico"
      @EndUserText.label: 'Correo del usuario'
      _Usuario._WorkplaceAddress.DefaultEmailAddress    as CorreoUsuario,

      // Valor por defecto del parámetro "Fecha"
      @EndUserText.label: 'Fecha actual'
      $session.system_date                              as FechaActual
}
