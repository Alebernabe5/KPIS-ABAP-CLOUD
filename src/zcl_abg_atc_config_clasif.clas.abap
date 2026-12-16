CLASS zcl_abg_atc_config_clasif DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_abg_atc_config_clasif IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Elige qué clasificador usa el proceso de cargas: REGLAS, GEMINI, CLAUDE o SIMULADO.
    " (No contiene secretos: se puede transportar y ejecutar cuando se quiera cambiar.)
    CONSTANTS c_clasificador TYPE string VALUE `GEMINI`.

    MODIFY zabg_atc_config FROM @( VALUE zabg_atc_config( clave = 'CLASIFICADOR' valor = c_clasificador ) ).

    SELECT FROM zabg_atc_config
      FIELDS clave, valor
      ORDER BY clave
      INTO TABLE @DATA(config).

    out->write( |Clasificador activo: { c_clasificador }| ).
    LOOP AT config INTO DATA(linea).
      " Las claves de API nunca se muestran
      out->write( |{ linea-clave }: { COND string( WHEN linea-clave CP '*API_KEY' THEN `********` ELSE linea-valor ) }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
