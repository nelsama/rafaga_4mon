; Los seis jefes: naves de 80x56 dibujadas en el fondo, en la banda de la formación. Se mueven
; desplazando las líneas de la banda, así que no gastan sprites. Sus 5 poses se leen de la SD
; y animar es sólo volver a escribir el mapa (los patrones ya están en el banco 1).
; Poses: 0-3 ciclo y 4 ataque; el ojo: 0 centro, 1 izquierda, 2 derecha, 3 entornado, 4 cerrado.
;   0 acorazado   abanico y cañonazos, saca escoltas
;   1 cangrejo    dispara con las pinzas; hay que romperlas antes de dañar el cuerpo; embiste
;   2 ojo         sólo recibe daño abierto y al abrirse lanza un anillo
;   3 serpiente   ondula, escupe ráfagas y baja
;   4 reina       enjambres y aguijonazos
;   5 devorador   tres fases según la vida que le quede
.include "hardware.s"
.include "gfx.inc"
.importzp tp, plx, ls_a, ls_n, ls_vl, ls_vh
.import ls_x, put_txt, rnd, sin_tab, snd_play, score_add
.import apunta_px, bala_nueva, bala_pos, explota_px, secuaz, pw_suelta
.import eb_max, bspd
.import en_vivos, en_stage
.import gfx_jefe, jmap, jpal
.export jefe_carga, jefe_ini, jefe_off, jefe_scroll, jefe_frame, jefe_bala

.ifdef AUTOJEFE
.export j_on, j_x, j_g, j_n
.endif

COL     = 15                ; columna izquierda del mapa (x = 120)
FILA    = 6                 ; fila superior (y = 48)

.bss
j_on:    .res 1             ; 1 = hay jefe en pantalla
j_n:     .res 1             ; cuál (0-5)
j_hp:    .res 1             ; vida del cuerpo
j_g:     .res 2             ; vida de las pinzas
j_tot:   .res 1             ; suma de las tres
j_max:   .res 1
j_div:   .res 1             ; golpes por tramo de la barra de vida
j_ph:    .res 1             ; fase del vaivén
j_t:     .res 1             ; reloj
j_x:     .res 1             ; x en pantalla (49..191)
j_fila:  .res 1             ; bajada en filas (0-3)
j_cd:    .res 1             ; frames para la próxima salva
j_cnt:   .res 1             ; salvas disparadas
j_sec:   .res 1             ; frames para el próximo escolta
j_emb:   .res 1             ; frames para la próxima embestida
j_paso:  .res 1             ; paso de la embestida (0 = quieto)
j_ojo:   .res 1             ; frames para abrir o cerrar
j_abre:  .res 1             ; 1 = ojo abierto
j_fl:    .res 1             ; destello al recibir un golpe
j_muere: .res 1             ; cuenta atrás de la destrucción
j_gol:   .res 1
j_modo:  .res 1             ; 1 = dibujar, 0 = borrar
j_tmp:   .res 1
j_rx:    .res 1
j_col:   .res 1
j_row:   .res 1
j_ox:    .res 1             ; origen del disparo, relativo al jefe
j_oy:    .res 1
j_k:     .res 1             ; balas del abanico
j_sep:   .res 1
j_ang:   .res 1
j_bar:   .res 21
j_cua:   .res 1             ; pose en pantalla
j_pend:  .res 1             ; 1 = redibujar en el próximo VBLANK
j_borra: .res 1             ; fila del mapa que dejó libre al moverse (0 = ninguna)
j_corte: .res 1             ; filas todavía ocultas mientras entra (7 -> 0)
j_ent:   .res 1
j_anim:  .res 1
j_atk:   .res 1             ; frames que le quedan a la pose de ataque
j_humo:  .res 1
.code

; X = jefe de esta etapa: lee su dibujo. C = 1 si no se pudo.
.proc jefe_carga
    lda en_stage
    lsr
    lsr
@m: cmp #6
    bcc @ok
    sbc #6
    bcs @m
