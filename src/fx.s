; Efectos visuales: título de letras grandes ondulantes con paleta animada,
; destello blanco, explosión gigante y esquirlas de la nave del jugador.
.include "hardware.s"
.include "gfx.inc"
.import sin_tab, rnd, pal_set, x5, snd_play
.export fx_titulo_ini, fx_titulo, fx_flash, fx_muerte, fx_frame, fx_draw, fx_activo, fx_titulo_off
.zeropage
ft:   .res 1                ; reloj del título
fr:   .res 1                ; reloj de la entrada de las letras (satura en 255)
fa:   .res 1
fb:   .res 1
fc:   .res 1
fd:   .res 1
fe:   .res 1
ff:   .res 1
.bss
flash:  .res 1              ; nivel de destello (0 = apagado)
fl_t:   .res 1
mu_t:   .res 1              ; reloj de la explosión (0 = inactiva)
mu_x:   .res 2
mu_y:   .res 1
dx_l:   .res 4
dx_h:   .res 4
dy_l:   .res 4
dy_h:   .res 4
dvx:    .res 4
dvy:    .res 4
.code

; ----------------------------------------------------------------- título
; Letras R A F A G A al doble de tamaño (24 sprites, 0-23) con onda vertical y
; un degradado de color que recorre la paleta 7 de sprites.
; Las letras caen desde arriba una tras otra (9 frames de diferencia), rebotan dos veces
; contra el "suelo" con un golpe grave y después flotan con la onda.
.proc fx_titulo_ini
    lda #0
    sta fr
    rts
.endproc

.proc fx_titulo
    inc ft
    lda fr
    cmp #255
    beq @x
    inc fr
@x:
    ldx #0                  ; letra
@l: lda fr                  ; t = reloj - 9*letra
    sta fe
    lda ofs_l,x
    sta fd
    lda fe
    sec
    sbc fd
    bcs @vis
    lda #$FF                ; aún no ha empezado a caer: oculta
    bne @gf
@vis:
    cmp #32
    bcs @cero
    tay
    cpy #16
    bne @nc
    txa                     ; primer contacto con el suelo: golpe
    pha
    lda #FX_THUMP
    jsr snd_play
    pla
    tax
    ldy #16
@nc: lda caida,y
    jmp @gf
@cero:
    lda #0
@gf: sta ff
    txa
    asl
    asl
    asl
    asl
    asl
    clc
    adc #59                 ; x de la letra: 28 + 34*i (se usa 32*i + 2*i)
    sta fa
    txa
    asl
    clc
    adc fa
    sta fa                  ; fa = 28 + 34*i (cabe en 8 bits: máx 198)
    lda #0
    sta fb
    ; onda: y = 84 + seno((reloj*3 + i*26) )/8
    lda ft
    asl
    clc
    adc ft
    sta fc
    txa
    asl
    sta fd
    asl
    clc
    adc fd
    asl
    asl
    clc
    adc fc
    tay
    lda sin_tab,y
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror                     ; seno / 16
    clc
    adc #60
    sta fd                  ; y de la letra (centro de la onda)
    lda ff
    cmp #$FF
    beq @yok
    lda fd
    sec
    sbc ff                  ; menos la altura de caída
    sta fd
@yok:
    ; tile base de la letra
    lda letra_idx,x
    asl
    asl
    clc
    adc #S_LETRA
    sta fc
    stx fb
    ; 4 sprites
    txa
    asl
    asl
    clc
    adc #0                  ; sprite = 4*letra
    tay
    lda x5,y
    tay                     ; y = offset OAM
    ldx #0
@q: txa
    and #1
    asl
    asl
    asl
    asl
    clc
    adc fa
    sta OAM_SHADOW,y
    txa
    and #2
    asl
    asl
    asl
    clc
    adc fd
    sta OAM_SHADOW+1,y
    txa
    clc
    adc fc
    sta OAM_SHADOW+2,y
    lda ff
    cmp #$FF
    bne @vy
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
@vy:
    lda #SP_PAL7|SCALE2X
    sta OAM_SHADOW+3,y
    lda #0
    sta OAM_SHADOW+4,y
    tya
    clc
    adc #5
    tay
    inx
    cpx #4
    bne @q
    ldx fb
    inx
    cpx #6
    beq @f
    jmp @l
