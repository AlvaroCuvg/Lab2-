.include "M328PDEF.inc"

.cseg
.org 0x0000
RJMP RESET

;========================================
; TABLA 7 SEGMENTOS (ANODO COMUN)
; bits PD6..PD0 = a b c d e f g
;========================================
table7seg:
.DB 0x81, 0xCF, 0x92, 0x86, 0xCC, 0xA4, 0xA0, 0x8F, 0x80, 0x84, 0x88, 0xE0, 0xB1, 0xC2, 0xB0, 0xB8
;      0     1     2     3     4     5     6     7     8     9     A     b     C     d     E     F

;========================================
RESET:
;========================================

    ; Stack
    LDI R16, LOW(RAMEND)
    OUT SPL, R16
    LDI R16, HIGH(RAMEND)
    OUT SPH, R16

;----------------------------------------
; DISPLAY ? PORTD salida
;----------------------------------------
    LDI R16, 0xFF
    OUT DDRD, R16

    ; apagar todo (anodo comun)
    LDI R16, 0xFF
    OUT PORTD, R16

    ; deshabilitar UART para usar PD0/PD1
    LDI R16, 0x00
    STS UCSR0B, R16

;----------------------------------------
; BOTONES EN A0 (PC0) Y A1 (PC1)
;----------------------------------------

    ; entradas
    IN   R16, DDRC
    ANDI R16, 0b11111100
    OUT  DDRC, R16

    ; pull-up
    IN   R16, PORTC
    ORI  R16, 0b00000011
    OUT  PORTC, R16

;----------------------------------------
; VARIABLES
;----------------------------------------
    CLR R21        ; índice del número (0..7)

    RCALL MOSTRARNUM

;========================================
MAIN:
;========================================

;----------- BOTON SUBIR (A0) -----------
    IN   R16, PINC
    SBRC R16, 0
    RJMP CHECK_DOWN

    RCALL antirrebote

WAIT_UP:
    IN   R16, PINC
    SBRS R16, 0
    RJMP WAIT_UP

    INC R21
	ANDI R21, 0X0F

    CPI R21, 0X10
    BRLO SHOW_UP
    CLR R21

SHOW_UP:
    RCALL MOSTRARNUM
    RJMP MAIN

;----------- BOTON BAJAR (A1) -----------
CHECK_DOWN:
    IN   R16, PINC
    SBRC R16, 1 ; SI SE CUMPLE SALTA 1 LINEA A LA SIGUIENTE, SI NO SE CUMPLE SIGA A LA SIGUIENTE LINEA, SALTA SI EL BI ES 0 (1 ES PARA DECIR QUE BIR DEL ELEMENTO)
    RJMP MAIN

    RCALL antirrebote

WAIT_DOWN:
    IN   R16, PINC
    SBRS R16, 1 ;  SI SE CUMPLE SALTA 1 LINEA A LA SIGUIENTE, SI NO SE CUMPLE SIGA A LA SIGUIENTE LINEA, SALTA SI EL BI ES 1 (1 ES PARA DECIR QUE BIT DEL ELEMENTO)
    RJMP WAIT_DOWN

    TST R21  ; Revisa si R21 es 0
    BRNE DEC_
    LDI R21, 0X0F
    RJMP SHOW_DOWN

DEC_:
    DEC R21
	ANDI R21, 0x0F

SHOW_DOWN:
    RCALL MOSTRARNUM
    RJMP MAIN

;========================================
; MOSTRAR DIGITO
;========================================
MOSTRARNUM:

    LDI ZH, HIGH(table7seg<<1)
    LDI ZL, LOW(table7seg<<1)

    ADD ZL, R21
    CLR R18
    ADC ZH, R18

    LPM R17, Z  ; Lee (Load Program Memory) el byte de la tabla y lo guarda en R17.
    OUT PORTD, R17

    RET

;========================================
; ANTIREBOTE
;========================================
antirrebote:
    LDI R18, 60
D1: LDI R19, 255
D2: DEC R19
    BRNE D2
    DEC R18
    BRNE D1
    RET
