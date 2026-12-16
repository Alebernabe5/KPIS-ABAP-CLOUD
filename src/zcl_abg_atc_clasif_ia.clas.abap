CLASS zcl_abg_atc_clasif_ia DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_abg_atc_clasificador.

    " Petición de ERRORES que se envía a la IA (se convierte a JSON)
    TYPES: BEGIN OF ty_ejemplo,
             check             TYPE string,
             mensaje           TYPE string,
             categoria         TYPE string,
             minutos_base      TYPE i,
             minutos_adicional TYPE i,
           END OF ty_ejemplo,
           tt_ejemplos TYPE STANDARD TABLE OF ty_ejemplo WITH EMPTY KEY.

    TYPES: BEGIN OF ty_error_ia,
             id         TYPE i,
             check      TYPE string,
             mensaje    TYPE string,
             nota       TYPE string,
             nota_texto TYPE string,
           END OF ty_error_ia,
           tt_errores_ia TYPE STANDARD TABLE OF ty_error_ia WITH EMPTY KEY.

    TYPES: BEGIN OF ty_peticion_errores,
             ejemplos TYPE tt_ejemplos,
             errores  TYPE tt_errores_ia,
           END OF ty_peticion_errores.

    " Respuesta de la IA para ERRORES
    TYPES: BEGIN OF ty_respuesta_error,
             id                TYPE i,
             categoria         TYPE string,
             minutos_base      TYPE i,
             minutos_adicional TYPE i,
             solucion          TYPE string,
           END OF ty_respuesta_error,
           tt_respuesta_errores TYPE STANDARD TABLE OF ty_respuesta_error WITH EMPTY KEY.

    TYPES: BEGIN OF ty_respuesta_errores,
             errores TYPE tt_respuesta_errores,
           END OF ty_respuesta_errores.

    " Petición de NOTAS
    TYPES: BEGIN OF ty_ejemplo_nota,
             titulo           TYPE string,
             minutos_decision TYPE i,
           END OF ty_ejemplo_nota,
           tt_ejemplos_notas TYPE STANDARD TABLE OF ty_ejemplo_nota WITH EMPTY KEY.

    TYPES: BEGIN OF ty_nota_ia,
             id       TYPE i,
             nota     TYPE string,
             titulo   TYPE string,
             mensajes TYPE string_table,
           END OF ty_nota_ia,
           tt_notas_ia TYPE STANDARD TABLE OF ty_nota_ia WITH EMPTY KEY.

    TYPES: BEGIN OF ty_peticion_notas,
             ejemplos TYPE tt_ejemplos_notas,
             notas    TYPE tt_notas_ia,
           END OF ty_peticion_notas.

    " Respuesta de la IA para NOTAS
    TYPES: BEGIN OF ty_respuesta_nota,
             id               TYPE i,
             minutos_decision TYPE i,
             solucion         TYPE string,
           END OF ty_respuesta_nota,
           tt_respuesta_notas TYPE STANDARD TABLE OF ty_respuesta_nota WITH EMPTY KEY.

    TYPES: BEGIN OF ty_respuesta_notas,
             notas TYPE tt_respuesta_notas,
           END OF ty_respuesta_notas.

    "llm: cómo se llega al modelo (simulado, ISLM, HTTP…)
    "respaldo: quién clasifica si la IA falla o responde mal (por defecto, las reglas)
    METHODS constructor
      IMPORTING llm      TYPE REF TO zif_abg_atc_llm
                respaldo TYPE REF TO zif_abg_atc_clasificador OPTIONAL.

  PRIVATE SECTION.
    CONSTANTS: c_max_ejemplos TYPE i VALUE 30,
               c_max_base     TYPE i VALUE 960,
               c_max_decision TYPE i VALUE 2400.

    DATA llm      TYPE REF TO zif_abg_atc_llm.
    DATA respaldo TYPE REF TO zif_abg_atc_clasificador.

    METHODS instrucciones_errores
      RETURNING VALUE(instrucciones) TYPE string.

    METHODS instrucciones_notas
      RETURNING VALUE(instrucciones) TYPE string.

    METHODS extraer_json
      IMPORTING texto       TYPE string
      RETURNING VALUE(json) TYPE string
      RAISING   zcx_abg_atc_error.

    METHODS categoria_valida
      IMPORTING categoria     TYPE string
      RETURNING VALUE(valida) TYPE abap_bool.
ENDCLASS.


