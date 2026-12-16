@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: notas SAP (proyección)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_ABG_ATC_NOTA
  provider contract transactional_query
  as projection on ZR_ABG_ATC_NOTA
{
      @Search.defaultSearchElement: true
  key NotaSap,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      NotaTexto,
      Componente,
      CategoriaSimplif,
      MinutosExtra,
      TipoNota,
      TipoNotaCriticality,
      Solucion,
      Origen,
      Validado,
      ValidadoCriticality,
      ImpactoHallazgos,
      ImpactoObjetos,
      ImpactoHoras,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt
}