@ok:
    sta j_n
    tax
    jsr gfx_jefe
    ldx j_n                 ; no toca C
    lda nom_lo,x
    sta tp
    lda nom_hi,x
    sta tp+1
    rts
.endproc

.proc jefe_off
    lda j_on
    beq @r
    lda #0
    sta j_on
    lda #<t_vacia
    sta tp
    lda #>t_vacia
    sta tp+1
    lda #0
    ldx #10
    ldy #0                  ; fila 0: la 3 se repite al pie de la pantalla
    jmp put_txt
@r: rts
.endproc

; Al terminar el anuncio de la etapa: dibuja el jefe y reinicia su vida.
.proc jefe_ini
    ldx j_n
    lda vida,x
    ldy en_stage
    cpy #24                 ; segunda vuelta: la mitad más de vida
    bcc @v
    lsr
    clc
    adc vida,x
    bcc @v
    lda #255
@v: sta j_hp
    lda #0
    cpx #1
    bne @g
    lda #12
@g: sta j_g
    sta j_g+1
    jsr suma
    sta j_max
    ldx #0                  ; golpes por tramo = vida / 20, hacia arriba
    sec
@d: inx
    sbc #20
    beq @dd
    bcs @d
@dd:
    stx j_div
    lda #0
    sta j_ph
    sta j_t
    sta j_fl
    sta j_muere
    sta j_fila
    sta j_cnt
    sta j_paso
    sta j_abre
    sta j_gol
    sta j_cua
    sta j_borra
    sta j_anim
    sta j_atk
    lda #7
    sta j_corte             ; entra asomando desde arriba
    sta j_ent
    lda #40
    sta j_humo
    lda #1
    sta j_pend
    sta j_on
    lda #100
    sta j_cd
    sta j_ojo
    lda #180
    sta j_sec
    sta j_emb
    lda #120
    sta j_x
    ldx j_n                 ; cada jefe: cuántas balas a la vez y a qué velocidad
    lda balas,x
    sta eb_max
    lda vbala,x
    sta bspd
    jsr colores
    jmp barra
.endproc

.proc suma
    lda j_hp
    clc
    adc j_g
    adc j_g+1
    bcc @s
    lda #255
@s: sta j_tot
    rts
.endproc

; Sube las paletas del jefe: en blanco si destella, con párpado si el ojo está cerrado.
.proc colores
    ldx #0
@l: lda pent,x
    sta VID_PAL_PTR
    stx j_tmp
    lda j_fl
    beq @normal
    lda es_c1,x             ; el contorno no destella
    bne @normal
    lda #$FF
    sta VID_PAL_LO
    lda #$0F
    sta VID_PAL_HI
    bne @sig
@normal:
    txa
    asl
    tax
    lda jpal,x
    sta VID_PAL_LO
    lda jpal+1,x
    sta VID_PAL_HI
@sig:
    ldx j_tmp
    inx
    cpx #12
    bne @l
    rts
.endproc

; ------------------------------------------------------------------ dibujo
; VID_ADDR = fila j_row, columna COL, área A.
.proc dir
    sta j_tmp
    lda j_row
    lsr
    ror
    ror                     ; los dos bits bajos de la fila quedan arriba
    and #$C0
    ora #COL
    sta VID_ADDR_LO
    lda j_row
    lsr
    lsr
    ora j_tmp
    sta VID_ADDR_HI
    rts
.endproc

; A = 1 dibuja la pose j_cua en la fila actual (sin las j_corte filas de arriba), 0 lo borra.
.proc dibuja
    sta j_modo
    lda #<(jmap-140)
    sta tp
    lda #>(jmap-140)
    sta tp+1
    ldx j_cua
@p: clc
    lda tp
    adc #140
    sta tp
    bcc @q
    inc tp+1
@q: dex
    bpl @p
    ldx #0                  ; casilla (0-69)
    ldy j_corte
    beq @s
@k: clc
    lda tp
    adc #10
    sta tp
    bcc @k2
    inc tp+1
@k2:
    txa
    clc
    adc #10
    tax
    dey
    bne @k
