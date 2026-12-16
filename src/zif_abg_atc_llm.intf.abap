INTERFACE zif_abg_atc_llm
  PUBLIC.
  METHODS completar
    IMPORTING instrucciones    TYPE string
              peticion         TYPE string
    RETURNING VALUE(respuesta) TYPE string
    RAISING   zcx_abg_atc_error.

ENDINTERFACE.
