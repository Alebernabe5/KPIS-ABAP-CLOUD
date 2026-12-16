CLASS zcl_abg_atc_datos_ini DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS cargar_mapeo
      IMPORTING out TYPE REF TO if_oo_adt_classrun_out.
ENDCLASS.


CLASS zcl_abg_atc_datos_ini IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    cargar_mapeo( out ).
  ENDMETHOD.

  METHOD cargar_mapeo.
    DATA mapeo TYPE STANDARD TABLE OF zabg_atc_mapeo WITH EMPTY KEY.
    DATA ahora TYPE timestampl.

    GET TIME STAMP FIELD ahora.
    DATA(usuario) = cl_abap_context_info=>get_user_technical_name( ).

    mapeo = VALUE #(
      " Cabeceras tal como vienen en la exportación de ejemplo
      ( cabecera = 'PRIORITY'        campo = 'PRIORIDAD' )
      ( cabecera = 'CHECK TITLE'     campo = 'CHECK_TITLE' )
      ( cabecera = 'CHECK MESSAGE'   campo = 'CHECK_MESSAGE' )
      ( cabecera = 'OBJECT NAME'     campo = 'OBJECT_NAME' )
      ( cabecera = 'TIPO OBJETO'     campo = 'OBJECT_TYPE' )
      ( cabecera = 'PACKAGE'         campo = 'PAQUETE' )
      ( cabecera = 'SAP NOTE NUMBER' campo = 'NOTA_SAP' )
      ( cabecera = 'TEXTO BREVE'     campo = 'NOTA_TEXTO' )
      " Variantes que pueden traer otras exportaciones
      ( cabecera = 'PRIORIDAD'       campo = 'PRIORIDAD' )
      ( cabecera = 'OBJECT TYPE'     campo = 'OBJECT_TYPE' )
      ( cabecera = 'PAQUETE'         campo = 'PAQUETE' ) ).

    LOOP AT mapeo ASSIGNING FIELD-SYMBOL(<linea>).
      <linea>-created_by            = usuario.
      <linea>-created_at            = ahora.
      <linea>-local_last_changed_by = usuario.
      <linea>-local_last_changed_at = ahora.
      <linea>-last_changed_at       = ahora.
    ENDLOOP.

    MODIFY zabg_atc_mapeo FROM TABLE @mapeo.

    out->write( |Mapeo: { lines( mapeo ) } cabeceras grabadas| ).
  ENDMETHOD.

ENDCLASS.