@s: lda #FILA
    clc
    adc j_fila
    sta j_row
@f: cpx #70
    bcs @fin
    stx j_rx
    lda #AREA_MAP
    jsr dir
    ldy #0
@c: jsr hueco
    bcc @v
    lda #T_VACIO
    bne @w
@v: lda (tp),y
@w: sta VID_INC
    inx
    iny
    cpy #10
    bne @c
    lda #AREA_ATTR
    jsr dir
    ldx j_rx
    ldy #0
@a: jsr hueco
    bcc @av
    lda #0                  ; vacío: patrón del banco 0
    beq @aw
@av:
    sty j_tmp
    tya
    clc
    adc #70
    tay
    lda (tp),y
    ldy j_tmp
@aw:
    sta VID_INC
    inx
    iny
    cpy #10
    bne @a
    clc
    lda tp
    adc #10
    sta tp
    bcc @n
    inc tp+1
@n: inc j_row
    bne @f
@fin:
    rts
.endproc

; X = casilla (0-69), Y = columna: C = 1 si va vacía. Conserva X, Y.
.proc hueco
    lda j_modo
    beq @si
    cpx #40                 ; las pinzas ocupan las 4 filas de arriba, 3 columnas por lado
    bcs @no
    cpy #3
    bcs @der
    lda j_n
    cmp #1
    bne @no
    lda j_g
    beq @si
    bne @no
@der:
    cpy #7
    bcc @no
    lda j_n
    cmp #1
    bne @no
    lda j_g+1
    beq @si
@no: clc
    rts
@si: sec
    rts
.endproc

; A = fila del mapa: la vacía en las columnas del jefe.
.proc borra_fila
    sta j_row
    lda #AREA_MAP
    jsr dir
    lda #T_VACIO
    .repeat 10
    sta VID_INC
    .endrepeat
    lda #AREA_ATTR
    jsr dir
    lda #0
    .repeat 10
    sta VID_INC
    .endrepeat
    rts
.endproc

; Cambios de pose o de fila pendientes (dentro del VBLANK, para que no se vean a medias).
.proc repinta
    lda j_pend
    beq @r
    lda #0
    sta j_pend
    lda j_borra
    beq @d
    jsr borra_fila
    lda #0
    sta j_borra
@d: lda #1
    jmp dibuja
@r: rts
.endproc

; ------------------------------------------------------------------ vaivén
; Al empezar el VBLANK, en lugar de la respiración de la formación.
.proc jefe_scroll
    lda j_on
    bne @on
    rts
@on:
    inc j_t
    lda j_muere
    ora j_corte
    beq @mueve
    lda j_t                 ; al entrar y al morir tiembla
    and #2
    asl
    sec
    sbc #2
    clc
    adc #0
    sta j_col
    jmp @temblor
@mueve:
    ldx j_n
    lda j_ph
    clc
    adc vel,x
    sta j_ph
    lda j_max
    lsr
    cmp j_tot
    bcc @pon
    inc j_ph                ; con media vida va más rápido
@pon:
    ldx j_ph
    lda sin_tab,x           ; -127..127
    cmp #$80
    ror                     ; /2
    sta j_tmp
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    clc
    adc j_tmp
    sta j_col               ; dx con signo, +-71
@temblor:
    lda j_col
    clc
    adc #120
    sta j_x
    lda j_n
    cmp #3
    beq @onda
    lda #48
    sta ls_a
    lda #80
    sta ls_n
    lda j_col
    jsr pon
    jmp repinta
@onda:                      ; la serpiente: cada fila de 8 líneas con su propio desfase
    lda j_t
    asl
    sta j_row
    lda #48
    sta ls_a
    lda #8
    sta ls_n
@s: ldx j_row
    lda sin_tab,x
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror                     ; +-7
    clc
    adc j_col
    jsr pon
    lda j_row
    clc
    adc #30
    sta j_row
    lda ls_a
    clc
    adc #8
    sta ls_a
    cmp #128
    bne @s
    jmp repinta
.endproc

