@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: horas por categoría'
@Metadata.allowExtensions: true
define view entity ZC_ABG_ATC_CARGA_CAT
  as select from ZI_ABG_ATC_CARGA_CAT
  association [0..1] to ZI_ABG_ATC_CARGA_RES as _Resumen
    on $projection.CargaId = _Resumen.CargaId
{
  key CargaId,
  key Categoria,
      case Categoria
        when 'ME' then 'Corrección mecánica'
        when 'LC' then 'Longitud de campo'
        when 'SI' then 'Simplificación S/4'
        when 'BD' then 'Acceso a BD / SQL'
        when 'SX' then 'Sintaxis o código muerto'
        when 'OT' then 'Otros'
        else 'Sin clasificar'
      end                                                  as CategoriaTexto,
      Hallazgos,
      Decisiones,
      Filas,
      Minutos,
      division( Minutos, 60, 1 )                           as Horas,
      case when _Resumen.MinutosTotal > 0
           then division( Minutos * 100, _Resumen.MinutosTotal, 1 )
      end                                                  as Porcentaje
}
