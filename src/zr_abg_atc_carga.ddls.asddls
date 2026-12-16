@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: carga de archivos'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_ABG_ATC_CARGA
  as select from zabg_atc_carga
  association [0..*] to ZR_ABG_ATC_HALL      as _Hallazgos on $projection.CargaId = _Hallazgos.CargaId

  association [0..1] to ZI_ABG_ATC_CARGA_RES as _Resumen   on $projection.CargaId = _Resumen.CargaId
{
  key carga_id                                             as CargaId,
      descripcion                                          as Descripcion,
      @Semantics.largeObject: { mimeType: 'ArchivoMime',
                                fileName: 'ArchivoNombre',
                                acceptableMimeTypes: [ 'text/csv',
                                                       'application/vnd.ms-excel',
                                                       'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' ],
                                contentDispositionPreference: #ATTACHMENT }
      archivo                                              as Archivo,
      @Semantics.mimeType: true
      archivo_mime                                         as ArchivoMime,
      archivo_nombre                                       as ArchivoNombre,
      estado                                               as Estado,
      case estado
        when 'F' then 3
        when 'P' then 2
        when 'E' then 1
        else 0
      end                                                  as EstadoCriticality,
      filas_leidas                                         as FilasLeidas,
      mensaje                                              as Mensaje,

//      KPIs: vienen del resumen agregado (una fila por carga)
      _Resumen.Tareas - _Resumen.Decisiones                as Hallazgos,
      _Resumen.Decisiones                                  as Decisiones,
      division( _Resumen.MinutosTotal,      60, 1 )        as HorasTotal,
      division( _Resumen.MinutosP1,         60, 1 )        as HorasP1,
      division( _Resumen.MinutosP2,         60, 1 )        as HorasP2,
      division( _Resumen.MinutosP3,         60, 1 )        as HorasP3,
      division( _Resumen.MinutosDecisiones, 60, 1 )        as HorasDecisiones,
      division( ( _Resumen.Tareas - _Resumen.Decisiones - _Resumen.SinClasificar ) * 100,
                _Resumen.Tareas - _Resumen.Decisiones, 1 ) as Cobertura,

      @Semantics.user.createdBy: true
      created_by                                           as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at                                           as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by                                as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at                                as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at                                      as LastChangedAt,

      _Hallazgos,
      _Resumen
}
