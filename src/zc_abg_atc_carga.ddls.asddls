@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: carga de archivos (proyección)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_ABG_ATC_CARGA
  provider contract transactional_query
  as projection on ZR_ABG_ATC_CARGA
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
      LastChangedAt
}