@f:
    ; degradado de la paleta de sprites 7 (entradas 49-51): el reloj desplaza el tono
    lda ft
    lsr
    and #15
    tax
    lda #50
    ldy grad_h,x
    sty fa
    ldy grad_l,x
    tax
    ldy fa
    sei
    jsr pal_set             ; color 2
    cli
    lda ft
    lsr
    clc
    adc #5
    and #15
    tax
    lda grad_h,x
    sta fa
    lda grad_l,x
    tax
    ldy fa
    lda #51
    sei
    jsr pal_set
    cli
    rts
.endproc

; Apaga los sprites del título.
.rodata
ofs_l: .byte 0,9,18,27,36,45
caida: .byte 50,50,49,48,47,45,43,40,38,34,30,26,22,17,12,6,3,7,10,13,14,14,13,10,7,3,1,3,4,4,3,1
.code
.proc fx_titulo_off
    ldx #0
@l: lda #SPR_OFF
    sta OAM_SHADOW+1,x
    txa
    clc
    adc #5
    tax
    cpx #120
    bne @l
    rts
.endproc

; ----------------------------------------------------------------- destello
; A = nivel inicial (1-15). Baja un nivel cada 2 frames.
.proc fx_flash
    sta flash
    lda #0
    sta fl_t
    lda flash
    ora #$10
    sta VID_FADE
    rts
.endproc

; ----------------------------------------------------------------- muerte
; A = x del jugador (8 bits bajos), X = bit 8. Explosión gigante y 4 esquirlas.
.proc fx_muerte
    sta mu_x
    stx mu_x+1
    lda #196
    sta mu_y
    lda #1
    sta mu_t
    ldx #3
@p: lda mu_x
    clc
    adc #8
    sta fa
    lda mu_x+1
    adc #0
    sta fb
    ; x32 = (x+8) << 5
    lda fa
    sta dx_l,x
    lda fb
    sta dx_h,x
    ldy #5
@s: asl dx_l,x
    rol dx_h,x
    dey
    bne @s
    lda #(196+8)
    sta dy_l,x
    lda #0
    sta dy_h,x
    ldy #5
@t: asl dy_l,x
    rol dy_h,x
    dey
    bne @t
    lda vx_tab,x
    sta dvx,x
    jsr rnd
    and #15
    sec
    sbc #8
    clc
    adc vx_tab,x
    sta dvx,x
    jsr rnd
    and #31
    clc
    adc #$C0                ; -64..-33 en 1/32 px (sube al principio)
    sta dvy,x
    dex
    bpl @p
    lda #11
    jmp fx_flash
.endproc

.proc fx_activo
    lda mu_t
    rts
.endproc

; ----------------------------------------------------------------- frame
.proc fx_frame
    lda flash
    beq @m
    dec flash
    lda flash
    beq @off
    ora #$10
    sta VID_FADE
    bne @m
@off:
    lda #0
    sta VID_FADE
@m: lda mu_t
    beq @r
    inc mu_t
    lda mu_t
    cmp #150
    bcc @mv
    lda #0
    sta mu_t
    ldx #0
@ho: lda #SPR_OFF
    sta OAM_SHADOW+1,x
    txa
    clc
    adc #5
    tax
    cpx #40
    bne @ho
    rts
@mv:
    ldx #3
@d: lda dx_l,x
    sta fa
    lda dvx,x
    bpl @px
    lda #$FF
    bne @ax
@px: lda #0
@ax: sta fb
    clc
    lda dx_l,x
    adc dvx,x
    sta dx_l,x
    lda dx_h,x
    adc fb
    sta dx_h,x
    ; y: velocidad con signo
    lda dvy,x
    bpl @py
    lda #$FF
    bne @ay
