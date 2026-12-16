@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: hallazgos de una carga'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_ABG_ATC_HALL
  as select from zabg_atc_hall
  association [0..1] to zabg_atc_catal as _Catalogo on $projection.CatalogoId = _Catalogo.catalogo_id
{
  key hallazgo_id                          as HallazgoId,
      carga_id                             as CargaId,
      prioridad                            as Prioridad,
      case prioridad
        when '1' then 1
        when '2' then 2
        when '3' then 3
        else 0
      end                                  as PrioridadCriticality,
      case object_type
        when 'NOTA' then 'Decisión funcional'
        else 'Corrección'
      end                                  as TipoTarea,
      case object_type
        when 'NOTA' then cast( 'SI' as zde_abg_atc_categ )
        else _Catalogo.categoria
      end                                  as Categoria,
      check_title                          as CheckTitle,
      check_message                        as CheckMessage,
      object_name                          as ObjectName,
      object_type                          as ObjectType,
      paquete                              as Paquete,
      nota_sap                             as NotaSap,
      nota_texto                           as NotaTexto,
      ocurrencias                          as Ocurrencias,
      catalogo_id                          as CatalogoId,
      origen                               as Origen,
      case origen
      when 'I' then 'IA'
      when 'R' then 'Reglas'
      when 'M' then 'Manual'
      when 'S' then 'Sin clasificar'
      when 'C' then 'Catálogo'
      else ''
      end                                  as OrigenTexto,
      minutos_estimados                    as MinutosEstimados,
      division( minutos_estimados, 60, 1 ) as HorasEstimadas,
      minutos_reales                       as MinutosReales,
      estado                               as Estado,
      comentario                           as Comentario,
      _Catalogo.solucion                   as Solucion,
      @Semantics.user.createdBy: true
      created_by                           as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at                           as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by                as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at                as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at                      as LastChangedAt
}
