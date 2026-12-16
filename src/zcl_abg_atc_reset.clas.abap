CLASS zcl_abg_atc_reset DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_abg_atc_reset IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Borra la base de conocimiento y los hallazgos para que la IA lo vuelva a clasificar todo
    "   al reprocesar. Las CARGAS (los archivos subidos) NO se borran: se reprocesan desde Fiori.
    CONSTANTS: c_confirmar        TYPE abap_bool VALUE abap_false,  " abap_true = borrar de verdad
               c_borrar_validados TYPE abap_bool VALUE abap_false.  " abap_true = borrar también lo validado

    SELECT COUNT(*) FROM zabg_atc_hall  INTO @DATA(hallazgos).
    SELECT COUNT(*) FROM zabg_atc_catal INTO @DATA(errores).
    SELECT COUNT(*) FROM zabg_atc_catal WHERE validado = @abap_true INTO @DATA(errores_validados).
    SELECT COUNT(*) FROM zabg_atc_nota  INTO @DATA(notas).
    SELECT COUNT(*) FROM zabg_atc_nota  WHERE validado = @abap_true INTO @DATA(notas_validadas).

    out->write( |Hallazgos: { hallazgos }| ).
    out->write( |Catálogo: { errores } errores ({ errores_validados } validados)| ).
    out->write( |Notas: { notas } ({ notas_validadas } validadas)| ).

    IF c_confirmar = abap_false.
      out->write( `SIMULACIÓN: no se ha borrado nada. Pon c_confirmar = abap_true y vuelve a pulsar F9.` ).
      RETURN.
    ENDIF.

    DELETE FROM zabg_atc_hall.

    IF c_borrar_validados = abap_true.
      DELETE FROM zabg_atc_catal.
      DELETE FROM zabg_atc_nota.
    ELSE.
      DELETE FROM zabg_atc_catal WHERE validado = @abap_false.
      DELETE FROM zabg_atc_nota  WHERE validado = @abap_false.
    ENDIF.

    COMMIT WORK.

    SELECT COUNT(*) FROM zabg_atc_catal INTO @DATA(errores_quedan).
    SELECT COUNT(*) FROM zabg_atc_nota  INTO @DATA(notas_quedan).
    out->write( |BORRADO. Quedan { errores_quedan } errores y { notas_quedan } notas (los validados que se conservan).| ).
    out->write( `Ahora reprocesa las cargas desde Fiori (botón Procesar): la IA clasificará todo lo nuevo.` ).
  ENDMETHOD.

ENDCLASS.
