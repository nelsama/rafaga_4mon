; Sonido: voz 0 = efectos. Voces 1 y 2 = música (bajo y melodía); mientras suena
; música, los efectos de la voz 1 se desvían a la voz 0.
.include "hardware.s"
.export snd_mute, snd_init, snd_play, snd_frame, snd_song, snd_stop, snd_activo
SFX_TAM = 10
.zeropage
pl:   .res 2                ; puntero de la melodía
pb:   .res 2                ; puntero del bajo
pd:   .res 2                ; puntero de la bateria
.bss
m_on:   .res 1
m_tl:   .res 1
m_tb:   .res 1
snd_mute: .res 1            ; bit 7 = silencio total de efectos (modo demo)
m_full: .res 1              ; 1 = la música usa las tres voces (títulos); 0 = sólo la voz 3 (juego)
m_td:   .res 1
m_onda: .res 1              ; forma de onda de la melodía
m_paso: .res 1              ; música de juego: semicorchea, fundamental y patrón
m_raiz: .res 1
m_pat:  .res 1
m_pw:   .res 1
fcut:   .res 1              ; corte del filtro (barrido en las explosiones)
ftime:  .res 1
fstep:  .res 1
m_ini:  .res 6              ; inicio de cada pista, para el bucle
v_dur:  .res 3
v_pri:  .res 3
v_fl:   .res 3
v_fh:   .res 3
v_dl:   .res 3
v_dh:   .res 3
v_ctl:  .res 3
s_x:    .res 1
s_y:    .res 1
s_v:    .res 1
.code
.proc snd_init
    lda #0
    ldx #$18
@l: sta SID,x
    dex
    bpl @l
    sta m_on
    sta snd_mute
    sta v_dur
    lda #1
    sta m_full
    lda #0
    sta v_dur+1
    sta v_dur+2
    lda #$0F
    sta SID+$18
    lda #$08
    sta SID+3               ; ancho de pulso al 50 %
    lda #$05
    sta SID+7+3
    lda #$03
    sta SID+14+3
    rts
.endproc

; A = efecto. Conserva X e Y. Con snd_mute (demo) no suena nada.
.proc snd_play
    bit snd_mute
    bpl @sonar
    rts
@sonar:
    pha
    jsr play_core
    pla
    cmp #FX_BOOM
    bne @n1
    ldx #$D0
    ldy #7
    jsr filtro
    lda #FX_THUMP
    jmp play_core
@n1: cmp #FX_MUERTE
    bne @n2
    ldx #$FF
    ldy #3
    jsr filtro
    lda #FX_THUMPG
    jmp play_core
@n2: cmp #FX_DISPARO
    bne @n3
    lda #FX_CLIC
    jsr play_core
    lda #FX_CUERPO
    jmp play_core
@n3: rts
.endproc

; X = corte inicial, Y = paso del barrido por frame. Paso bajo resonante sobre la voz 2.
.proc filtro
    stx fcut
    sty fstep
    lda #60
    sta ftime
    lda #0
    sta SID+$15
    stx SID+$16
    lda #$F2
    sta SID+$17
    lda #$1F
    sta SID+$18
    rts
.endproc

.proc play_core
    stx s_x
    sty s_y
    tax
    lda sfx_off,x
    tay
    ldx sfx,y
    lda m_on
    beq @v
    lda m_full
    beq @gm
    ldx #0
    beq @v
@gm: cpx #2                 ; música de juego: la voz 3 es suya, los efectos pasan a la 2
    bne @v
    ldx #1
@v: lda v_dur,x
    beq @si
    lda sfx+1,y
    cmp v_pri,x
    bcc @no
@si:
    lda sfx+1,y
    sta v_pri,x
    lda sfx+2,y
    sta v_ctl,x
    lda sfx+5,y
    sta v_fl,x
    lda sfx+6,y
    sta v_fh,x
    lda sfx+7,y
    sta v_dl,x
    lda sfx+8,y
    sta v_dh,x
    lda sfx+9,y
    sta v_dur,x
    stx s_v
    lda voz_off,x
    tax
    lda #0
    sta SID+4,x
    lda sfx+3,y
    sta SID+5,x
    lda sfx+4,y
    sta SID+6,x
    lda sfx+5,y
    sta SID,x
    lda sfx+6,y
    sta SID+1,x
    ldy s_v
    lda v_ctl,y
    sta SID+4,x
@no:
    ldx s_x
    ldy s_y
    rts
.endproc

