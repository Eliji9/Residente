@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ayuda de búsqueda Reportes Residentes'
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'Reporte'
@ObjectModel.usageType: {
  serviceQuality: #A,
  sizeCategory:   #S,
  dataClass:      #CUSTOMIZING
}
@Search.searchable: true
@Consumption.ranked: true
define view entity ZI_FI_REP_RES_VH
  as select from ztfi_reporte_vh
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @ObjectModel.text.element: [ 'Descripcion' ]
      @EndUserText.label: 'Reporte'
  key reporte     as Reporte,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @Semantics.text: true
      @EndUserText.label: 'Descripción'
      descripcion as Descripcion
}
// Se excluye EL (Encaje Legal): no se envía desde esta app
where reporte <> 'EL'
