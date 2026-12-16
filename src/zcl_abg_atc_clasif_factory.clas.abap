CLASS zcl_abg_atc_clasif_factory DEFINITION
  PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    "! Devuelve el clasificador activo según ZABG_ATC_CONFIG-CLASIFICADOR:
    "! GEMINI u OPENAI → IA compatible OpenAI (URL/modelo/clave en la tabla)
    "! SIMULADO → IA simulada · otro o vacío → reglas
    CLASS-METHODS crear
      RETURNING VALUE(clasificador) TYPE REF TO zif_abg_atc_clasificador.
ENDCLASS.


CLASS zcl_abg_atc_clasif_factory IMPLEMENTATION.

  METHOD crear.
    SELECT SINGLE FROM zabg_atc_config
      FIELDS valor
      WHERE clave = 'CLASIFICADOR'
      INTO @DATA(tipo).

    CASE to_upper( condense( tipo ) ).
      WHEN `GEMINI` OR `OPENAI`.
        clasificador = NEW zcl_abg_atc_clasif_ia( NEW zcl_abg_atc_llm_openai( ) ).
      WHEN `SIMULADO`.
        clasificador = NEW zcl_abg_atc_clasif_ia( NEW zcl_abg_atc_llm_simulado( ) ).
      WHEN OTHERS.
        clasificador = NEW zcl_abg_atc_clasif_reglas( ).
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