; A = canción. Empieza desde el principio.
.proc snd_song
    ldx #$40
    stx m_onda
    cmp #SONG_JUEGO         ; SONG_JUEGO + n = tema de juego n
    bcc @titulo
    sbc #SONG_JUEGO
    tax
    lda juego_onda,x
    sta m_onda
    txa
    asl
    tax
    lda juego_lista,x
    sta pl
    sta m_ini
    lda juego_lista+1,x
    sta pl+1
    sta m_ini+1
    lda #<vacio             ; sin bajo ni batería
    sta pb
    sta m_ini+2
    sta pd
    sta m_ini+4
    lda #>vacio
    sta pb+1
    sta m_ini+3
    sta pd+1
    sta m_ini+5
    lda #0
    sta m_full
    sta m_paso
    beq @voces
@titulo:
    ldx #1
    stx m_full
    asl
    tax
    lda song_lead,x
    sta pl
    sta m_ini
    lda song_lead+1,x
    sta pl+1
    sta m_ini+1
    lda song_bajo,x
    sta pb
    sta m_ini+2
    lda song_bajo+1,x
    sta pb+1
    sta m_ini+3
    lda song_perc,x
    sta pd
    sta m_ini+4
    lda song_perc+1,x
    sta pd+1
    sta m_ini+5
@voces:
    lda #1
    sta m_tl
    sta m_tb
    sta m_td
    sta m_on
    lda #$08                ; melodía: pulso con barrido de ancho (PWM)
    sta SID+14+5
    lda #$A9
    sta SID+14+6
    lda #$09                ; bajo: sierra seca
    sta SID+7+5
    lda #$F6
    sta SID+7+6
    rts
.endproc

.proc snd_stop
    lda #0
    sta m_on
    sta SID+7+4
    sta SID+14+4
    rts
.endproc

; C = 1 mientras suena música.
.proc snd_activo
    lda m_on
    lsr
    rts
.endproc

.proc snd_frame
    lda ftime
    beq @nf
    dec ftime
    bne @fc
    lda #0                  ; fin del barrido
    sta SID+$17
    lda #$0F
    sta SID+$18
    beq @nf
@fc: lda fcut
    sec
    sbc fstep
    sta fcut
    sta SID+$16
@nf:
    ldx #2
@v: lda v_dur,x
    beq @sig
    ldy voz_off,x
    dec v_dur,x
    bne @sigue
    lda v_ctl,x
    and #$FE
    sta SID+4,y
    jmp @sig
@sigue:
    lda v_fl,x
    clc
    adc v_dl,x
    sta v_fl,x
    sta SID,y
    lda v_fh,x
    adc v_dh,x
    sta v_fh,x
    sta SID+1,y
@sig:
    dex
    bpl @v
    lda m_on
    bne @go
    rts
@go:
    jsr bateria
    ; --- melodía (voz 3)
    dec m_tl
    beq @rl0
    jmp @cl
@rl0:
    lda m_full
    bne @tit
    jsr paso                ; música de juego
    ldx #5
    stx m_tl
    cmp #$80
    beq @sil0
    tax
    lda nota_l,x
    sta SID+14
    lda nota_h,x
    sta SID+14+1
    lda m_onda
    sta SID+14+4
    ora #1
    sta SID+14+4
    jmp @bajo
@sil0:
    lda m_onda
    sta SID+14+4
    jmp @bajo
@tit:
    ldy #0
@rl: lda (pl),y
    cmp #$FF
    bne @nl
    lda m_ini
    sta pl
    lda m_ini+1
    sta pl+1
    jmp @rl
@nl: cmp #$FE
    bne @nota
    lda #$FF
    sta m_tl
    lda m_onda
    sta SID+14+4
    jmp @bajo
@nota:
    cmp #$80
    beq @sil
    tax
    lda nota_l,x
    sta SID+14
    lda nota_h,x
    sta SID+14+1
    lda m_onda
    sta SID+14+4
    ora #1
    sta SID+14+4
    jmp @dl
@sil:
    lda m_onda
    sta SID+14+4
@dl: iny
    lda (pl),y
    sta m_tl
    lda pl
    clc
    adc #2
    sta pl
    bcc @bajo
    inc pl+1
    jmp @bajo
@cl: lda m_tl               ; staccato: suelta 3 frames antes
    cmp #3
    bne @bajo
    lda m_onda
    sta SID+14+4
@bajo:
    ; --- bajo (voz 2); si un efecto usa la voz 1 no se toca
    dec m_tb
    bne @fin
    ldy #0
@rb: lda (pb),y
    cmp #$FF
    bne @nb
    lda m_ini+2
    sta pb
    lda m_ini+3
    sta pb+1
    jmp @rb
@nb: cmp #$FE
    bne @notab
    lda #$FF
    sta m_tb
    lda m_full
    beq @nbr                ; música de juego: el bajo no existe (voz 2 de los efectos)
    lda #$20
    sta SID+7+4
@nbr:
    rts
