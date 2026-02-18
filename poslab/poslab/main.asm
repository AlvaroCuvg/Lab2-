.include "M328PDEF.inc"

.cseg
.org 0x0000
RJMP RESET

;========================================
; TABLA 7 SEGMENTOS (ANODO COMUN)
; bits PD6..PD0 = a b c d e f g
; 0 = enciende, 1 = apaga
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
; DISPLAY -> PORTD salida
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
; CONTADOR BINARIO -> PB0..PB3 salida
;----------------------------------------
    LDI R16, 0b00001111
    OUT DDRB, R16

;----------------------------------------
; BOTONES EN A0 (PC0) Y A1 (PC1) con pull-up
; LED EXTRA EN A3 (PC3)
;----------------------------------------
    ; PC0 y PC1 entradas, PC3 salida
    IN   R16, DDRC
    ANDI R16, 0b11110100       ; PC0=0, PC1=0 entradas; PC3 queda libre
    ORI  R16, 0b00001000       ; PC3 salida
    OUT  DDRC, R16

    ; pull-up en PC0 y PC1
    IN   R16, PORTC
    ORI  R16, 0b00000011
    OUT  PORTC, R16

    ; LED en PC3 apagado al inicio
    CBI  PORTC, 3

;----------------------------------------
; TIMER0: modo normal + prescaler 1024
;----------------------------------------
    LDI R16, 0x00
    OUT TCCR0A, R16
    LDI R16, (1<<CS02) | (1<<CS00)
    OUT TCCR0B, R16
    SBI TIFR0, TOV0            ; limpiar flag por si acaso

;----------------------------------------
; VARIABLES
;----------------------------------------
    CLR R21    ; contador de botones (0..15)
    CLR R22    ; contador de segundos (0..15)
    CLR R23    ; contador de 100ms (0..9)

    RCALL MOSTRARNUM
    RCALL SHOW_BIN

;========================================
MAIN:
;========================================
    ; 1) Revisar botones (cada vuelta)
    RCALL READ_BUTTONS

    ; 2) Esperar 100ms (Timer0 sigue siendo base)
    RCALL WAIT_100MS

    ; 3) Cada 100ms: sumar tick
    INC  R23
    CPI  R23, 10
    BRLO MAIN                  ; si aún no es 1 segundo, regresar

    ; 4) Pasó 1 segundo
    CLR  R23

    INC  R22
    ANDI R22, 0x0F             ; 0..15
    RCALL SHOW_BIN             ; mostrar segundos en PB0..PB3

    ; 5) Comparar segundos (R22) vs botones (R21)
    CP   R22, R21
    BRNE MAIN

    ; Si son iguales:
    CLR  R22
    RCALL SHOW_BIN

    ; Toggle LED en PC3 (A3)
	IN   R16, PORTC
	LDI  R17, (1<<3) ; SE USA PARA QUE ESE BIT ESTE EN 1 "COMO MASCARA DE COMPARACION"
	EOR  R16, R17 ; FUNCIONA COMO UN EXOR SI LOS BITS SON DIFERENTES DA 1, entonces cuando uno sea 0 y el otro 1 R16 Se va a enceder
	OUT  PORTC, R16

    RJMP MAIN

;========================================
; SUBRUTINA: leer botones y actualizar R21
; PC0 = subir, PC1 = bajar (activo en 0)
;========================================
READ_BUTTONS:
    IN   R16, PINC

    ; ---- SUBIR (PC0) ----
    SBRC R16, 0
    RJMP CHECK_DOWN

    RCALL antirrebote
WAIT_UP:
    IN   R16, PINC
    SBRS R16, 0
    RJMP WAIT_UP

    INC  R21
    ANDI R21, 0x0F
    RCALL MOSTRARNUM
    RET

CHECK_DOWN:
    ; ---- BAJAR (PC1) ----
    IN   R16, PINC
    SBRC R16, 1
    RET

    RCALL antirrebote
WAIT_DOWN:
    IN   R16, PINC
    SBRS R16, 1
    RJMP WAIT_DOWN

    DEC  R21
    ANDI R21, 0x0F
    RCALL MOSTRARNUM
    RET

;========================================
; SUBRUTINA: mostrar R21 en 7 segmentos
;========================================
MOSTRARNUM:
    LDI ZH, HIGH(table7seg<<1)
    LDI ZL, LOW(table7seg<<1)

    ADD ZL, R21
    CLR R18
    ADC ZH, R18

    LPM R17, Z
    OUT PORTD, R17
    RET

;========================================
; SUBRUTINA: mostrar R22 (segundos) en PB0..PB3
;========================================
SHOW_BIN:
    IN   R16, PORTB
    ANDI R16, 0b11110000
    OR   R16, R22
    OUT  PORTB, R16
    RET

;========================================
; SUBRUTINA: esperar ~100ms con Timer0
; (6 overflows ~ 98ms a 16MHz, prescaler 1024)
;========================================
WAIT_100MS:
    LDI R20, 6

OVF_LOOP:
POLL_TOV0:
    IN   R16, TIFR0
    SBRS R16, TOV0
    RJMP POLL_TOV0

    SBI  TIFR0, TOV0
    DEC  R20
    BRNE OVF_LOOP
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