; A = desplazamiento del dibujo (con signo): la tabla lleva el contrario.
.proc pon
    eor #$FF
    clc
    adc #1
    sta ls_vl
    ldx #0
    cmp #$80
    bcc @p
    ldx #7
@p: stx ls_vh
    jmp ls_x
.endproc

; ------------------------------------------------------------------ disparos
; y del borde superior del jefe.
.proc arriba
    lda j_fila
    asl
    asl
    asl
    clc
    adc #48
    rts
.endproc

; A = rumbo desde el origen (j_ox, j_oy) hacia la nave.
.proc hacia_nave
    lda j_x
    clc
    adc j_ox
    sta j_tmp
    sec
    lda plx
    sbc j_tmp
    sta j_tmp
    lda plx+1
    sbc #0
    tax
    lda j_tmp
    clc
    adc #8                  ; centro de la nave
    bcc @c
    inx
@c: sta j_tmp
    jsr arriba
    clc
    adc j_oy
    sta j_rx
    lda #PLAYER_Y+8
    sec
    sbc j_rx
    tay
    lda j_tmp
    jmp apunta_px
.endproc

.proc hacia_abajo
    lda #0
    tax
    ldy #60
    jmp apunta_px
.endproc

; Abanico de j_k balas separadas j_sep desde (j_ox, j_oy), centrado en el rumbo A.
.proc abanico
    sta j_ang
    lda j_sep
    lsr
    sta j_tmp
    ldx j_k
@c: dex
    beq @l
    lda j_ang
    sec
    sbc j_tmp
    sta j_ang
    jmp @c
@l: jsr arriba
    clc
    adc j_oy
    tay
    lda j_x
    clc
    adc j_ox
    ldx #0
    bcc @x
    inx
@x: jsr bala_pos
    lda j_ang
    jsr bala_nueva
    lda j_ang
    clc
    adc j_sep
    sta j_ang
    dec j_k
    bne @l
    rts
.endproc

; X = ox, Y = oy, A = balas; j_sep = separación.
.proc apuntado
    stx j_ox
    sty j_oy
    sta j_k
    jsr hacia_nave
    jmp abanico
.endproc

.proc recto
    stx j_ox
    sty j_oy
    sta j_k
    jsr hacia_abajo
    jmp abanico
.endproc

.macro TIRA tipo, ox, oy, balas, sep
    lda #sep
    sta j_sep
    lda #balas
    ldx #ox
    ldy #oy
    jsr tipo
.endmacro

.proc salva
    inc j_cnt
    ldx j_n
    lda furia_hi,x
    pha
    lda furia_lo,x
    pha
    rts
.endproc

.proc s_acorazado
    lda j_cnt
    and #1
    beq @canon
    TIRA apuntado, 40, 46, 3, 18
    rts
@canon:
    TIRA recto, 8, 52, 1, 0
    TIRA recto, 72, 52, 1, 0
    rts
.endproc

.proc s_cangrejo
    lda j_g
    ora j_g+1
    beq @boca
    lda j_cnt
    and #1
    tax
    lda j_g,x
    bne @p
    txa
    eor #1
    tax
@p: cpx #0
    bne @d
    TIRA apuntado, 12, 28, 2, 12
    rts
@d: TIRA apuntado, 68, 28, 2, 12
    rts
@boca:
    TIRA apuntado, 40, 46, 5, 16
    rts
.endproc

.proc s_ojo
    lda j_abre
    beq @r
    TIRA apuntado, 40, 30, 1, 0
@r: rts
.endproc

.proc s_serpiente
    TIRA apuntado, 40, 50, 1, 0
    lda j_cnt
    and #3
    beq @r
    lda #9                  ; ráfaga de cuatro
    sta j_cd
@r: rts
.endproc

.proc s_reina
    lda j_cnt
    and #1
    beq @dos
    TIRA recto, 24, 48, 1, 0
    TIRA recto, 40, 54, 1, 0
    TIRA recto, 56, 48, 1, 0
    rts
@dos:
    TIRA apuntado, 40, 52, 2, 14
    rts
