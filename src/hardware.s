; Registros de la placa y constantes de Ráfaga.
.ifndef HARDWARE_S
HARDWARE_S = 1

VID_ADDR_LO = $D800
VID_ADDR_HI = $D801
VID_DATA    = $D802
VID_STATUS  = $D803
VID_SX_LO   = $D804
VID_SX_HI   = $D805
VID_SY_LO   = $D806
VID_SY_HI   = $D807
VID_LINE0   = $D809
VID_LINE1   = $D80E
VID_PAL_PTR = $D813
VID_PAL_LO  = $D814
VID_PAL_HI  = $D815
VID_SETUP   = $D816
VID_SETUP_ST = $D817
VID_FONT    = $D818
LS_CTRL     = $D819
LS_LINE     = $D81A
LS_LO       = $D81B
LS_HI       = $D81C
OAM_COMMIT  = $D81D
IRQ_CTRL    = $D81E
SYSFLAGS    = $C004           ; bit 0: 0 = al reiniciar, el monitor ejecuta BOOT.INI
IRQ_LINE    = $D81F
IRQ_STAT    = $D820
VID_FADE    = $D825
LS_COUNT    = $D828
VID_STEP    = $D82E
VID_INC     = $D82F
OAM_SHADOW  = $D900
IRQ_VEC     = $077E

ST_READY    = $10
AREA_MAP    = $00
AREA_ATTR   = $40
AREA_BG0    = $80           ; patrones de fondo, banco 0, plano 0 (+$20 plano 1)
AREA_BG1    = $90           ; banco 1
AREA_OAM    = $C0
AREA_SPR    = $C8           ; patrones de sprite, plano 0 (+$20 plano 1)

JOY_PORT    = $C000
JOY_CFG     = $C002
BOTONES     = $C005
MU_A        = $C050
MU_B        = $C052
MU_P        = $C054
SID         = $D400

J_LEFT  = $01
J_RIGHT = $02
J_UP    = $04
J_DOWN  = $08
J_FIRE  = $10
J_PAUSE = $20               ; pulsador B de la placa
J_FIRE2 = $80               ; botón 2 del joystick (bit 2 de $C000)

NSPR    = 48
SPR_OFF = 248
FLIP_X  = $40
FLIP_Y  = $80
SCALE2X = $10
SPR_BEHIND = $20
SPR_X8  = $04

.endif
.ifndef HARDWARE_PAL
HARDWARE_PAL = 1
; FLAGS de sprite para cada paleta: (p & 3) | ((p & 4) << 1)
SP_PAL0 = $00
SP_PAL1 = $01
SP_PAL2 = $02
SP_PAL3 = $03
SP_PAL4 = $08
SP_PAL5 = $09
SP_PAL6 = $0A
SP_PAL7 = $0B
.endif
PLAYER_Y = 196
; Efectos de sonido
FX_DISPARO = 0
FX_BOOM    = 1
FX_MUERTE  = 2
FX_EDISP   = 3
FX_PICADA  = 4
FX_GOLPE   = 5
FX_COMIENZO = 6
FX_BONUS   = 7
FX_MENU    = 8
FX_ENTRA   = 9
SONG_TITULO = 0
SONG_ETAPA  = 1
SONG_LIMPIA = 2
SONG_FIN    = 3
FX_RAYO    = 10
FX_CAPTURA = 11
FX_KICK    = 12
FX_SNARE   = 13
FX_HAT     = 14
FX_THUMP   = 15
FX_THUMPG  = 16
FX_CLIC    = 17
FX_CUERPO  = 18
SONG_JUEGO  = 4
UART_DATA = $C020
UART_STAT = $C021           ; bit 1 = dato recibido
