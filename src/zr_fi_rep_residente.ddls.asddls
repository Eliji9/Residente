@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Reportes Residentes - Root'
define root view entity ZR_FI_REP_RESIDENTE
  as select from ztfi_reporte_vh as Reporte
{
      @EndUserText.label: 'Reporte'
  key Reporte.reporte     as Reporte,

      @EndUserText.label: 'Descripción'
      Reporte.descripcion as Descripcion
}