.endproc

.proc s_devorador
    lda j_max
    lsr
    lsr
    sta j_tmp               ; un cuarto
    cmp j_tot
    bcs @tres
    asl
    adc j_tmp               ; tres cuartos
    cmp j_tot
    bcs @dos
    TIRA apuntado, 40, 44, 5, 16
    rts
@dos:
    TIRA recto, 40, 44, 7, 22
    rts
@tres:
    TIRA apuntado, 40, 44, 3, 14
    lda j_cnt
    and #3
    beq @r
    lda #12
    sta j_cd
@r: rts
.endproc

; ------------------------------------------------------------------ por frame
.proc jefe_frame
    lda j_on
    bne @on
    rts
@on:
    lda j_muere
    beq @vivo
    jmp muriendo
@vivo:
    lda j_corte             ; entrando: ni ataca ni recibe daño
    beq @dentro
    dec j_ent
    bne @e
    lda #9
    sta j_ent
    dec j_corte
    lda #1
    sta j_pend
    lda #FX_GOLPE
    jsr snd_play
@e: rts
@dentro:
    jsr pose
    lda j_max               ; herido: chispas por el casco
    lsr
    cmp j_tot
    bcc @fl
    dec j_humo
    bne @fl
    lda #36
    sta j_humo
    jsr explota_azar
@fl:
    lda j_fl
    beq @ojo
    dec j_fl
    bne @ojo
    jsr colores
@ojo:
    lda j_n
    cmp #2
    bne @cd
    dec j_ojo
    bne @cd
    lda j_abre
    eor #1
    sta j_abre
    ldx #90                 ; cerrado
    cmp #0
    beq @t
    ldx #220                ; abierto
@t: stx j_ojo
    lda j_abre
    beq @cd
    TIRA recto, 40, 34, 7, 20
@cd:
    lda j_cd
    cmp #16                 ; avisa: se prepara antes de disparar
    bne @cc
    lda #28
    sta j_atk
@cc:
    dec j_cd
    bne @sec
    ldx j_n
    lda j_max
    lsr
    cmp j_tot
    lda cad,x
    bcc @c
    lda cad2,x
@c: sta j_cd
    jsr salva
@sec:
    ldx j_n
    lda escolta,x
    beq @emb
    dec j_sec
    bne @emb
    sta j_sec
    jsr arriba
    clc
    adc #44
    tay
    lda j_x
    clc
    adc #32
    ldx #0
    bcc @x
    inx
@x: jsr secuaz
@emb:
    ldx j_n
    lda embiste,x
    beq @r
    lda j_paso
    bne @baja
    dec j_emb
    bne @r
    lda embiste,x
    sta j_emb
    lda #1
    sta j_paso
    rts
@baja:
    inc j_paso
    lda j_paso
    and #7
    bne @r
    lda j_paso
    lsr
    lsr
    lsr
    and #7
    tax
    lda bajada,x
    cmp j_fila
    beq @fin
    bcc @sube
    sta j_fila
    clc
    adc #FILA-1             ; la fila que quedó arriba
    bne @libre
@sube:
    sta j_fila
    clc
    adc #FILA+7             ; la que quedó abajo
@libre:
    sta j_borra
    lda #1
    sta j_pend
    rts
@fin:
    cpx #7
    bne @r
    lda #0
    sta j_paso
@r: rts
.endproc

; Elige la pose de este frame; si cambia, se redibuja en el VBLANK.
.proc pose
    lda j_n
    cmp #2
    beq @ojo
    lda j_atk
    beq @ciclo
    dec j_atk
    lda #4
    bne @pon
@ciclo:
    inc j_anim
    lda j_max
    lsr
    cmp j_tot
    bcc @n
    inc j_anim              ; herido: más nervioso
@n: lda j_anim
    lsr
    lsr
    ldx j_n
    cpx #4                  ; la reina aletea al doble
    beq @m
    lsr
@m: and #3
    jmp @pon
