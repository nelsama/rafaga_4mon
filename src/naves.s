; Las naves enemigas, a demanda. El dibujo de las 8 (RAFAGA.NAV) vive en la PSRAM:
; en vuelo, cada una de las 6 naves tiene 8 patrones propios (las dos poses del
; aleteo) por duplicado, y sólo se copia cuando cambia de orientación o de nave
; (se escribe la copia que no se ve y se cambia); en formación, cada fila tiene 4
; patrones de fondo que se reescriben al aletear.
.include "hardware.s"
.include "gfx.inc"
.export nv_ini, nv_flush, nv_pat, nv_form, nv_color
.import gfx_nav, sq_ds

PS_PTR  = $C063             ; puntero del puerto de la PSRAM (22 bits)
PS_DATA = $C066             ; dato en el puntero, y puntero + 1
PS_ALTO = $10               ; nave n en $100000 + n*$400; colores en $102000

S_HUECO = 32                ; 6 huecos x 2 copias x 8 patrones: 32-127
NHUECO  = 6

.zeropage
nv_m:   .res 1              ; trozo de 64 bytes dentro de la nave
nv_d:   .res 1              ; nave (0-7)
nv_t:   .res 1
.bss
nv_key: .res NHUECO         ; lo que tiene cada hueco: nave*5 + orientación ($FF = nada)
nv_buf: .res NHUECO         ; copia visible: 0 u 8
.code

; ¿Hay PSRAM y está el archivo? C = 1 si no.
.proc nv_ini
    jsr nv_flush
    lda #0
    ldx #NHUECO-1
@b: sta nv_buf,x
    dex
    bpl @b
    jsr prueba_ptr
    lda #$A5
    sta PS_DATA
    lda #$3C
    sta PS_DATA
    jsr prueba_ptr
    lda PS_DATA
    cmp #$A5
    bne @mal
    lda PS_DATA
    cmp #$3C
    bne @mal
    jmp gfx_nav
@mal:
    sec
    rts
.endproc

.proc prueba_ptr
    lda #0
    sta PS_PTR
    sta PS_PTR+1
    lda #PS_ALTO
    sta PS_PTR+2
    rts
.endproc

; Cambiaron las naves: lo copiado ya no vale.
.proc nv_flush
    lda #$FF
    ldx #NHUECO-1
@l: sta nv_key,x
    dex
    bpl @l
    rts
.endproc

; X = nave en vuelo (0-5), A = qué nave, Y = orientación. Devuelve en A el primer
; patrón del aleteo 0 (el 1 está 4 más allá).
.proc nv_pat
    sta nv_d
    sty nv_m
    asl
    asl
    clc
    adc nv_d
    adc nv_m
    cmp nv_key,x
    beq @base
    sta nv_key,x
    lda nv_buf,x
    eor #8
    sta nv_buf,x
    jsr base                ; A = patrón
    pha
    asl
    asl
    asl
    sta VID_ADDR_LO
    pla
    lsr
    lsr
    lsr
    lsr
    lsr
    ora #AREA_SPR
    sta VID_ADDR_HI
    jsr copia               ; aleteo 0
    lda nv_m
    clc
    adc #5
    sta nv_m
    jsr copia               ; aleteo 1: el vídeo sigue donde quedó
@base:
    jmp base
.endproc

.proc base
    txa
    asl
    asl
    asl
    asl
    clc
    adc nv_buf,x
    adc #S_HUECO
    rts
.endproc

; A = cuadro (0-1): las cinco filas de la formación, patrones de fondo 0-19.
.proc nv_form
    clc
    adc #10                 ; la formación va tras los 640 bytes de vuelo
    sta nv_m
    lda #0
    sta VID_ADDR_LO
    lda #AREA_BG0
    sta VID_ADDR_HI
    ldx #0
@f: lda sq_ds,x
    sta nv_d
    jsr copia
    inx
    cpx #5
    bne @f
    rts
.endproc

; Copia 64 bytes (trozo nv_m de la nave nv_d) al vídeo. Conserva X.
.proc copia
    lda nv_m
    and #3
    lsr
    ror
    ror                     ; (m & 3) * 64
    sta PS_PTR
    lda nv_d
    asl
    asl
    sta nv_t
    lda nv_m
    lsr
    lsr
    ora nv_t
    sta PS_PTR+1
    lda #PS_ALTO
    sta PS_PTR+2
    ldy #8
@l: .repeat 8
    lda PS_DATA
    sta VID_INC
    .endrepeat
    dey
    bne @l
    rts
.endproc

; A = color de la lista (0-9), X = entrada de paleta de fondo, Y = de sprite: pone
; sus tres colores en las dos.
.proc nv_color
    stx nv_d
    sty nv_m
    asl
    sta nv_t
    asl
    clc
    adc nv_t                ; A*6
    sta PS_PTR
    lda #$20
    sta PS_PTR+1
    lda #PS_ALTO
    sta PS_PTR+2
    ldx #0
@c: lda PS_DATA
    sta nv_t
    ldy PS_DATA
    txa
    clc
    adc nv_d
    sta VID_PAL_PTR
    lda nv_t
    sta VID_PAL_LO
    sty VID_PAL_HI
    txa
    clc
    adc nv_m
    sta VID_PAL_PTR
    lda nv_t
    sta VID_PAL_LO
    sty VID_PAL_HI
    inx
    cpx #3
    bne @c
    rts
.endproc
