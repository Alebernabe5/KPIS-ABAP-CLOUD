CLASS zcl_abg_atc_llm_openai DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    "! Conexión GENÉRICA con cualquier IA de formato compatible con OpenAI (Chat Completions):
    "! Google Gemini, Mistral, Groq, OpenRouter, Ollama… Se cambia de proveedor en ZABG_ATC_CONFIG
    "! (LLM_URL, LLM_MODEL, LLM_API_KEY), sin tocar código.
    INTERFACES zif_abg_atc_llm.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    CONSTANTS: c_url_defecto    TYPE string VALUE `https://generativelanguage.googleapis.com/v1beta/openai/chat/completions`,
               c_modelo_defecto TYPE string VALUE `gemini-3.5-flash-lite`.

    " ── Petición (Chat Completions) ──
    TYPES: BEGIN OF ty_mensaje,
             role    TYPE string,
             content TYPE string,
           END OF ty_mensaje,
           tt_mensajes TYPE STANDARD TABLE OF ty_mensaje WITH EMPTY KEY.

    TYPES: BEGIN OF ty_peticion,
             model    TYPE string,
             messages TYPE tt_mensajes,
           END OF ty_peticion.

    " ── Respuesta: el texto viene en choices[ 1 ]-message-content ──
    TYPES: BEGIN OF ty_opcion,
             message       TYPE ty_mensaje,
             finish_reason TYPE string,
           END OF ty_opcion,
           tt_opciones TYPE STANDARD TABLE OF ty_opcion WITH EMPTY KEY.

    TYPES: BEGIN OF ty_respuesta,
             choices TYPE tt_opciones,
           END OF ty_respuesta.

    METHODS config
      IMPORTING clave        TYPE csequence
      RETURNING VALUE(valor) TYPE string.
ENDCLASS.


CLASS zcl_abg_atc_llm_openai IMPLEMENTATION.

  METHOD zif_abg_atc_llm~completar.
    " URL, modelo y clave salen de ZABG_ATC_CONFIG: la clave nunca va en el código
    DATA(clave_api) = config( `LLM_API_KEY` ).
    IF clave_api IS INITIAL.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `Falta LLM_API_KEY en la tabla ZABG_ATC_CONFIG` ).
    ENDIF.

    DATA(url) = config( `LLM_URL` ).
    IF url IS INITIAL.
      url = c_url_defecto.
    ENDIF.

    DATA(modelo) = config( `LLM_MODEL` ).
    IF modelo IS INITIAL.
      modelo = c_modelo_defecto.
    ENDIF.

    " Las instrucciones van como mensaje de sistema y nuestro JSON como mensaje del usuario
    DATA(cuerpo) = /ui2/cl_json=>serialize(
      data        = VALUE ty_peticion( model    = modelo
                                       messages = VALUE #( ( role = `system` content = instrucciones )
                                                           ( role = `user`   content = peticion ) ) )
      pretty_name = /ui2/cl_json=>pretty_mode-low_case ).

    TRY.
        DATA(destino)   = cl_http_destination_provider=>create_by_url( url ).
        DATA(cliente)   = cl_web_http_client_manager=>create_by_http_destination( destino ).
        DATA(solicitud) = cliente->get_http_request( ).

        solicitud->set_header_field( i_name = `Authorization` i_value = |Bearer { clave_api }| ).
        solicitud->set_header_field( i_name = `Content-Type`  i_value = `application/json` ).
        solicitud->set_text( cuerpo ).

        DATA(resultado) = cliente->execute( if_web_http_client=>post ).
        DATA(estado)    = resultado->get_status( ).
        DATA(texto)     = resultado->get_text( ).
        cliente->close( ).

      CATCH cx_http_dest_provider_error cx_web_http_client_error INTO DATA(error_http).
        RAISE EXCEPTION NEW zcx_abg_atc_error(
          mensaje  = |No se puede llamar a la IA: { error_http->get_text( ) }|
          previous = error_http ).
    ENDTRY.

    IF estado-code <> 200.
      RAISE EXCEPTION NEW zcx_abg_atc_error(
        mensaje = |La IA respondió { estado-code }: { substring( val = texto len = nmin( val1 = strlen( texto ) val2 = 300 ) ) }| ).
    ENDIF.

    DATA respuesta_api TYPE ty_respuesta.
    /ui2/cl_json=>deserialize( EXPORTING json        = texto
                                         pretty_name = /ui2/cl_json=>pretty_mode-low_case
                               CHANGING  data        = respuesta_api ).

    DATA(opcion) = VALUE ty_opcion( respuesta_api-choices[ 1 ] OPTIONAL ).
    respuesta = opcion-message-content.

    IF opcion-finish_reason = `length`.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `La respuesta de la IA se ha cortado (demasiado larga)` ).
    ENDIF.
    IF respuesta IS INITIAL.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `La IA ha devuelto una respuesta vacía` ).
    ENDIF.
  ENDMETHOD.


  METHOD config.
    SELECT SINGLE FROM zabg_atc_config
      FIELDS valor
      WHERE clave = @clave
      INTO @DATA(valor_bd).
    valor = condense( valor_bd ).
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    " 1. Prueba de conexión
    TRY.
        DATA(eco) = zif_abg_atc_llm~completar( instrucciones = `Responde solo con la palabra OK.`
                                               peticion      = `Prueba de conexión desde SAP` ).
        out->write( |Conexión con la IA ({ config( `LLM_MODEL` ) }): { eco }| ).
      CATCH zcx_abg_atc_error INTO DATA(error).
        out->write( |ERROR: { error->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " 2. Prueba en seco: la IA clasifica 5 errores del catálogo (no se graba nada)
    SELECT FROM zabg_atc_catal
      FIELDS catalogo_id, check_title, check_message
      ORDER BY veces_visto DESCENDING
      INTO TABLE @DATA(catalogo)
      UP TO 5 ROWS.

    DATA(errores) = VALUE zif_abg_atc_clasificador=>tt_errores(
      FOR fila IN catalogo ( catalogo_id   = fila-catalogo_id
                             check_title   = fila-check_title
                             check_message = fila-check_message ) ).

    TRY.
        DATA(clasificaciones) = NEW zcl_abg_atc_clasif_ia( NEW zcl_abg_atc_llm_openai( )
                                  )->zif_abg_atc_clasificador~clasificar( errores ).
      CATCH zcx_abg_atc_error INTO error.
        out->write( |ERROR: { error->get_text( ) }| ).
        RETURN.
    ENDTRY.

    out->write( `Clasificación (origen I = IA, R = reglas):` ).
    LOOP AT catalogo INTO DATA(entrada).
      DATA(c) = VALUE zif_abg_atc_clasificador=>ty_clasificacion( clasificaciones[ catalogo_id = entrada-catalogo_id ] OPTIONAL ).
      out->write( |{ entrada-check_message }| ).
      out->write( |   → { c-origen } · { c-categoria } · { c-minutos_base }/{ c-minutos_adicional } · { c-solucion }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
