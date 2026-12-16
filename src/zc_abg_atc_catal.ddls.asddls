@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: catálogo de errores (proyección)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_ABG_ATC_CATAL
  provider contract transactional_query
  as projection on ZR_ABG_ATC_CATAL
{
  key CatalogoId,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      CheckTitle,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      CheckMessage,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_ABG_ATC_CATEG_VH', element: 'Categoria' } }]
      @ObjectModel.text.element: [ 'CategoriaTexto' ]
      Categoria,
      CategoriaTexto,
      MinutosBase,
      MinutosAdicional,
      Solucion,
      Origen,
      Validado,
      ValidadoCriticality,
      VecesVisto,
      ImpactoHallazgos,
      ImpactoFilas,
      ImpactoHoras,
      MinutosRealesTotal,
      Cierres,
      MinutosRealesMedia,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt
}
