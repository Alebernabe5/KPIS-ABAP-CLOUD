@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: impacto de cada error en la última carga'
define view entity ZI_ABG_ATC_CATAL_IMP
  as select from zabg_atc_hall        as Hall
    inner join   zabg_atc_carga       as Carga  on Carga.carga_id   = Hall.carga_id
    inner join   ZI_ABG_ATC_CARGA_ULT as Ultima on Ultima.CreatedAt = Carga.created_at
{
  key Hall.catalogo_id              as CatalogoId,
      count( * )                    as Hallazgos,
      sum( Hall.ocurrencias )       as Filas,
      sum( Hall.minutos_estimados ) as Minutos
}
where Hall.object_type <> 'NOTA'
group by Hall.catalogo_id 
