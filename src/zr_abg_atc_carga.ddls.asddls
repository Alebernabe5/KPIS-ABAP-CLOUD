@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: carga de archivos'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_ABG_ATC_CARGA
  as select from zabg_atc_carga
{
  key carga_id              as CargaId,
      descripcion           as Descripcion,
      @Semantics.largeObject: { mimeType: 'ArchivoMime',
                                fileName: 'ArchivoNombre',
                                acceptableMimeTypes: [ 'text/csv',
                                                       'application/vnd.ms-excel',
                                                       'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' ],
                                contentDispositionPreference: #ATTACHMENT }
      archivo               as Archivo,
      @Semantics.mimeType: true
      archivo_mime          as ArchivoMime,
      archivo_nombre        as ArchivoNombre,
      estado                as Estado,
      case estado
        when 'F' then 3
        when 'P' then 2
        when 'E' then 1
        else 0
      end                   as EstadoCriticality,
      filas_leidas          as FilasLeidas,
      mensaje               as Mensaje,
      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt
}
