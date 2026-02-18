.include "M328PDEF.inc"

.cseg
.org 0x0000

BOOT:
    ; Inicializar Stack Pointer
    LDI R16, LOW(RAMEND)
    OUT SPL, R16
    LDI R16, HIGH(RAMEND)
    OUT SPH, R16

    ; Configurar PB0..PB3 como salidas (nibble bajo)
    LDI R16, 0b00001111
    OUT DDRB, R16

    ; Timer0 en modo normal (WGM02:0 = 0)
    LDI R16, 0x00
    OUT TCCR0A, R16

    ; Timer0 prescaler = 1024
    LDI R16, (1<<CS02) | (1<<CS00)
    OUT TCCR0B, R16

    CLR R21          ; valor de 4 bits a mostrar

RUN_FOREVER:
    RCALL DELAY_HALF_SEC

    INC  R21
    ANDI R21, 0x0F   ; limitar a 0..15

    ; Actualizar únicamente PB0..PB3 sin tocar PB4..PB7
    IN   R16, PORTB
    ANDI R16, 0b11110000
    OR   R16, R21
    OUT  PORTB, R16

    RJMP RUN_FOREVER

; Aproximación ~500 ms usando overflows del Timer0
DELAY_HALF_SEC:
    LDI R20, 10          ; número de overflows a esperar

OVF_LOOP:
POLL_TOV0:
    IN   R16, TIFR0
    SBRS R16, TOV0       ; ya ocurrió overflow?
    RJMP POLL_TOV0

    SBI  TIFR0, TOV0     ; limpiar bandera TOV0 escribiendo 1
    DEC  R20
    BRNE OVF_LOOP
    RET
