; Cápsulas de mejora: las sueltan los enemigos destruidos y se recogen con la nave.
;   P  potencia del arma (0 simple, 1 doble, 2 triple, 3 triple rápida)
;   S  una carga de barrera
;   B  bomba: destruye todo lo que vuela y daña la formación
;   1  vida extra
; Se reparten por fases (una fase = 4 etapas, la que acaba en el bonus):
;   fase   etapas  arma máx.  cápsulas por etapa  además de P
;     1     1-4      doble            1            barrera
;     2     5-8      triple           2            barrera
;     3     9-12     triple           2            barrera, bomba
;     4    13-16     rápida           2            barrera, bomba, vida (rara)
;     5+   17-       rápida           2            igual
; Mientras el arma no llegue al máximo de la fase, la cápsula es P. El bonus no
; suelta nada; acertar los 40 premia con una cápsula al empezar la etapa siguiente.
.include "hardware.s"
.include "gfx.inc"
.import put_txt, snd_play, score_add, esc_gana, en_bomba, dibuja_vidas
.import en_stage, etapa_tipo
.importzp tp, plx, vidas
.import arma
.export pw_reset, pw_etapa, pw_premio, pw_limpia, pw_muerte, pw_baja, pw_suelta
.export pw_frame, pw_draw, pw_hud

OAM_CAP = OAM_SHADOW + 39*5     ; sprite 39

.bss
cap_on:   .res 1
cap_tipo: .res 1
cap_xl:   .res 1
cap_xh:   .res 1
cap_y:    .res 1
cap_t:    .res 1
bajas:    .res 1            ; bajas que faltan para la próxima cápsula
cuota:    .res 1            ; cápsulas que aún puede soltar esta etapa
fase:     .res 1            ; 0-4
seq:      .res 1            ; recorre la lista de extras
premio:   .res 1            ; 1 = bonus perfecto: cápsula al empezar la etapa siguiente
txt:      .res 2
.code

; Partida nueva.
.proc pw_reset
    lda #0
    sta arma
    sta seq
    sta premio
    jmp pw_etapa
.endproc

; Empieza una etapa: cuota de cápsulas según la fase.
.proc pw_etapa
    lda #0
    sta cap_on
    lda en_stage
    lsr
    lsr
    cmp #5
    bcc @f
    lda #4
@f: sta fase
    tax
    ldy cuota_f,x
    lda etapa_tipo
    cmp #2                  ; bonus: no suelta nada
    bne @c
    ldy #0
@c: sty cuota
    lda #18                 ; con una sola cápsula, a media etapa
    cpy #2
    bne @b
    lda #12
@b: sta bajas
    lda premio
    beq @r
    lda #0
    sta premio
    lda #152
    sta cap_xl
    lda #0
    sta cap_xh
    lda #40
    sta cap_y
    jmp pw_nueva
@r: rts
.endproc

.proc pw_premio
    lda #1
    sta premio
    rts
.endproc

.proc pw_limpia
    lda #0
    sta cap_on
    lda #SPR_OFF
    sta OAM_CAP+1
    rts
.endproc

; Al perder la nave se baja un nivel de arma, y se asegura una cápsula para recuperarlo.
.proc pw_muerte
    lda arma
    beq @r
    dec arma
    lda cuota
    bne @h
    inc cuota
    lda #10
    sta bajas
@h: jsr pw_hud
@r: rts
.endproc

; Un enemigo destruido en (A = x bajo, X = x alto, Y = y): cuenta para la próxima cápsula.
.proc pw_baja
    dec bajas
    bne @r
    inc bajas               ; si ahora no puede salir, se reintenta en la siguiente baja
    jmp pw_suelta
@r: rts
.endproc

; Suelta en (A, X, Y) una cápsula de la cuota, si queda y no hay otra cayendo.
.proc pw_suelta
    pha
    lda cuota
    beq @no
    lda cap_on
    bne @no
    cpy #200
    bcs @no
    pla
    sta cap_xl
    stx cap_xh
    sty cap_y
    dec cuota
    lda #14
    sta bajas
    jmp pw_nueva
@no: pla
    rts
.endproc

