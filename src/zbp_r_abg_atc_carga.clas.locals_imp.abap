CLASS lhc_Carga DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Carga RESULT result.

    METHODS setEstadoInicial FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Carga~setEstadoInicial.

    METHODS validarArchivo FOR VALIDATE ON SAVE
      IMPORTING keys FOR Carga~validarArchivo.
ENDCLASS.

CLASS lhc_Carga IMPLEMENTATION.

  METHOD get_global_authorizations.
    result = VALUE #( %create = if_abap_behv=>auth-allowed
                      %update = if_abap_behv=>auth-allowed
                      %delete = if_abap_behv=>auth-allowed ).
  ENDMETHOD.

  METHOD setEstadoInicial.
    READ ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
      ENTITY Carga
        FIELDS ( Estado )
        WITH CORRESPONDING #( keys )
      RESULT DATA(cargas).

    DELETE cargas WHERE Estado IS NOT INITIAL.
    CHECK cargas IS NOT INITIAL.

    MODIFY ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
      ENTITY Carga
        UPDATE FIELDS ( Estado )
        WITH VALUE #( FOR carga IN cargas
                      ( %tky   = carga-%tky
                        Estado = 'N' ) ).
  ENDMETHOD.

  METHOD validarArchivo.
    READ ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
      ENTITY Carga
        FIELDS ( ArchivoNombre )
        WITH CORRESPONDING #( keys )
      RESULT DATA(cargas).

    LOOP AT cargas INTO DATA(carga).
      " Limpia mensajes anteriores de esta validación
      APPEND VALUE #( %tky        = carga-%tky
                      %state_area = 'VALIDAR_ARCHIVO' ) TO reported-carga.

      IF carga-ArchivoNombre IS INITIAL.
        APPEND VALUE #( %tky = carga-%tky ) TO failed-carga.
        APPEND VALUE #( %tky             = carga-%tky
                        %state_area      = 'VALIDAR_ARCHIVO'
                        %msg             = new_message_with_text(
                                             severity = if_abap_behv_message=>severity-error
                                             text     = 'Sube el archivo de la ATC (CSV o XLSX)' )
                        %element-Archivo = if_abap_behv=>mk-on ) TO reported-carga.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