@ojo:
    lda j_ojo               ; a punto de abrir o cerrar: entornado
    cmp #12
    bcc @medio
    lda j_abre
    beq @cerrado
    lda j_x                 ; mira hacia la nave
    clc
    adc #32
    sta j_tmp
    lda plx+1
    bne @dcha
    lda plx
    sec
    sbc j_tmp
    bcc @izq
    cmp #40
    bcs @dcha
    lda #0
    beq @pon
@izq:
    eor #$FF
    cmp #40
    bcc @centro
    lda #1
    bne @pon
@dcha:
    lda #2
    bne @pon
@centro:
    lda #0
    beq @pon
@medio:
    lda #3
    bne @pon
@cerrado:
    lda #4
@pon:
    cmp j_cua
    beq @r
    sta j_cua
    lda #1
    sta j_pend
@r: rts
.endproc

; ------------------------------------------------------------------ impactos
; El disparo del jugador en (X = x bajo, A = x alto, Y = y): C = 1 si el jefe lo para.
.proc jefe_bala
    sta j_tmp
    lda j_on
    beq @no
    lda j_muere
    ora j_corte
    bne @no
    txa
    sec
    sbc j_x
    sta j_rx
    lda j_tmp
    sbc #0
    bne @no
    lda j_rx
    cmp #80
    bcs @no
    sty j_tmp
    jsr arriba
    sta j_col
    lda j_tmp
    sec
    sbc j_col
    bcc @no
    cmp #8
    bcc @no
    cmp #52
    bcs @no
    ldx j_n
    lda j_rx
    cpx #1
    beq @cangrejo
    cpx #4
    beq @reina
    cmp blanco,x            ; margen: fuera de la zona blanda rebota
    bcc @para
    sta j_tmp
    lda #79
    sec
    sbc blanco,x
    cmp j_tmp
    bcc @para
    cpx #2
    bne @cuerpo
    lda j_abre
    bne @cuerpo
@para:
    lda #FX_CLIC
    jsr snd_play
    sec
    rts
@no: clc
    rts
@reina:                     ; las alas dejan pasar
    cmp #24
    bcc @no
    cmp #56
    bcs @no
    bcc @cuerpo
@cangrejo:
    ldx #0
    cmp #26
    bcc @pinza
    inx
    cmp #54
    bcs @pinza
    lda j_g
    ora j_g+1
    bne @para               ; con pinzas el cuerpo no sufre
    beq @cuerpo
@pinza:
    lda j_g,x
    beq @no
    dec j_g,x
    bne @dolor
    lda #1
    sta j_pend              ; pinza rota
    lda #$00
    ldy #$10                ; 1000 puntos
    jsr score_add
    jsr explota_azar
    jmp @dolor
@cuerpo:
    lda j_n                 ; el devorador va blindado: dos impactos por punto de vida
    cmp #5
    bne @quita
    lda j_gol
    lsr
    bcc @dolor
@quita:
    dec j_hp
@dolor:
    lda #FX_GOLPE
    jsr snd_play
    lda #3
    sta j_fl
    jsr colores
    lda #$10                ; 10 puntos por impacto
    ldy #0
    jsr score_add
    jsr suma
    lda j_hp
    beq @fin
    inc j_gol
    lda j_gol
    and #15
    bne @b
    jsr arriba              ; cada 16 golpes suelta algo
    clc
    adc #52
    tay
    lda j_x
    clc
    adc #32
    ldx #0
    bcc @k
    inx
@k: jsr pw_suelta
@b: jsr barra
    sec
    rts
@fin:
    lda #120
    sta j_muere
    lda #0
    sta j_tot
    jsr barra
    sec
    rts
.endproc

; Una explosión en un punto al azar del casco.
.proc explota_azar
    jsr rnd
    and #63
    clc
    adc #8
    sta j_rx
    jsr rnd
    and #31
    sta j_col
    jsr arriba
    clc
    adc j_col
    adc #8
    tay
    lda j_x
    clc
    adc j_rx
    ldx #0
    bcc @x
    inx
@x: jmp explota_px
.endproc