@notab:
    cmp #$80
    beq @sb
    tax
    lda v_dur+1
    bne @db
    lda nota_l,x
    sta SID+7
    lda nota_h,x
    sta SID+7+1
    lda #$20
    sta SID+7+4
    lda #$21
    sta SID+7+4
    jmp @db
@sb:
    lda v_dur+1
    bne @db
    lda #$20
    sta SID+7+4
@db: iny
    lda (pb),y
    sta m_tb
    lda pb
    clc
    adc #2
    sta pb
    bcc @fin
    inc pb+1
@fin:
    rts
.endproc

; Siguiente semicorchea del tema de juego: A = nota o $80. (pl) = compases.
.proc paso
    lda m_paso
    bne @n
@c: ldy #0
    lda (pl),y
    cmp #$FF
    bne @r
    lda m_ini
    sta pl
    lda m_ini+1
    sta pl+1
    jmp @c
@r: sta m_raiz
    iny
    lda (pl),y
    asl
    asl
    asl
    sta m_pat
    lda pl
    clc
    adc #2
    sta pl
    bcc @n
    inc pl+1
@n: lda m_pat
    clc
    adc m_paso
    tax
    lda m_paso
    clc
    adc #1
    and #7
    sta m_paso
    lda patrones,x
    cmp #$80
    beq @fin
    clc
    adc m_raiz
@fin:
    rts
.endproc

.proc bateria
    inc m_pw                ; ancho de pulso de la melodía: barrido triangular
    lda m_pw
    lsr
    lsr
    and #15
    cmp #8
    bcc @t
    eor #15
@t: clc
    adc #4
    sta SID+14+3
    lda #0
    sta SID+14+2
    dec m_td
    bne @r
    ldy #0
@l: lda (pd),y
    cmp #$FF
    bne @n
    lda m_ini+4
    sta pd
    lda m_ini+5
    sta pd+1
    jmp @l
@n: cmp #$FE
    bne @p
    lda #$FF
    sta m_td
    rts
@p: cmp #$80
    beq @d
    clc
    adc #FX_KICK
    jsr play_core
@d: iny
    lda (pd),y
    sta m_td
    lda pd
    clc
    adc #2
    sta pd
    bcc @r
    inc pd+1
@r: rts
.endproc

.rodata
voz_off: .byte 0, 7, 14
sfx_off:
.repeat 19, I
    .byte I*SFX_TAM
.endrepeat
.macro FX voz, pri, ctl, ad, sr, frec, delta, dur
    .byte voz, pri, ctl, ad, sr
    .word frec, (delta) & $FFFF
    .byte dur
.endmacro
sfx:
    FX 0, 7, $41, $00, $F0, $3000, -$0380, 12   ; disparo: zap grave que cae de ~700 a ~90 Hz (prioridad alta: no lo tapan)
    FX 1, 4, $81, $0B, $C8, $5200, -$00D0, 44   ; explosión enemiga: ruido con filtro
    FX 1, 8, $81, $0B, $F9, $7000, -$0090, 120  ; muerte del jugador: ruido largo
    FX 0, 2, $21, $05, $00, $3000, -$0120,  9   ; disparo enemigo: diente de sierra
    FX 0, 2, $11, $08, $00, $1800,  $0100, 22   ; picada: silbido ascendente
    FX 1, 3, $41, $06, $00, $1E00, -$0180,  7   ; golpe a comandante
    FX 0, 6, $41, $08, $A0, $1200,  $0180, 24   ; comienzo
    FX 0, 5, $11, $09, $90, $3200,  $0200, 18   ; bonus
    FX 0, 2, $41, $05, $00, $5000,  $0000,  4   ; menú
    FX 0, 1, $21, $06, $00, $2200,  $00A0, 12   ; entrada de escuadrón
    FX 1, 3, $21, $06, $00, $1600,  $0060, 30   ; rayo tractor: zumbido que sube
    FX 0, 7, $11, $09, $B0, $5000, -$0120, 90   ; captura: caída larga
    FX 0, 1, $11, $00, $F0, $1A00, -$0300,  7   ; bombo (percusión)
    FX 0, 1, $81, $00, $A8, $3800,  $0000,  7   ; caja
    FX 0, 1, $81, $00, $90, $9000,  $0000,  2   ; charles
    FX 0, 6, $21, $09, $F0, $0E00, -$0090, 12   ; golpe grave de la explosión
    FX 0, 8, $21, $0B, $F8, $1400, -$0060, 60   ; golpe grave de la muerte
    FX 1, 3, $81, $00, $F0, $B000,  $0000,  3   ; chasquido del disparo
    FX 2, 3, $21, $00, $F0, $1800, -$0100, 12   ; cuerpo del disparo: sierra grave

.include "snd.inc"
