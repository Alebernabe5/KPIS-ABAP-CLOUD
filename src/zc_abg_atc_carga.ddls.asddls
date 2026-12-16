@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: carga de archivos (proyección)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_ABG_ATC_CARGA
  provider contract transactional_query
  as projection on ZR_ABG_ATC_CARGA
  association [0..*] to ZC_ABG_ATC_CARGA_CAT as _Categorias
    on $projection.CargaId = _Categorias.CargaId
  association [0..*] to ZC_ABG_ATC_CARGA_PAQ as _Paquetes
    on $projection.CargaId = _Paquetes.CargaId
{
  key CargaId,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      Descripcion,
      Archivo,
      ArchivoMime,
      @Search.defaultSearchElement: true
      ArchivoNombre,
      Estado,
      EstadoCriticality,
      FilasLeidas,
      Mensaje,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt,
      Hallazgos,
      Decisiones,
      HorasTotal,
      HorasP1,
      HorasP2,
      HorasP3,
      HorasDecisiones,
      Cobertura,
      _Hallazgos : redirected to ZC_ABG_ATC_HALL,
      _Categorias,
      _Paquetes
}