; Activa la cápsula ya colocada: P hasta el máximo de la fase, después los extras.
.proc pw_nueva
    lda #0
    sta cap_t
    lda #1
    sta cap_on
    ldx fase
    lda arma
    cmp arma_f,x
    bcs @extra
    lda #0
    beq @t
@extra:
    lda #1                  ; fases 1 y 2: barrera
    cpx #2
    bcc @t
    lda seq
    and #7
    tay
    inc seq
    lda extras,y
    cmp #3                  ; la vida extra sólo desde la fase 4
    bne @t
    cpx #3
    bcs @t
    lda #1
@t: sta cap_tipo
    rts
.endproc

; Cae, se balancea y se recoge. A != 0 si la nave está viva.
.proc pw_frame
    ldx cap_on
    bne @on
    rts
@on:
    pha
    inc cap_t
    lda cap_t
    and #3
    beq @x                  ; 0,75 px por frame
    inc cap_y
@x: lda cap_y
    cmp #232
    bcc @v
    pla
    jmp pw_limpia
@v: lda cap_t               ; balanceo: medio píxel a cada lado
    and #1
    bne @col
    lda cap_t
    and #64
    bne @izq
    lda cap_xh
    beq @der
    lda cap_xl
    cmp #48
    bcs @col
@der:
    inc cap_xl
    bne @col
    inc cap_xh
    bne @col
@izq:
    lda cap_xh
    bne @dec
    lda cap_xl
    cmp #8
    bcc @col
@dec:
    lda cap_xl
    bne @d1
    dec cap_xh
@d1: dec cap_xl
@col:
    pla
    beq @r
    lda cap_y
    cmp #184
    bcc @r
    cmp #214
    bcs @r
    ; |capsula - nave| <= 14 px
    sec
    lda cap_xl
    sbc plx
    tax
    lda cap_xh
    sbc plx+1
    beq @pos
    cmp #$FF
    bne @r
    cpx #$F2
    bcs @toma
    rts
@pos:
    cpx #15
    bcc @toma
@r: rts
@toma:
    jsr pw_limpia
    lda #FX_BONUS
    jsr snd_play
    ldx cap_tipo
    beq @pot
    dex
    beq @bar
    dex
    beq @bom
    lda vidas               ; 1: vida extra
    cmp #5
    bcs @pts
    inc vidas
    jmp dibuja_vidas
@pot:
    lda arma
    cmp #3
    bcs @pts
    inc arma
    jmp pw_hud
@bar:
    jmp esc_gana
@bom:
    jmp en_bomba
@pts:
    lda #$00
    ldy #$10                ; ya al máximo: 1000 puntos
    jmp score_add
.endproc

.proc pw_draw
    lda cap_on
    bne @on
    lda #SPR_OFF
    sta OAM_CAP+1
    rts
@on:
    lda cap_xl              ; 16x16: el sprite de 8x8 al doble
    sta OAM_CAP
    lda cap_y
    sta OAM_CAP+1
    lda cap_tipo
    clc
    adc #S_CAPS
    sta OAM_CAP+2
    ldx cap_tipo
    lda pal_cap,x
    ora #SCALE2X
    ldx cap_xh
    beq @f
    ora #SPR_X8
@f: sta OAM_CAP+3
    lda #0
    sta OAM_CAP+4
    rts
.endproc

; "POWER n" bajo el marcador de la barrera.
.proc pw_hud
    lda arma
    clc
    adc #'1'
    sta txt
    lda #0
    sta txt+1
    lda #<t_pow
    sta tp
    lda #>t_pow
    sta tp+1
    lda #7
    ldx #30
    ldy #2
    jsr put_txt
    lda #<txt
    sta tp
    lda #>txt
    sta tp+1
    lda #0
    ldx #37
    ldy #2
    jmp put_txt
.endproc

.rodata
t_pow:   .byte "POWER",0
pal_cap: .byte SP_PAL7, SP_PAL6, SP_PAL5, SP_PAL0
; por fase: cápsulas por etapa y arma máxima
cuota_f: .byte 1, 2, 2, 2, 2
arma_f:  .byte 1, 2, 2, 3, 3
; extras (fase 3 en adelante): 1 barrera, 2 bomba, 3 vida
extras:  .byte 1,2,1,2,1,3,1,2