@py: lda #0
@ay: sta fb
    clc
    lda dy_l,x
    adc dvy,x
    sta dy_l,x
    lda dy_h,x
    adc fb
    sta dy_h,x
    ; gravedad cada 2 frames
    lda mu_t
    and #1
    bne @n
    inc dvy,x
@n: dex
    bpl @d
@r: rts
.endproc

; ----------------------------------------------------------------- dibujo
; Explosión gigante: sprites 4-7 (al doble) y esquirlas en 0-3.
.proc fx_draw
    lda mu_t
    bne @on
    rts
@on:
    ; cuadro = mu_t / 5 (0-5); después desaparece
    lda mu_t
    ldx #0
@d5: cmp #5
    bcc @fr
    sbc #5
    inx
    bne @d5
@fr:
    cpx #6
    bcc @ok
    ; fin de la explosión grande
    ldy #20
    lda #SPR_OFF
@h: sta OAM_SHADOW+1,y
    pha
    tya
    clc
    adc #5
    tay
    pla
    cpy #40
    bne @h
    jmp @esq
@ok:
    txa
    asl
    asl
    clc
    adc #S_EXP
    sta fc
    ldx #0
@q: txa
    clc
    adc #4
    tay
    lda x5,y
    tay
    txa
    and #1
    asl
    asl
    asl
    asl
    clc
    adc mu_x
    sta OAM_SHADOW,y
    lda mu_x+1
    adc #0
    sta fb
    lda #SP_PAL7|SCALE2X
    ldy fb
    beq @a
    ora #SPR_X8
@a: pha
    txa
    clc
    adc #4
    tay
    lda x5,y
    tay
    pla
    sta OAM_SHADOW+3,y
    txa
    and #2
    asl
    asl
    asl
    clc
    adc mu_y
    sec
    sbc #8
    sta OAM_SHADOW+1,y
    txa
    clc
    adc fc
    sta OAM_SHADOW+2,y
    lda #0
    sta OAM_SHADOW+4,y
    inx
    cpx #4
    bne @q
@esq:
    ldx #3
@e: stx fe
    lda x5,x
    tay
    sty ff                  ; offset OAM
    ; px = x32 >> 5 (9 bits)
    lda dx_l,x
    sta fa
    lda dx_h,x
    sta fb
    ldy #5
@sh: lsr fb
    ror fa
    dey
    bne @sh
    ldy ff
    lda fa
    sec
    sbc #4
    sta OAM_SHADOW,y
    lda fb
    sbc #0
    sta fb
    ; py = y32 >> 5
    lda dy_l,x
    sta fa
    lda dy_h,x
    sta fc
    ldy #5
@sy: lsr fc
    ror fa
    dey
    bne @sy
    ldy ff
    lda fc
    bne @fuera              ; fuera de pantalla (negativa o > 255)
    lda fa
    sec
    sbc #4
    cmp #236
    bcs @fuera
    sta OAM_SHADOW+1,y
    jmp @fl
@fuera:
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
@fl:
    lda mu_t
    lsr
    lsr
    and #1
    clc
    adc #S_EBALA
    sta OAM_SHADOW+2,y
    lda #SP_PAL7
    ldx fb
    beq @nx
    ora #SPR_X8
@nx: sta OAM_SHADOW+3,y
    lda #0
    sta OAM_SHADOW+4,y
    ldx fe
    dex
    bpl @e
    rts
.endproc

.rodata
letra_idx: .byte 0, 1, 2, 1, 3, 1                  ; R A F A G A
vx_tab: .byte $E0, $F0, $10, $20
; degradado de fuego a oro y de vuelta (RGB444 en 16 pasos)
grad_l: .byte $20,$40,$60,$81,$A2,$C3,$E4,$F5,$F6,$F5,$E4,$C3,$A2,$81,$60,$40
grad_h: .byte $08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$0F,$0F,$0E,$0D,$0C,$0B,$0A,$09
