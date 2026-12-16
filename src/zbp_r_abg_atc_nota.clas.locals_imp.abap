CLASS lhc_Nota DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Nota RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Nota RESULT result.

    METHODS marcarManual FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Nota~marcarManual.

    METHODS validarMinutos FOR VALIDATE ON SAVE
      IMPORTING keys FOR Nota~validarMinutos.

    METHODS validar FOR MODIFY
      IMPORTING keys FOR ACTION Nota~validar RESULT result.
ENDCLASS.

CLASS lhc_Nota IMPLEMENTATION.

  METHOD get_global_authorizations.
    result = VALUE #( %update         = if_abap_behv=>auth-allowed
                      %action-validar = if_abap_behv=>auth-allowed ).
  ENDMETHOD.

  METHOD get_instance_features.
    " Botón Validar: desactivado si la nota ya está validada
    READ ENTITIES OF zr_abg_atc_nota IN LOCAL MODE
      ENTITY Nota
        FIELDS ( Validado )
        WITH CORRESPONDING #( keys )
      RESULT DATA(notas)
      FAILED failed.

    result = VALUE #( FOR nota IN notas
                      ( %tky            = nota-%tky
                        %action-validar = COND #( WHEN nota-Validado = abap_true
                                                  THEN if_abap_behv=>fc-o-disabled
                                                  ELSE if_abap_behv=>fc-o-enabled ) ) ).
  ENDMETHOD.

  METHOD marcarManual.
    " Una persona ha cambiado los minutos de decisión o la solución → manual y validada
    MODIFY ENTITIES OF zr_abg_atc_nota IN LOCAL MODE
      ENTITY Nota
        UPDATE FIELDS ( Origen Validado )
        WITH VALUE #( FOR key IN keys
                      ( %tky     = key-%tky
                        Origen   = 'M'
                        Validado = abap_true ) ).
  ENDMETHOD.

  METHOD validarMinutos.
    READ ENTITIES OF zr_abg_atc_nota IN LOCAL MODE
      ENTITY Nota
        FIELDS ( MinutosExtra )
        WITH CORRESPONDING #( keys )
      RESULT DATA(notas).

    LOOP AT notas INTO DATA(nota).
      APPEND VALUE #( %tky        = nota-%tky
                      %state_area = 'VALIDAR_MINUTOS' ) TO reported-nota.

      IF nota-MinutosExtra < 0.
        APPEND VALUE #( %tky = nota-%tky ) TO failed-nota.
        APPEND VALUE #( %tky                  = nota-%tky
                        %state_area           = 'VALIDAR_MINUTOS'
                        %msg                  = new_message_with_text(
                                                  severity = if_abap_behv_message=>severity-error
                                                  text     = 'Los minutos de decisión no pueden ser negativos (0 = nota informativa)' )
                        %element-MinutosExtra = if_abap_behv=>mk-on ) TO reported-nota.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validar.
    " Aceptar los minutos propuestos (reglas o IA) sin cambiarlos
    MODIFY ENTITIES OF zr_abg_atc_nota IN LOCAL MODE
      ENTITY Nota
        UPDATE FIELDS ( Validado )
        WITH VALUE #( FOR key IN keys
                      ( %tky     = key-%tky
                        Validado = abap_true ) ).

    READ ENTITIES OF zr_abg_atc_nota IN LOCAL MODE
      ENTITY Nota
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(notas).

    result = VALUE #( FOR nota IN notas
                      ( %tky   = nota-%tky
                        %param = nota ) ).
  ENDMETHOD.

ENDCLASS.
