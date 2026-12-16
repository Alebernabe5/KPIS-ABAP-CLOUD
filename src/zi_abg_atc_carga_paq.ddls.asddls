@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: minutos por carga y paquete'
define view entity ZI_ABG_ATC_CARGA_PAQ
  as select from ZR_ABG_ATC_HALL
{
  key CargaId,
  key Paquete,
      count( * )                                                  as Hallazgos,
      count( distinct ObjectName )                                as Objetos,
      sum( Ocurrencias )                                          as Filas,
      sum( MinutosEstimados )                                     as Minutos,
      sum( case Prioridad when '1' then MinutosEstimados else 0 end ) as MinutosP1
}
where ObjectType <> 'NOTA'
group by CargaId, Paquete
