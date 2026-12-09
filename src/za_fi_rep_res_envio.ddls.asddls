@EndUserText.label: 'Parámetros envío Reportes Residentes'
define root abstract entity ZA_FI_REP_RES_ENVIO
{
  @EndUserText.label: 'Sociedad'
  @Consumption.valueHelpDefinition: [{
    entity: { name: 'I_CompanyCodeVH', element: 'CompanyCode' }
  }]
  Sociedad : bukrs;

  @EndUserText.label: 'Fecha'
  @UI.defaultValue: #( 'ELEMENT_OF_REFERENCED_ENTITY: FechaActual' )
  Fecha    : abap.dats;

  // Por defecto: correo del usuario en sesión.
  // Si se deja vacío, se envía a los correos del CBO ZZ1_MAIL_REP_RESIDENTES_HN.
  @EndUserText.label: 'Correo electrónico'
  @UI.defaultValue: #( 'ELEMENT_OF_REFERENCED_ENTITY: CorreoUsuario' )
  Correo   : abap.char(241);
}
