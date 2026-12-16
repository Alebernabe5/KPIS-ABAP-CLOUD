@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: ayuda de búsqueda de categorías'
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_ABG_ATC_CATEG_VH
  as select from DDCDS_CUSTOMER_DOMAIN_VALUE_T( p_domain_name: 'ZD_ABG_ATC_CATEG' )
{
      @ObjectModel.text.element: [ 'Texto' ]
  key cast( value_low as zde_abg_atc_categ ) as Categoria,
      @Semantics.text: true
      text                                   as Texto
}
where language = $session.system_language 
