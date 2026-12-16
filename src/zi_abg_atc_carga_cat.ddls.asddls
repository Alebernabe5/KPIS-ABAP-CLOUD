@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: minutos por carga y categoría'
define view entity ZI_ABG_ATC_CARGA_CAT
  as select from ZR_ABG_ATC_HALL
{
  key CargaId,
  key Categoria,
      sum( cast( case ObjectType when 'NOTA' then 0 else 1 end as abap.int4 ) )  as Hallazgos,
      sum( cast( case ObjectType when 'NOTA' then 1 else 0 end as abap.int4 ) )  as Decisiones,
      sum( cast( case ObjectType when 'NOTA' then 0 else Ocurrencias end as abap.int4 ) ) as Filas,
      sum( MinutosEstimados )                                                    as Minutos
}
group by CargaId, Categoria
