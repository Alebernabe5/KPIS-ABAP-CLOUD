@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: catálogo de errores'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_ABG_ATC_CATAL
  as select from zabg_atc_catal
  association [0..1] to ZI_ABG_ATC_CATEG_VH as _CategoriaVH
    on $projection.Categoria = _CategoriaVH.Categoria
  association [0..1] to ZI_ABG_ATC_CATAL_IMP as _Impacto
    on $projection.CatalogoId = _Impacto.CatalogoId
{
  key catalogo_id           as CatalogoId,
      check_title           as CheckTitle,
      check_message         as CheckMessage,
      categoria             as Categoria,
      _CategoriaVH.Texto    as CategoriaTexto,
      minutos_base          as MinutosBase,
      minutos_adicional     as MinutosAdicional,
      solucion              as Solucion,
      origen                as Origen,
      validado              as Validado,
      case validado
        when 'X' then 3
        else 2
      end                   as ValidadoCriticality,
      veces_visto           as VecesVisto,
//      Impacto en la ultima carga procesada 
      _Impacto.Hallazgos                       as ImpactoHallazgos,
      _Impacto.Filas                           as ImpactoFilas,
      division( _Impacto.Minutos, 60, 1 )      as ImpactoHoras,
      minutos_reales_total  as MinutosRealesTotal,
      cierres               as Cierres,
      case when cierres > 0
           then division( minutos_reales_total, cierres, 1 )
      end                   as MinutosRealesMedia,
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
