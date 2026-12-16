@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: resumen de horas por carga'
define view entity ZI_ABG_ATC_CARGA_RES
  as select from zabg_atc_hall
{
  key carga_id                                                     as CargaId,
      count( * )                                                   as Tareas,
      sum( cast( case object_type when 'NOTA' then 1 else 0 end as abap.int4 ) ) as Decisiones,
      sum( cast( case when object_type <> 'NOTA' and origen = 'S'
                      then 1 else 0 end as abap.int4 ) )            as SinClasificar,
      sum( minutos_estimados )                                     as MinutosTotal,
      sum( case prioridad when '1' then minutos_estimados else 0 end ) as MinutosP1,
      sum( case prioridad when '2' then minutos_estimados else 0 end ) as MinutosP2,
      sum( case prioridad when '3' then minutos_estimados else 0 end ) as MinutosP3,
      sum( case object_type when 'NOTA' then minutos_estimados else 0 end ) as MinutosDecisiones
}
group by carga_id
