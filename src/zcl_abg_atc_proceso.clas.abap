CLASS zcl_abg_atc_proceso DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_bgmc_op_single.
    INTERFACES if_oo_adt_classrun.

    METHODS constructor
      IMPORTING carga_id TYPE sysuuid_x16 OPTIONAL.

  PRIVATE SECTION.
    DATA carga_id TYPE sysuuid_x16.

    METHODS grabar
      IMPORTING resultado TYPE zcl_abg_atc_estimador=>ty_resultado.

    METHODS actualizar_carga
      IMPORTING estado  TYPE zde_abg_atc_est_carga
                filas   TYPE i
                mensaje TYPE zabg_atc_carga-mensaje.
ENDCLASS.


CLASS zcl_abg_atc_proceso IMPLEMENTATION.

  METHOD constructor.
    me->carga_id = carga_id.
  ENDMETHOD.


    METHOD if_oo_adt_classrun~main.
    " Prueba síncrona (sin bgPF): procesa la última carga y GRABA de verdad
    SELECT FROM zabg_atc_carga
      FIELDS carga_id, archivo_nombre
      ORDER BY created_at DESCENDING
      INTO TABLE @DATA(cargas)
      UP TO 1 ROWS.

    IF cargas IS INITIAL.
      out->write( `No hay ninguna carga. Sube un archivo desde Fiori.` ).
      RETURN.
    ENDIF.


    DATA(id_carga) = cargas[ 1 ]-carga_id.

    TRY.
        NEW zcl_abg_atc_proceso( id_carga )->if_bgmc_op_single~execute( ).
        COMMIT WORK.
      CATCH cx_bgmc_operation INTO DATA(error).
        out->write( |ERROR: { error->get_text( ) }| ).
        RETURN.
    ENDTRY.

    SELECT SINGLE FROM zabg_atc_carga
      FIELDS estado, filas_leidas, mensaje
      WHERE carga_id = @id_carga
      INTO @DATA(carga).

    out->write( |Archivo: { cargas[ 1 ]-archivo_nombre }| ).
    out->write( |Estado: { carga-estado } · Filas leídas: { carga-filas_leidas }| ).
    out->write( |Mensaje: { carga-mensaje }| ).
  ENDMETHOD.


    METHOD if_bgmc_op_single~execute.
    DATA resultado     TYPE zcl_abg_atc_estimador=>ty_resultado.
    DATA mensaje_error TYPE string.

    " ── Fase de MODIFICACIÓN: leer y calcular (aquí no se escribe en BD) ──
    SELECT SINGLE FROM zabg_atc_carga
      FIELDS archivo
      WHERE carga_id = @carga_id
      INTO @DATA(archivo).

    IF sy-subrc <> 0.
      mensaje_error = `La carga no existe`.
    ELSE.
      TRY.
          DATA(filas) = NEW zcl_abg_atc_lector( )->leer( archivo ).
          resultado   = NEW zcl_abg_atc_estimador( )->estimar( carga_id = carga_id
                                                                filas    = filas ).
        CATCH zcx_abg_atc_error INTO DATA(error).
          mensaje_error = error->get_text( ).
      ENDTRY.
    ENDIF.

    " ── Fase de GUARDADO: a partir de aquí sí se escribe ──
    cl_abap_tx=>save( ).

    IF mensaje_error IS NOT INITIAL.
      actualizar_carga( estado = 'E' filas = 0 mensaje = CONV #( mensaje_error ) ).
      RETURN.
    ENDIF.

    grabar( resultado ).

    " Las decisiones son hallazgos de tipo NOTA: se cuentan aparte
    DATA(total)     = lines( resultado-hallazgos ) - resultado-decisiones.
    DATA(cobertura) = COND decfloat16(
      WHEN total = 0 THEN 0
      ELSE CONV decfloat16( resultado-hallazgos_estimados ) * 100 / total ).
    DATA(horas)     = CONV decfloat16( resultado-minutos_total ) / 60.

    DATA(resumen) = |{ total } hallazgos · { resultado-hallazgos_estimados } estimados ({ cobertura DECIMALS = 1 } %)|
                 && | · { resultado-decisiones } decisiones · { horas DECIMALS = 1 } h|
                 && | · { lines( resultado-catalogo_nuevo ) } errores nuevos · { resultado-errores_clasificados } clasificados|.
    IF resultado-aviso IS NOT INITIAL.
      resumen = |{ resumen } · { resultado-aviso }|.
    ENDIF.

    actualizar_carga( estado  = 'F'
                      filas   = resultado-filas
                      mensaje = CONV #( resumen ) ).
  ENDMETHOD.


    METHOD grabar.
    " 1. Base de conocimiento: errores y notas nuevos o que han recibido tiempo
    IF resultado-catalogo_nuevo IS NOT INITIAL.
      INSERT zabg_atc_catal FROM TABLE @resultado-catalogo_nuevo.
    ENDIF.
    IF resultado-catalogo_actualizado IS NOT INITIAL.
      UPDATE zabg_atc_catal FROM TABLE @resultado-catalogo_actualizado.
    ENDIF.
    IF resultado-notas_nuevas IS NOT INITIAL.
      INSERT zabg_atc_nota FROM TABLE @resultado-notas_nuevas ACCEPTING DUPLICATE KEYS.
    ENDIF.
    IF resultado-notas_actualizadas IS NOT INITIAL.
      UPDATE zabg_atc_nota FROM TABLE @resultado-notas_actualizadas.
    ENDIF.

    " 2. Cada error que aparece en esta carga: una vez más visto
    DATA rango TYPE RANGE OF sysuuid_x16.
    rango = VALUE #( FOR id IN resultado-catalogo_visto ( sign = 'I' option = 'EQ' low = id ) ).
    IF rango IS NOT INITIAL.
      UPDATE zabg_atc_catal SET veces_visto = veces_visto + 1 WHERE catalogo_id IN @rango.
    ENDIF.

    " 3. Hallazgos (incluidas las decisiones): fuera los de un proceso anterior, dentro los nuevos
    DELETE FROM zabg_atc_hall WHERE carga_id = @carga_id.
    INSERT zabg_atc_hall FROM TABLE @resultado-hallazgos.
  ENDMETHOD.


  METHOD actualizar_carga.
    DATA ahora TYPE timestampl.
    GET TIME STAMP FIELD ahora.

    UPDATE zabg_atc_carga
      SET estado                = @estado,
          filas_leidas          = @filas,
          mensaje               = @mensaje,
          local_last_changed_at = @ahora,
          last_changed_at       = @ahora
      WHERE carga_id = @carga_id.
  ENDMETHOD.

ENDCLASS.
