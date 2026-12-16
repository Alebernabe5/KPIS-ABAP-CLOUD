@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'ATC: notas SAP'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_ABG_ATC_NOTA
  as select from zabg_atc_nota
  association [0..1] to ZI_ABG_ATC_NOTA_IMP as _Impacto
    on $projection.NotaSap = _Impacto.NotaSap
{
  key nota_sap              as NotaSap,
      nota_texto            as NotaTexto,
      componente            as Componente,
      categoria_simplif     as CategoriaSimplif,
      minutos_extra         as MinutosExtra,
      case when minutos_extra > 0
           then 'Requiere decisión'
           else 'Informativa'
      end                   as TipoNota,
      case when minutos_extra > 0 then 1 else 0 end as TipoNotaCriticality,
      solucion              as Solucion,
      origen                as Origen,
      validado              as Validado,
      case validado
        when 'X' then 3
        else 2
      end                   as ValidadoCriticality,
//       Impacto en la última carga procesada
      _Impacto.Hallazgos                              as ImpactoHallazgos,
      _Impacto.Objetos                                as ImpactoObjetos,
      division( _Impacto.MinutosDecision, 60, 1 )     as ImpactoHoras,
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
