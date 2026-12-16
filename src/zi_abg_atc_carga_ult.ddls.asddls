@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: fecha de la última carga procesada'
define view entity ZI_ABG_ATC_CARGA_ULT
  as select from zabg_atc_carga
{
  max( created_at ) as CreatedAt
}
where estado = 'F' 
