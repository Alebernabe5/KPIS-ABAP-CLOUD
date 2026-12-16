INTERFACE zif_abg_atc_clasificador
  PUBLIC.

  "! Un error del catálogo que necesita tiempo (nuevo o 'Sin clasificar')
  TYPES: BEGIN OF ty_error,
           catalogo_id   TYPE sysuuid_x16,
           check_title   TYPE zabg_atc_catal-check_title,
           check_message TYPE zabg_atc_catal-check_message,
           nota_sap      TYPE zabg_atc_nota-nota_sap,
           nota_texto    TYPE zabg_atc_nota-nota_texto,
         END OF ty_error,
         tt_errores TYPE STANDARD TABLE OF ty_error WITH EMPTY KEY.

  "! Lo que devuelve el clasificador para cada error
  TYPES: BEGIN OF ty_clasificacion,
           catalogo_id       TYPE sysuuid_x16,
           categoria         TYPE zde_abg_atc_categ,
           minutos_base      TYPE i,
           minutos_adicional TYPE i,
           solucion          TYPE string,
           origen            TYPE zde_abg_atc_origen,
         END OF ty_clasificacion,
         tt_clasificaciones TYPE STANDARD TABLE OF ty_clasificacion WITH EMPTY KEY.

  "! Una nota SAP sin clasificar, con los mensajes ATC con los que aparece
  TYPES: BEGIN OF ty_nota,
           nota_sap   TYPE zabg_atc_nota-nota_sap,
           nota_texto TYPE zabg_atc_nota-nota_texto,
           mensajes   TYPE string_table,
         END OF ty_nota,
         tt_notas TYPE STANDARD TABLE OF ty_nota WITH EMPTY KEY.

  "! Minutos de DECISIÓN funcional de la nota (0 si no hace falta decidir nada)
  TYPES: BEGIN OF ty_nota_clasificada,
           nota_sap      TYPE zabg_atc_nota-nota_sap,
           minutos_extra TYPE i,
           solucion      TYPE string,
           origen        TYPE zde_abg_atc_origen,
         END OF ty_nota_clasificada,
         tt_notas_clasificadas TYPE STANDARD TABLE OF ty_nota_clasificada WITH EMPTY KEY.

  "! Recibe todos los errores pendientes de una vez (una sola llamada a la IA)
  METHODS clasificar
    IMPORTING errores                TYPE tt_errores
    RETURNING VALUE(clasificaciones) TYPE tt_clasificaciones
    RAISING   zcx_abg_atc_error.

  "! Recibe todas las notas pendientes de una vez
  METHODS clasificar_notas
    IMPORTING notas               TYPE tt_notas
    RETURNING VALUE(clasificadas) TYPE tt_notas_clasificadas
    RAISING   zcx_abg_atc_error.

ENDINTERFACE.