.proc muriendo
    dec j_muere
    beq @acabado
    lda j_muere
    cmp #30
    beq @borra
    bcc @r
    and #7
    bne @r
    jsr desgarra
    jmp explota_azar
@borra:
    lda #0
    jmp dibuja
@acabado:
    jsr jefe_off
    lda #0
    sta en_vivos
    ldy #$50                ; 5000 puntos
    jmp score_add
@r: rts
.endproc

; Al morir se le van cayendo pedazos: vacía tres casillas al azar.
.proc desgarra
    lda #3
    sta j_k
@l: jsr rnd
    and #7                  ; fila 0-7
    clc
    adc j_fila
    adc #FILA
    sta j_row
    jsr rnd
    and #7
    clc
    adc #COL+1
    sta j_col
    lda #AREA_MAP
    jsr casilla
    lda #T_VACIO
    sta VID_DATA
    lda #AREA_ATTR
    jsr casilla
    lda #0
    sta VID_DATA
    dec j_k
    bne @l
    rts
.endproc

; VID_ADDR = fila j_row, columna j_col; A = área.
.proc casilla
    sta j_tmp
    lda j_row
    lsr
    ror
    ror
    and #$C0
    ora j_col
    sta VID_ADDR_LO
    lda j_row
    lsr
    lsr
    ora j_tmp
    sta VID_ADDR_HI
    rts
.endproc

; Barra de vida en la fila 0.
.proc barra
    lda j_tot
    ldx #0
@l: cmp #0
    beq @resto
    pha
    lda #'='
    sta j_bar,x
    pla
    inx
    sec
    sbc j_div
    beq @resto
    bcs @l
@resto:
    lda #' '
@r: cpx #20
    bcs @f
    sta j_bar,x
    inx
    bne @r
@f: lda #0
    sta j_bar+20
    lda #<j_bar
    sta tp
    lda #>j_bar
    sta tp+1
    lda #7
    ldx #10
    ldy #0                  ; fila 0: la 3 se repite al pie de la pantalla
    jmp put_txt
.endproc

.rodata
;                 acor cangr ojo  serp reina devo
vida:     .byte    60,  44,   55,  110, 190,  200
vel:      .byte     1,   2,    1,    2,   1,    1
cad:      .byte    84,  52,   44,   70,  52,   64
cad2:     .byte    66,  36,   30,   46,  36,   44
escolta:  .byte     0,   0,    0,  240,  75,  170
balas:    .byte     3,   4,    5,    5,   6,    7       ; en pantalla - 1
vbala:    .byte    80,  88,   96,  104, 112,  120
embiste:  .byte     0, 230,    0,  200,   0,  220
blanco:   .byte     8,   0,   18,   24,   0,   16      ; margen blindado a cada lado
bajada:   .byte     1,   2,    3,    3,   3,    2,   1,   0
; entradas de paleta de fondo (paletas 1, 2, 4 y 5, colores 1-3)
pent:     .byte 5,6,7, 9,10,11, 33,34,35, 37,38,39
es_c1:    .byte 1,0,0, 1,0,0, 1,0,0, 1,0,0
mod3:     .byte 0,1,2, 0,1,2, 0,1,2, 0,1,2
furia_lo: .byte <(s_acorazado-1), <(s_cangrejo-1), <(s_ojo-1), <(s_serpiente-1), <(s_reina-1), <(s_devorador-1)
furia_hi: .byte >(s_acorazado-1), >(s_cangrejo-1), >(s_ojo-1), >(s_serpiente-1), >(s_reina-1), >(s_devorador-1)
nom_lo:   .byte <n0, <n1, <n2, <n3, <n4, <n5
nom_hi:   .byte >n0, >n1, >n2, >n3, >n4, >n5
n0: .byte "  ACORAZADO ",0
n1: .byte "  CANGREJO  ",0
n2: .byte " OJO ABISAL ",0
n3: .byte "  SERPIENTE ",0
n4: .byte "REINA AVISPA",0
n5: .byte " DEVORADOR  ",0
t_vacia: .byte "                    ",0
