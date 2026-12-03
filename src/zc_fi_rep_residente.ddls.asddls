@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Proyección'
@Metadata.allowExtensions: true
@Search.searchable: true
@ObjectModel.semanticKey: [ 'Reporte' ]
define root view entity ZC_FI_REP_RESIDENTE
  provider contract transactional_query
  as projection on ZR_FI_REP_RESIDENTE
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @ObjectModel.text.element: [ 'Descripcion' ]
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_FI_REP_RES_VH', element: 'Reporte' }
      }]
  key Reporte,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      Descripcion,

      CorreoUsuario,

      FechaActual
}
