@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: horas por paquete'
@Metadata.allowExtensions: true
define view entity ZC_ABG_ATC_CARGA_PAQ
  as select from ZI_ABG_ATC_CARGA_PAQ
  association [0..1] to ZI_ABG_ATC_CARGA_RES as _Resumen
    on $projection.CargaId = _Resumen.CargaId
{
  key CargaId,
  key Paquete,
      Hallazgos,
      Objetos,
      Filas,
      Minutos,
      division( Minutos, 60, 1 )    as Horas,
      division( MinutosP1, 60, 1 )  as HorasP1,
      case when _Resumen.MinutosTotal - _Resumen.MinutosDecisiones > 0
           then division( Minutos * 100,
                          _Resumen.MinutosTotal - _Resumen.MinutosDecisiones, 1 )
      end                           as Porcentaje
}
