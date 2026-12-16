@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: hallazgos (proyección)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_ABG_ATC_HALL
  provider contract transactional_query
  as projection on ZR_ABG_ATC_HALL
{
  key HallazgoId,
      CargaId,
      Prioridad,
      PrioridadCriticality,
      TipoTarea,
      Categoria,
      @Search.defaultSearchElement: true
      CheckTitle,
      @Search.defaultSearchElement: true
      CheckMessage,
      @Search.defaultSearchElement: true
      ObjectName,
      ObjectType,
      Paquete,
      NotaSap,
      NotaTexto,
      Ocurrencias,
      CatalogoId,
      @ObjectModel.text.element: [ 'OrigenTexto' ]
      Origen,
      OrigenTexto,
      MinutosEstimados,
      HorasEstimadas,
      MinutosReales,
      Estado,
      Comentario,
      Solucion,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt
}
