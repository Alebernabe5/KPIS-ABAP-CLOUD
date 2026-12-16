CLASS lhc_Catalogo DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Catalogo RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Catalogo RESULT result.

    METHODS marcarManual FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Catalogo~marcarManual.

    METHODS validarMinutos FOR VALIDATE ON SAVE
      IMPORTING keys FOR Catalogo~validarMinutos.

    METHODS validar FOR MODIFY
      IMPORTING keys FOR ACTION Catalogo~validar RESULT result.
ENDCLASS.

CLASS lhc_Catalogo IMPLEMENTATION.

  METHOD get_global_authorizations.
    result = VALUE #( %update         = if_abap_behv=>auth-allowed
                      %action-validar = if_abap_behv=>auth-allowed ).
  ENDMETHOD.

  METHOD get_instance_features.
    " Botón Validar: desactivado si la entrada ya está validada
    READ ENTITIES OF zr_abg_atc_catal IN LOCAL MODE
      ENTITY Catalogo
        FIELDS ( Validado )
        WITH CORRESPONDING #( keys )
      RESULT DATA(entradas)
      FAILED failed.

    result = VALUE #( FOR entrada IN entradas
                      ( %tky            = entrada-%tky
                        %action-validar = COND #( WHEN entrada-Validado = abap_true
                                                  THEN if_abap_behv=>fc-o-disabled
                                                  ELSE if_abap_behv=>fc-o-enabled ) ) ).
  ENDMETHOD.

  METHOD marcarManual.
    " Una persona ha cambiado categoría, minutos o solución:
    " el tiempo pasa a ser manual y queda validado (D23)
    MODIFY ENTITIES OF zr_abg_atc_catal IN LOCAL MODE
      ENTITY Catalogo
        UPDATE FIELDS ( Origen Validado )
        WITH VALUE #( FOR key IN keys
                      ( %tky     = key-%tky
                        Origen   = 'M'
                        Validado = abap_true ) ).
  ENDMETHOD.

  METHOD validarMinutos.
    READ ENTITIES OF zr_abg_atc_catal IN LOCAL MODE
      ENTITY Catalogo
        FIELDS ( MinutosBase MinutosAdicional )
        WITH CORRESPONDING #( keys )
      RESULT DATA(entradas).

    LOOP AT entradas INTO DATA(entrada).
      " Limpiar los mensajes de una comprobación anterior
      APPEND VALUE #( %tky        = entrada-%tky
                      %state_area = 'VALIDAR_MINUTOS' ) TO reported-catalogo.

      IF entrada-MinutosBase <= 0.
        APPEND VALUE #( %tky = entrada-%tky ) TO failed-catalogo.
        APPEND VALUE #( %tky                 = entrada-%tky
                        %state_area          = 'VALIDAR_MINUTOS'
                        %msg                 = new_message_with_text(
                                                 severity = if_abap_behv_message=>severity-error
                                                 text     = 'Los minutos de la primera aparición deben ser mayores que 0' )
                        %element-MinutosBase = if_abap_behv=>mk-on ) TO reported-catalogo.
      ENDIF.

      IF entrada-MinutosAdicional < 0 OR entrada-MinutosAdicional > entrada-MinutosBase.
        APPEND VALUE #( %tky = entrada-%tky ) TO failed-catalogo.
        APPEND VALUE #( %tky                      = entrada-%tky
                        %state_area               = 'VALIDAR_MINUTOS'
                        %msg                      = new_message_with_text(
                                                      severity = if_abap_behv_message=>severity-error
                                                      text     = 'Los minutos por repetición deben estar entre 0 y los de la primera aparición' )
                        %element-MinutosAdicional = if_abap_behv=>mk-on ) TO reported-catalogo.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validar.
    " Aceptar el tiempo propuesto (reglas o IA) sin cambiarlo (D24)
    MODIFY ENTITIES OF zr_abg_atc_catal IN LOCAL MODE
      ENTITY Catalogo
        UPDATE FIELDS ( Validado )
        WITH VALUE #( FOR key IN keys
                      ( %tky     = key-%tky
                        Validado = abap_true ) ).

    " Devolver las entradas actualizadas para que Fiori las repinte
    READ ENTITIES OF zr_abg_atc_catal IN LOCAL MODE
      ENTITY Catalogo
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(entradas).

    result = VALUE #( FOR entrada IN entradas
                      ( %tky   = entrada-%tky
                        %param = entrada ) ).
  ENDMETHOD.

ENDCLASS.
