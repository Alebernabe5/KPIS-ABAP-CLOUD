CLASS lhc_Carga DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Carga RESULT result.

    METHODS setEstadoInicial FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Carga~setEstadoInicial.

    METHODS validarArchivo FOR VALIDATE ON SAVE
      IMPORTING keys FOR Carga~validarArchivo.

    METHODS procesar FOR MODIFY
      IMPORTING keys FOR ACTION Carga~procesar RESULT result.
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

  METHOD procesar.
    READ ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
      ENTITY Carga
        FIELDS ( Estado )
        WITH CORRESPONDING #( keys )
      RESULT DATA(cargas).

    LOOP AT cargas INTO DATA(carga).
      " Solo cargas guardadas: el proceso lee la tabla activa, no el borrador
      IF carga-%is_draft = if_abap_behv=>mk-on.
        APPEND VALUE #( %tky = carga-%tky ) TO failed-carga.
        APPEND VALUE #( %tky = carga-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Guarda la carga antes de procesarla' ) ) TO reported-carga.
        CONTINUE.
      ENDIF.

      " No lanzar dos veces el mismo proceso
      IF carga-Estado = 'P'.
        APPEND VALUE #( %tky = carga-%tky ) TO failed-carga.
        APPEND VALUE #( %tky = carga-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'La carga ya se está procesando' ) ) TO reported-carga.
        CONTINUE.
      ENDIF.

      MODIFY ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
        ENTITY Carga
          UPDATE FIELDS ( Estado Mensaje )
          WITH VALUE #( ( %tky    = carga-%tky
                          Estado  = 'P'
                          Mensaje = 'Procesando en segundo plano… refresca en unos segundos' ) ).

      APPEND VALUE #( %tky = carga-%tky
                      %msg = new_message_with_text(
                               severity = if_abap_behv_message=>severity-success
                               text     = 'Proceso lanzado en segundo plano' ) ) TO reported-carga.
    ENDLOOP.

    " Devolver la carga actualizada para que Fiori la repinte
    READ ENTITIES OF zr_abg_atc_carga IN LOCAL MODE
      ENTITY Carga
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(actualizadas).

    result = VALUE #( FOR actualizada IN actualizadas
                      ( %tky   = actualizada-%tky
                        %param = actualizada ) ).
  ENDMETHOD.

ENDCLASS.


CLASS lsc_zr_abg_atc_carga DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_zr_abg_atc_carga IMPLEMENTATION.

  METHOD save_modified.
    " Cargas que la acción ha puesto en 'P' → registrar el proceso en bgPF.
    " Se ejecutará en otra sesión justo después del COMMIT de RAP.
    LOOP AT update-carga INTO DATA(carga)
         WHERE %control-Estado = if_abap_behv=>mk-on
           AND Estado          = 'P'.
      TRY.
          cl_bgmc_process_factory=>get_default( )->create(
            )->set_name( 'Procesar ATC'
            )->set_operation( NEW zcl_abg_atc_proceso( carga-CargaId )
            )->save_for_execution( ).
        CATCH cx_bgmc INTO DATA(error).
          APPEND VALUE #( CargaId = carga-CargaId
                          %msg    = new_message_with_text(
                                      severity = if_abap_behv_message=>severity-error
                                      text     = |No se pudo lanzar el proceso: { error->get_text( ) }| ) )
            TO reported-carga.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
