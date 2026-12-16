CLASS zcl_abg_atc_llm_claude DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_abg_atc_llm.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    CONSTANTS: c_url            TYPE string VALUE `https://api.anthropic.com/v1/messages`,
               c_version        TYPE string VALUE `2023-06-01`,
               c_modelo_defecto TYPE string VALUE `claude-sonnet-5-5`,
               c_max_tokens     TYPE i      VALUE 16000.

    " Cuerpo de la petición a la API de Claude (Messages API)
    TYPES: BEGIN OF ty_mensaje,
             role    TYPE string,
             content TYPE string,
           END OF ty_mensaje,
           tt_mensajes TYPE STANDARD TABLE OF ty_mensaje WITH EMPTY KEY.

    TYPES: BEGIN OF ty_peticion,
             model      TYPE string,
             max_tokens TYPE i,
             system     TYPE string,
             messages   TYPE tt_mensajes,
           END OF ty_peticion.

    " Respuesta: el texto viene en content[ ]-text
    TYPES: BEGIN OF ty_bloque,
             type TYPE string,
             text TYPE string,
           END OF ty_bloque,
           tt_bloques TYPE STANDARD TABLE OF ty_bloque WITH EMPTY KEY.

    TYPES: BEGIN OF ty_respuesta,
             content     TYPE tt_bloques,
             stop_reason TYPE string,
           END OF ty_respuesta.

    METHODS config
      IMPORTING clave        TYPE csequence
      RETURNING VALUE(valor) TYPE string.
ENDCLASS.


CLASS zcl_abg_atc_llm_claude IMPLEMENTATION.

  METHOD zif_abg_atc_llm~completar.
    " La clave de la API nunca va en el código: se lee de ZABG_ATC_CONFIG
    DATA(clave_api) = config( `CLAUDE_API_KEY` ).
    IF clave_api IS INITIAL.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `Falta CLAUDE_API_KEY en la tabla ZABG_ATC_CONFIG` ).
    ENDIF.

    DATA(modelo) = config( `CLAUDE_MODEL` ).
    IF modelo IS INITIAL.
      modelo = c_modelo_defecto.
    ENDIF.

    DATA(cuerpo) = /ui2/cl_json=>serialize(
      data        = VALUE ty_peticion( model      = modelo
                                       max_tokens = c_max_tokens
                                       system     = instrucciones
                                       messages   = VALUE #( ( role = `user` content = peticion ) ) )
      pretty_name = /ui2/cl_json=>pretty_mode-low_case ).

    " Llamada HTTPS a la API de Claude
    TRY.
        DATA(destino)   = cl_http_destination_provider=>create_by_url( c_url ).
        DATA(cliente)   = cl_web_http_client_manager=>create_by_http_destination( destino ).
        DATA(solicitud) = cliente->get_http_request( ).

        solicitud->set_header_field( i_name = `x-api-key`         i_value = clave_api ).
        solicitud->set_header_field( i_name = `anthropic-version` i_value = c_version ).
        solicitud->set_header_field( i_name = `content-type`      i_value = `application/json` ).
        solicitud->set_text( cuerpo ).

        DATA(resultado) = cliente->execute( if_web_http_client=>post ).
        DATA(estado)    = resultado->get_status( ).
        DATA(texto)     = resultado->get_text( ).
        cliente->close( ).

      CATCH cx_http_dest_provider_error cx_web_http_client_error INTO DATA(error_http).
        RAISE EXCEPTION NEW zcx_abg_atc_error(
          mensaje  = |No se puede llamar a Claude: { error_http->get_text( ) }|
          previous = error_http ).
    ENDTRY.

    " Cualquier código distinto de 200 = error (clave mal, sin saldo, modelo inexistente…)
    IF estado-code <> 200.
      RAISE EXCEPTION NEW zcx_abg_atc_error(
        mensaje = |Claude respondió { estado-code }: { substring( val = texto len = nmin( val1 = strlen( texto ) val2 = 200 ) ) }| ).
    ENDIF.

    DATA respuesta_api TYPE ty_respuesta.
    /ui2/cl_json=>deserialize( EXPORTING json        = texto
                                         pretty_name = /ui2/cl_json=>pretty_mode-low_case
                               CHANGING  data        = respuesta_api ).

    LOOP AT respuesta_api-content INTO DATA(bloque) WHERE type = `text`.
      respuesta = respuesta && bloque-text.
    ENDLOOP.

    IF respuesta_api-stop_reason = `max_tokens`.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `La respuesta de Claude se ha cortado (max_tokens): demasiados errores en una petición` ).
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
    " 1. Prueba de conexión: si falla, aquí se ve el motivo exacto
    TRY.
        DATA(eco) = zif_abg_atc_llm~completar( instrucciones = `Responde solo con la palabra OK.`
                                               peticion      = `Prueba de conexión desde SAP` ).
        out->write( |Conexión con Claude: { eco }| ).
      CATCH zcx_abg_atc_error INTO DATA(error).
        out->write( |ERROR: { error->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " 2. Prueba en seco: Claude clasifica 5 errores del catálogo (no se graba nada)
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
        DATA(clasificaciones) = NEW zcl_abg_atc_clasif_ia( NEW zcl_abg_atc_llm_claude( )
                                  )->zif_abg_atc_clasificador~clasificar( errores ).
      CATCH zcx_abg_atc_error INTO error.
        out->write( |ERROR: { error->get_text( ) }| ).
        RETURN.
    ENDTRY.

    out->write( `Clasificación (origen I = Claude, R = reglas):` ).
    LOOP AT catalogo INTO DATA(entrada).
      DATA(c) = VALUE zif_abg_atc_clasificador=>ty_clasificacion( clasificaciones[ catalogo_id = entrada-catalogo_id ] OPTIONAL ).
      out->write( |{ entrada-check_message }| ).
      out->write( |   → { c-origen } · { c-categoria } · { c-minutos_base }/{ c-minutos_adicional } · { c-solucion }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