CLASS zcl_abg_atc_clasif_ia IMPLEMENTATION.

  METHOD constructor.
    me->llm      = llm.
    me->respaldo = COND #( WHEN respaldo IS BOUND THEN respaldo
                           ELSE NEW zcl_abg_atc_clasif_reglas( ) ).
  ENDMETHOD.


  METHOD zif_abg_atc_clasificador~clasificar.
    IF errores IS INITIAL.
      RETURN.
    ENDIF.

    "Las reglas clasifican todo. Si la IA falla o responde mal, se usa esto
    DATA(por_reglas) = respaldo->clasificar( errores ).

    " Errores ya validados por una persona como ejemplos + errores a clasificar.
    "    Solo textos genéricos de SAP: nunca código ni nombres de objetos (D19)
    DATA peticion TYPE ty_peticion_errores.

    SELECT FROM zabg_atc_catal
      FIELDS check_title, check_message, categoria, minutos_base, minutos_adicional
      WHERE validado = @abap_true
      ORDER BY veces_visto DESCENDING
      INTO TABLE @DATA(validados)
      UP TO @c_max_ejemplos ROWS.

    peticion-ejemplos = VALUE #( FOR v IN validados
                                 ( check             = v-check_title
                                   mensaje           = v-check_message
                                   categoria         = v-categoria
                                   minutos_base      = v-minutos_base
                                   minutos_adicional = v-minutos_adicional ) ).

    " Ids cortos en lugar de UUID: menos texto y menos errores de la IA
    peticion-errores = VALUE #( FOR e IN errores INDEX INTO i
                                ( id         = i
                                  check      = e-check_title
                                  mensaje    = e-check_message
                                  nota       = e-nota_sap
                                  nota_texto = e-nota_texto ) ).

    "Llamada a la IA y lectura del JSON
    DATA respuesta TYPE ty_respuesta_errores.
    TRY.
        DATA(texto) = llm->completar(
                        instrucciones = instrucciones_errores( )
                        peticion      = /ui2/cl_json=>serialize( data        = peticion
                                                                 pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).

        /ui2/cl_json=>deserialize( EXPORTING json        = extraer_json( texto )
                                             pretty_name = /ui2/cl_json=>pretty_mode-low_case
                                   CHANGING  data        = respuesta ).
      CATCH cx_root.
        " IA no disponible o respuesta ilegible → todo por reglas; la carga no se para (D29)
        clasificaciones = por_reglas.
        RETURN.
    ENDTRY.

    "Validar cada propuesta; la que falte o no tenga sentido → la de las reglas
    LOOP AT errores INTO DATA(error).
      DATA(id) = sy-tabix.
      DATA(propuesta) = VALUE ty_respuesta_error( respuesta-errores[ id = id ] OPTIONAL ).

      IF propuesta-id = id
         AND categoria_valida( propuesta-categoria ) = abap_true
         AND propuesta-minutos_base BETWEEN 1 AND c_max_base
         AND propuesta-minutos_adicional BETWEEN 0 AND propuesta-minutos_base.
        APPEND VALUE #( catalogo_id       = error-catalogo_id
                        categoria         = to_upper( propuesta-categoria )
                        minutos_base      = propuesta-minutos_base
                        minutos_adicional = propuesta-minutos_adicional
                        solucion          = propuesta-solucion
                        origen            = 'I' ) TO clasificaciones.
      ELSE.
        APPEND VALUE #( por_reglas[ catalogo_id = error-catalogo_id ] OPTIONAL ) TO clasificaciones.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD zif_abg_atc_clasificador~clasificar_notas.
    IF notas IS INITIAL.
      RETURN.
    ENDIF.

    DATA(por_reglas) = respaldo->clasificar_notas( notas ).

    DATA peticion TYPE ty_peticion_notas.

    SELECT FROM zabg_atc_nota
      FIELDS nota_texto, minutos_extra
      WHERE validado = @abap_true
      ORDER BY minutos_extra DESCENDING
      INTO TABLE @DATA(validadas)
      UP TO @c_max_ejemplos ROWS.

    peticion-ejemplos = VALUE #( FOR v IN validadas
                                 ( titulo = v-nota_texto minutos_decision = v-minutos_extra ) ).

    peticion-notas = VALUE #( FOR n IN notas INDEX INTO i
                              ( id       = i
                                nota     = n-nota_sap
                                titulo   = n-nota_texto
                                mensajes = n-mensajes ) ).

    DATA respuesta TYPE ty_respuesta_notas.
    TRY.
        DATA(texto) = llm->completar(
                        instrucciones = instrucciones_notas( )
                        peticion      = /ui2/cl_json=>serialize( data        = peticion
                                                                 pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).

        /ui2/cl_json=>deserialize( EXPORTING json        = extraer_json( texto )
                                             pretty_name = /ui2/cl_json=>pretty_mode-low_case
                                   CHANGING  data        = respuesta ).
      CATCH cx_root.
        clasificadas = por_reglas.
        RETURN.
    ENDTRY.

    LOOP AT notas INTO DATA(nota).
      DATA(id) = sy-tabix.
      DATA(propuesta) = VALUE ty_respuesta_nota( respuesta-notas[ id = id ] OPTIONAL ).

      IF propuesta-id = id AND propuesta-minutos_decision BETWEEN 0 AND c_max_decision.
        APPEND VALUE #( nota_sap      = nota-nota_sap
                        minutos_extra = propuesta-minutos_decision
                        solucion      = propuesta-solucion
                        origen        = 'I' ) TO clasificadas.
      ELSE.
        APPEND VALUE #( por_reglas[ nota_sap = nota-nota_sap ] OPTIONAL ) TO clasificadas.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD instrucciones_errores.
    DATA(lineas) = VALUE string_table(
      ( `Eres un experto en migraciones de SAP ECC a S/4HANA y en el ABAP Test Cockpit (ATC).` )
      ( `Recibes en JSON errores de la ATC ("errores") y, como referencia, errores ya validados por un experto ("ejemplos").` )
      ( `Para cada error estima el esfuerzo de un desarrollador ABAP con experiencia para revisarlo y corregirlo en UN objeto:` )
      ( `- categoria: ME (corrección mecánica), LC (longitud de campo), SI (simplificación S/4: objeto o funcionalidad cambiada),` )
      ( `  BD (acceso a base de datos / SQL), SX (sintaxis o código muerto), OT (otros).` )
      ( `- minutos_base: minutos la primera vez que aparece en un objeto (entender y corregir), entre 1 y 960.` )
      ( `- minutos_adicional: minutos de cada repetición en el mismo objeto, entre 0 y minutos_base.` )
      ( `- solucion: una frase en español con la corrección habitual.` )
      ( `Sé coherente con los ejemplos validados. No inventes errores ni cambies los id.` )
      ( `Responde SOLO con JSON, sin texto adicional, con este formato:` )
      ( `{"errores":[{"id":1,"categoria":"ME","minutos_base":15,"minutos_adicional":5,"solucion":"..."}]}` ) ).

    instrucciones = concat_lines_of( table = lineas sep = cl_abap_char_utilities=>newline ).
  ENDMETHOD.


  METHOD instrucciones_notas.
    DATA(lineas) = VALUE string_table(
      ( `Eres un experto en migraciones de SAP ECC a S/4HANA.` )
      ( `Recibes en JSON notas SAP de simplificación ("notas"), cada una con los mensajes de la ATC con los que aparece,` )
      ( `y como referencia notas ya validadas por un experto ("ejemplos").` )
      ( `Decide si cada nota obliga a una DECISIÓN FUNCIONAL con negocio (funcionalidad sin equivalente, pendiente de roadmap,` )
      ( `cambio de proceso) o si es informativa (basta con la corrección técnica):` )
      ( `- minutos_decision: minutos de análisis y reuniones para tomar esa decisión UNA vez por proyecto; 0 si es informativa. Máximo 2400.` )
      ( `- solucion: una frase en español con la decisión o acción recomendada.` )
      ( `No inventes notas ni cambies los id.` )
      ( `Responde SOLO con JSON, sin texto adicional, con este formato:` )
      ( `{"notas":[{"id":1,"minutos_decision":960,"solucion":"..."}]}` ) ).

    instrucciones = concat_lines_of( table = lineas sep = cl_abap_char_utilities=>newline ).
  ENDMETHOD.


  METHOD extraer_json.
    " Los modelos a veces añaden texto o ```json alrededor: nos quedamos del primer { al último }
    DATA(inicio) = find( val = texto sub = `{` ).
    DATA(fin)    = find( val = texto sub = `}` occ = -1 ).

    IF inicio < 0 OR fin < inicio.
      RAISE EXCEPTION NEW zcx_abg_atc_error( mensaje = `La IA no ha devuelto JSON` ).
    ENDIF.

    json = substring( val = texto off = inicio len = fin - inicio + 1 ).
  ENDMETHOD.


  METHOD categoria_valida.
    DATA(codigo) = to_upper( condense( categoria ) ).
    valida = xsdbool( codigo = `ME` OR codigo = `LC` OR codigo = `SI`
                   OR codigo = `BD` OR codigo = `SX` OR codigo = `OT` ).
  ENDMETHOD.

ENDCLASS.
