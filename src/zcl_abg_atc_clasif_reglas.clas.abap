CLASS zcl_abg_atc_clasif_reglas DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_abg_atc_clasificador.

  PRIVATE SECTION.
    METHODS regla
      IMPORTING titulo           TYPE csequence
                mensaje          TYPE csequence
      RETURNING VALUE(resultado) TYPE zif_abg_atc_clasificador=>ty_clasificacion.

    METHODS valor
      IMPORTING categoria        TYPE zde_abg_atc_categ
                base             TYPE i
                adicional        TYPE i
                solucion         TYPE string
      RETURNING VALUE(resultado) TYPE zif_abg_atc_clasificador=>ty_clasificacion.
ENDCLASS.


CLASS zcl_abg_atc_clasif_reglas IMPLEMENTATION.

  METHOD zif_abg_atc_clasificador~clasificar.
    " Clasificador PROVISIONAL por reglas (palabras clave del título y del mensaje).
    " Cuando haya acceso a la IA, otra clase implementará esta misma interfaz.
    LOOP AT errores INTO DATA(error).
      DATA(clasificacion) = regla( titulo  = error-check_title
                                   mensaje = error-check_message ).
      clasificacion-catalogo_id = error-catalogo_id.
      clasificacion-origen      = 'R'.
      APPEND clasificacion TO clasificaciones.
    ENDLOOP.
  ENDMETHOD.

  METHOD zif_abg_atc_clasificador~clasificar_notas.
    " Una nota necesita DECISIÓN funcional si aparece con funcionalidad sin equivalente
    " o pendiente de roadmap. La decisión se toma una vez por proyecto, no por objeto.
    LOOP AT notas INTO DATA(nota).
      DATA(decision) = abap_false.
      LOOP AT nota-mensajes INTO DATA(mensaje).
        IF mensaje CS 'no functional equivalent' OR mensaje CS 'roadmap'.
          decision = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.

      IF decision = abap_true.
        APPEND VALUE #( nota_sap      = nota-nota_sap
                        minutos_extra = 960
                        solucion      = `Decisión funcional con negocio (una vez por proyecto): rediseñar, esperar al roadmap, buscar alternativa o retirar`
                        origen        = 'R' ) TO clasificadas.
      ELSE.
        APPEND VALUE #( nota_sap      = nota-nota_sap
                        minutos_extra = 0
                        origen        = 'R' ) TO clasificadas.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD valor.
    resultado = VALUE #( categoria         = categoria
                         minutos_base      = base
                         minutos_adicional = adicional
                         solucion          = solucion ).
  ENDMETHOD.


  METHOD regla.
    " CS = contiene (sin distinguir mayúsculas) · CP = patrón con * como comodín

    " ── 1. Resultados sin ORDER BY: corrección mecánica ──
    IF titulo CS 'Search problematic statements'.
      IF mensaje CP 'SELECT SINGLE*'.
        resultado = valor( categoria = 'ME' base = 5 adicional = 2
          solucion = `Completar el WHERE con la clave completa o usar SELECT ... UP TO 1 ROWS con ORDER BY` ).
      ELSEIF mensaje CS 'WRITE in' OR mensaje CP 'ALV Call*'.
        resultado = valor( categoria = 'ME' base = 5 adicional = 2
          solucion = `Ordenar el resultado (ORDER BY en el SELECT o SORT de la tabla) antes de mostrarlo` ).
      ELSEIF mensaje CP 'Empty SELECT*'.
        resultado = valor( categoria = 'ME' base = 10 adicional = 3
          solucion = `Sustituir el SELECT/ENDSELECT vacío por SELECT SINGLE o una comprobación de existencia` ).
      ELSEIF mensaje CS 'EXIT/RETURN/LEAVE'.
        resultado = valor( categoria = 'ME' base = 10 adicional = 3
          solucion = `Añadir ORDER BY (o SORT) para que el primer registro sea siempre el mismo` ).
      ELSEIF mensaje CS 'cluster table' OR mensaje CS 'pool table'.
        resultado = valor( categoria = 'ME' base = 10 adicional = 3
          solucion = `Añadir ORDER BY PRIMARY KEY: en HANA las antiguas tablas pool/cluster no devuelven orden` ).
      ELSEIF mensaje CS 'UP TO'.
        resultado = valor( categoria = 'ME' base = 5 adicional = 2
          solucion = `Añadir ORDER BY al SELECT ... UP TO n ROWS` ).
      ELSEIF mensaje CS 'AT ... ENDAT' OR mensaje CS 'AT FIRST' OR mensaje CS 'ON CHANGE OF'
          OR mensaje CS 'DELETE ADJACENT' OR mensaje CS 'BINARY SEARCH'
          OR mensaje CS 'PROVIDE' OR mensaje CS 'Equality test'.
        resultado = valor( categoria = 'ME' base = 15 adicional = 5
          solucion = `La lógica depende del orden: añadir SORT por los campos adecuados antes de procesar` ).
      ELSE.
        resultado = valor( categoria = 'ME' base = 10 adicional = 3
          solucion = `Garantizar el orden (ORDER BY en el SELECT o SORT) antes de acceder por índice o rango` ).
      ENDIF.

      " ── 2. Ampliación de longitud de campos (MATNR 40, importes) ──
    ELSEIF titulo CS 'Field Length'.
      IF mensaje CS 'RFC'.
        resultado = valor( categoria = 'LC' base = 45 adicional = 20
          solucion = `Tipo usado en interfaz RFC: adaptar y coordinar con los sistemas que llaman (amount/material ampliados)` ).
      ELSEIF mensaje CS 'EXPORT' OR mensaje CS 'IMPORT' OR mensaje CS 'DATASET' OR mensaje CS 'TRANSFER'.
        resultado = valor( categoria = 'LC' base = 30 adicional = 15
          solucion = `Datos persistidos (memoria, cluster o fichero) con longitud antigua: adaptar estructura y revisar datos existentes` ).
      ELSEIF mensaje CS 'Generic' OR mensaje CS 'ASSIGN COMPONENT' OR mensaje CS 'Dynamic'.
        resultado = valor( categoria = 'LC' base = 20 adicional = 10
          solucion = `Parámetro genérico o acceso dinámico: revisar los tipos reales en ejecución y adaptarlos a la nueva longitud` ).
      ELSE.
        resultado = valor( categoria = 'LC' base = 15 adicional = 5
          solucion = `Adaptar tipos y longitudes a los campos ampliados (MATNR 40, importes 23 posiciones) según la nota SAP` ).
      ENDIF.

      " ── 3. Operaciones de base de datos sobre tablas simplificadas ──
    ELSEIF titulo CS 'Database Operations'.
      IF mensaje CS 'JOIN'.
        resultado = valor( categoria = 'BD' base = 45 adicional = 15
          solucion = `Revisar el JOIN sobre tabla simplificada: usar la vista de compatibilidad o la nueva tabla y validar rendimiento` ).
      ELSEIF mensaje CS 'UPDATE' OR mensaje CS 'MODIFY' OR mensaje CS 'INSERT' OR mensaje CS 'DELETE'.
        resultado = valor( categoria = 'BD' base = 60 adicional = 30
          solucion = `Escritura en tabla simplificada: sustituir por la API/BAPI o la tabla nueva según la nota` ).
      ELSE.
        resultado = valor( categoria = 'BD' base = 30 adicional = 10
          solucion = `Lectura de tabla simplificada: comprobar la vista de compatibilidad o leer de la tabla nueva según la nota` ).
      ENDIF.

      " ── 4. Uso de objetos simplificados en S/4HANA ──
    ELSEIF titulo CS 'Usages of Simplified'.
      IF mensaje CP 'Functionality*' AND mensaje CS 'equivalent available'.
        resultado = valor( categoria = 'SI' base = 120 adicional = 10
          solucion = `Sustituir por la funcionalidad equivalente de S/4HANA indicada en la nota` ).
      ELSEIF mensaje CS 'roadmap'.
        " La DECISIÓN (esperar, alternativa, rediseño) se estima aparte, una vez por nota
        resultado = valor( categoria = 'SI' base = 60 adicional = 10
          solucion = `Funcionalidad en roadmap: adaptar el objeto según la decisión tomada para la nota (decisión estimada aparte)` ).
      ELSEIF mensaje CS 'no functional equivalent'.
        " La DECISIÓN (rediseñar o retirar) se estima aparte, una vez por nota
        resultado = valor( categoria = 'SI' base = 60 adicional = 15
          solucion = `Sin equivalente en S/4HANA: adaptar o retirar el objeto según la decisión tomada para la nota (decisión estimada aparte)` ).
      ELSEIF mensaje CP 'Syntactically*'.
        resultado = valor( categoria = 'SI' base = 30 adicional = 10
          solucion = `Cambio sintáctico del objeto SAP (tipos, campos): adaptar el código según la nota` ).
      ELSEIF mensaje CP 'Semantically*'.
        resultado = valor( categoria = 'SI' base = 120 adicional = 20
          solucion = `Cambio de significado del objeto SAP: revisar la lógica de negocio y probar` ).
      ELSEIF mensaje CP 'Non-strategic*'.
        resultado = valor( categoria = 'SI' base = 60 adicional = 10
          solucion = `Función no estratégica: sigue funcionando; planificar el cambio al equivalente` ).
      ELSE.
        resultado = valor( categoria = 'SI' base = 120 adicional = 20
          solucion = `Objeto de desarrollo ya no disponible: sustituir por el objeto sucesor indicado en la nota` ).
      ENDIF.

      " ── 5. Transacciones simplificadas usadas en literales ──
    ELSEIF titulo CS 'Simplified Transactions'.
      IF mensaje CP 'Functionality*' AND mensaje CS 'equivalent available'.
        resultado = valor( categoria = 'SI' base = 15 adicional = 5
          solucion = `Sustituir el código de transacción del literal por el equivalente de S/4HANA` ).
      ELSEIF mensaje CP 'Non-strategic*' AND mensaje CS 'available'.
        resultado = valor( categoria = 'SI' base = 10 adicional = 5
          solucion = `Transacción no estratégica: cambiar el literal por el equivalente` ).
      ELSEIF mensaje CP 'Semantically*'.
        resultado = valor( categoria = 'SI' base = 30 adicional = 10
          solucion = `La transacción cambia de comportamiento: revisar el uso del literal` ).
      ELSE.
        resultado = valor( categoria = 'SI' base = 60 adicional = 15
          solucion = `Transacción sin equivalente o en roadmap: decidir alternativa con negocio` ).
      ENDIF.

      " ── 6. Diccionario: ampliaciones y vistas sobre objetos simplificados ──
    ELSEIF titulo CS 'Dictionary Enhancements'.
      resultado = valor( categoria = 'SI' base = 120 adicional = 30
        solucion = `Append/include de cliente sobre objeto simplificado: trasladar la ampliación al objeto nuevo` ).
    ELSEIF titulo CS 'Base Tables'.
      resultado = valor( categoria = 'SI' base = 60 adicional = 15
        solucion = `Vista sobre tabla simplificada: redefinirla sobre la tabla nueva o una vista CDS` ).

      " ── 7. InfoSets y consultas SAP (SQ01/SQ02) ──
    ELSEIF titulo CS 'consultas SAP' OR titulo CS 'SAP Queries'.
      IF mensaje CS 'Error interno' OR mensaje CS 'Internal error'.
        resultado = valor( categoria = 'OT' base = 30 adicional = 10
          solucion = `Revisar la consulta en SQ01/SQ02` ).
      ELSEIF mensaje CS 'inconsistente' OR mensaje CS 'inconsistent'.
        resultado = valor( categoria = 'SI' base = 60 adicional = 15
          solucion = `Regenerar y corregir el InfoSet en SQ02` ).
      ELSE.
        resultado = valor( categoria = 'SI' base = 90 adicional = 15
          solucion = `InfoSet/consulta sobre tabla simplificada: adaptarlo a la tabla nueva o sustituir por consulta CDS` ).
      ENDIF.

      " ── 8. El objeto no se pudo analizar: sintaxis u objetos inexistentes ──
    ELSEIF titulo CS 'Requisitos previos' OR titulo CS 'Prerequisite'.
      IF mensaje CS 'sintaxis' OR mensaje CS 'syntax'.
        resultado = valor( categoria = 'SX' base = 60 adicional = 15
          solucion = `Error de sintaxis: comprobar si el objeto se usa; si no, borrarlo, si sí, corregirlo` ).
      ELSE.
        resultado = valor( categoria = 'SX' base = 30 adicional = 10
          solucion = `Objeto referenciado inexistente: probable código muerto; confirmar uso y borrar o corregir` ).
      ENDIF.

      " ── 9. SQL nativo, hints y ADBC ──
    ELSEIF mensaje CS 'Native SQL' OR titulo CS 'ADBC'.
      resultado = valor( categoria = 'BD' base = 120 adicional = 30
        solucion = `SQL nativo (EXEC SQL / ADBC): reescribir en ABAP SQL o AMDP y probar en HANA` ).
    ELSEIF titulo CS 'Sentencias cr' OR titulo CS 'Critical Statements'.
      resultado = valor( categoria = 'BD' base = 30 adicional = 10
        solucion = `Revisar el hint de base de datos: suele sobrar en HANA` ).

      " ── 10. Cualquier otra cosa: tiempo por defecto, a revisar ──
    ELSE.
      resultado = valor( categoria = 'OT' base = 30 adicional = 10
        solucion = `Error no reconocido por las reglas: revisar manualmente y ajustar el tiempo` ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
