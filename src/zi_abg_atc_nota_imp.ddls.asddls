@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: impacto de cada nota en la última carga'
define view entity ZI_ABG_ATC_NOTA_IMP
  as select from zabg_atc_hall        as Hall
    inner join   zabg_atc_carga       as Carga  on Carga.carga_id   = Hall.carga_id
    inner join   ZI_ABG_ATC_CARGA_ULT as Ultima on Ultima.CreatedAt = Carga.created_at
{
  key Hall.nota_sap                                                                      as NotaSap,
      sum( cast( case Hall.object_type when 'NOTA' then 0 else 1 end as abap.int4 ) )   as Hallazgos,
      sum( cast( case Hall.object_type when 'NOTA' then Hall.ocurrencias else 0 end
                 as abap.int4 ) )                                                        as Objetos,
      sum( case Hall.object_type when 'NOTA' then Hall.minutos_estimados else 0 end )   as MinutosDecision
}
where Hall.nota_sap <> ''
group by Hall.nota_sap
