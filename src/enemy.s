; Enemigos en vuelo: entradas por escuadrón, picadas, regreso a la formación,
; disparos, colisiones con los disparos del jugador y explosiones.
; Posiciones en 1/64 de píxel (15 bits). Un enemigo en formación es un tile del
; fondo (form.s); al salir o entrar pasa a ser una "nave" de 4 sprites.
.include "hardware.s"
.include "gfx.inc"
.import rnd, sin_tab, atan_tab, dir_k, dir_fl
.import f_alive, form_cell
.importzp form_dx
.import spr16, x5
.importzp sx, sy, st, sf, plx
.import b_on, b_xl, b_xh, b_y, dual
.import score_ev, snd_play, score_add
.import pw_baja, jefe_frame, jefe_bala, gfx_ok, nv_pat
.import sq_ds, sq_sp, sq_hp
.export etapa_tipo, eb_max, bspd, en_bomba, apunta_px, bala_nueva, bala_pos, explota_px, secuaz
.export en_init, en_frame, en_draw, eb_limpia, en_bot
.import esc_t, fx_activo
.export cap_st, cap_draw_hide, hit_kind, bm_cx
.export en_vivos, en_stage, hit_player, en_nuevo, en_chal, ch_hits, en_cfg

NE      = 6                 ; naves en vuelo a la vez
ES_FREE = 0
ES_ENTER = 1
ES_HOME = 2
ES_DIVE = 3
ES_BEAM = 5                 ; comandante con rayo tractor
ES_EXPL = 4
ES_ROCK = 6                 ; asteroide
NB      = 7                 ; disparos del jugador (player.s)
; tipos de etapa
TE_NORM  = 0
TE_JEFE  = 1
TE_BONUS = 2
TE_METEO = 3
METEOROS = 28
SPR_NAVE0 = 12              ; sprites 12-43

.zeropage
k:      .res 1              ; nave en curso
pp:     .res 2              ; puntero a la trayectoria
t0:     .res 1
t1:     .res 1
t2:     .res 1
t3:     .res 1
mr:     .res 2              ; resultado de multiplicar
adx:    .res 2
ady:    .res 2
mvs:    .res 1              ; velocidad para mul_vel
c0:     .res 1
c1:     .res 1
.bss
e_st:   .res NE
e_ty:   .res NE
e_ds:   .res NE             ; qué nave es (0-7, escuadra.s)
e_sp:   .res NE             ; y su paleta de sprite
fd_t:   .res 1              ; disparos desde la formación: espera
nx:     .res 1              ; balas de más que faltan en este disparo
ang0:   .res 1
e_c:    .res NE
e_r:    .res NE
e_xl:   .res NE
e_xh:   .res NE
e_yl:   .res NE
e_yh:   .res NE
e_ah:   .res NE
e_al:   .res NE
e_spd:  .res NE
e_trn:  .res NE
e_seg:  .res NE
e_pl:   .res NE
e_ph:   .res NE
e_mir:  .res NE
e_hp:   .res NE
e_tmr:  .res NE
e_fin:  .res NE             ; la trayectoria ya terminó
e_vis:  .res NE             ; hay sprites encendidos
wv_n:   .res 1              ; siguiente enemigo de la cola (0-40)
wv_tmr: .res 1
atk_tmr: .res 1
en_stage: .res 1
en_vivos: .res 1            ; enemigos que quedan (formación + vuelo)
frm:    .res 1
st_tmr: .res 1
en_nuevo: .res 1            ; 1 al empezar una etapa nueva, 2 al acabar una etapa de bonus
en_chal:  .res 1            ; 1 en la etapa de bonus
ch_hits:  .res 1            ; aciertos en la etapa de bonus
fcd:      .res 1            ; frames entre disparos de una misma nave
fmask:    .res 1            ; máscara de azar del disparo (menor = más disparos)
mxd:      .res 1            ; naves en vuelo a la vez como máximo
bspd:     .res 1            ; velocidad de los disparos enemigos
atk_iv:   .res 1            ; frames entre picadas
fase:     .res 1            ; 0-4: cada 4 etapas sube la dificultad
tgx:      .res 2
bq:       .res 1
pw_b:     .res 1            ; ancho de la zona de impacto (14 o 30)
pw_s:     .res 1            ; (12 o 28)
pw_bv:    .res 1            ; ventana vertical de las balas: base y alto
pw_bh:    .res 1
pw_ed:    .res 1            ; ventana vertical de las naves: hacia abajo
pw_en:    .res 1            ; y hacia arriba (negativo)
bc_l:     .res 1            ; centro de la nave (piloto de la demo)
bc_h:     .res 1
bd_r:     .res 1
bt_c:     .res 1
bt_k:     .res 1
bt_o:     .res 1
pxe:      .res 2            ; x del jugador menos el margen izquierdo de la ventana
tgy:      .res 1
bm_on:    .res 1            ; rayo tractor activo
bm_cx:    .res 2            ; centro x del rayo (píxeles)
bm_y:     .res 1            ; y del comandante que lo emite
bm_k:     .res 1            ; nave que lo emite
cap_st:   .res 1            ; 0 nada, 1 raptando, 2 retenida en la formación, 3 llevada, 4 rescatada
cap_t:    .res 1
cap_k:    .res 1            ; nave que la lleva
cap_c:    .res 1            ; columna de la formación donde está retenida
cp_x:     .res 2            ; posición de la nave capturada (píxeles)
cp_y:     .res 1
hit_kind: .res 1            ; 0 = golpe, 1 = capturado por el rayo
pp_t:     .res 1            ; puntos flotantes: tiempo
pp_x:     .res 2
pp_y:     .res 1
pp_d:     .res 3
etapa_tipo: .res 1
suelto:   .res 1            ; 1 = las naves que salen de pantalla no vuelven (bonus y jefe)
met_n:    .res 1            ; rocas que faltan por salir
met_t:    .res 1
bm_i:     .res 1
bm_c:     .res 1
bm_f:     .res 1
pos_t:    .res 2
.code

.proc en_init
    ldx #NE-1
@l: lda #ES_FREE
    sta e_st,x
    lda #0
    sta e_vis,x
    dex
    bpl @l
    lda #0
    sta wv_n
    sta wv_tmr
    sta en_stage
    sta frm
    sta pp_t
    sta en_nuevo
    sta ch_hits
    sta bm_on
    sta cap_st
    sta hit_kind
    ldx #EBN-1              ; sin balas enemigas pendientes (no se dibujan en el título)
@eb: sta eb_on,x
    dex
    bpl @eb
    jsr cap_draw_hide
    lda #60
    sta atk_tmr
    sta st_tmr
    lda #1
    sta $C05C               ; multiplicador con signo
    ; la formación empieza vacía: se llena al aterrizar
    ldy #49
    lda #0
@c: sta f_alive,y
    dey
    bpl @c
    ldy #4
@r: ldx #9
@k: sty t0
    stx t1
    jsr form_cell
    ldy t0
    ldx t1
    dex
    bpl @k
    dey
    bpl @r
    jmp en_cfg
.endproc

;  Dificultad y tipo de etapa según en_stage.
.proc en_cfg
    lda en_stage
    and #7
    tax
    lda tipos_etapa,x
    cmp #TE_JEFE
    bne @t
    ldy gfx_ok              ; sin RAFAGA.GFX no hay jefes
    bne @t
    lda #TE_NORM
@t: sta etapa_tipo
    ldy #3
    cmp #TE_JEFE
    bne @e
    ldy #EBN-1
@e: sty eb_max
    lda #0
    sta en_chal
    sta suelto
    sta wv_n
    lda #40
    sta en_vivos
    lda etapa_tipo
    cmp #TE_BONUS
    bne @nb
    inc en_chal
    inc suelto
    lda #0
    sta ch_hits
@nb:
    cmp #TE_JEFE
    bne @nj
    inc suelto
    lda #40                 ; sin escuadrones
    sta wv_n
    lda #1                  ; queda "el jefe"
    sta en_vivos
@nj:
    cmp #TE_METEO
    bne @n
    lda #40
    sta wv_n
    lda #METEOROS
    sta en_vivos
    sta met_n
    lda #60
    sta met_t
@n: ; Dificultad por fases (tablas al final). La primera etapa de cada fase, la que
    ; sigue al jefe y al bonus, es algo más suave.
    lda en_stage
    lsr
    lsr
    cmp #5
    bcc @f
    lda #4
@f: sta fase
    tax
    lda f_mxd,x
    sta mxd
    lda f_fcd,x
    sta fcd
    lda f_azar,x
    sta fmask
    lda f_vel,x
    sta bspd
    lda f_iv,x
    sta atk_iv
    lda etapa_tipo
    cmp #TE_JEFE
    beq @r                  ; el jefe pone sus balas y su velocidad (jefe_ini)
    lda f_balas,x
    sta eb_max
    lda en_stage
    and #3
    bne @r
    dec mxd
    lda fcd
    clc
    adc #6
    sta fcd
    lda bspd
    sec
    sbc #6
    sta bspd
    lda atk_iv
    clc
    adc #10
    sta atk_iv
@r: rts
.endproc

; ------------------------------------------------------------------ frame
.proc en_frame
    inc frm
    lda pp_t
    beq @p0
    dec pp_t
@p0: jsr en_oleada
    lda etapa_tipo
    cmp #TE_METEO
    bne @nm
    jsr met_oleada
@nm: lda etapa_tipo
    cmp #TE_JEFE
    bne @nj
    jsr jefe_frame
@nj:
    ldx #0
@n: stx k
    lda e_st,x
    beq @sig
    cmp #ES_EXPL
    beq @ex
    cmp #ES_HOME
    beq @ho
    cmp #ES_BEAM
    beq @bm
    cmp #ES_ROCK
    beq @ro
    jsr en_vuela            ; ENTER y DIVE
    ldx k
    lda en_chal
    bne @sig
    lda e_st,x
    cmp #ES_DIVE
    beq @tira
    cmp #ES_ENTER           ; desde la fase 2 también disparan al entrar
    bne @sig
    lda fase
    cmp #2
    bcc @sig
    ldy #15
    cmp #4
    bcc @az
    ldy #7
@az: sty nx
    jsr rnd
    and nx
    bne @sig
@tira:
    jsr en_dispara
    jmp @sig
@ho: jsr en_casa
    jmp @sig
@ro: jsr roca_vuela
    jmp @sig
@bm: jsr en_rayo
    jmp @sig
@ex: inc e_tmr,x
    lda e_tmr,x
    cmp #24
    bcc @sig
    lda #ES_FREE
    sta e_st,x
@sig:
    ldx k
    inx
    cpx #NE
    bne @n
    jsr cap_frame
    jsr en_balas_jug
    jsr en_ataque
    jsr form_dispara
    jsr eb_frame
    ; ¿limpia la etapa? (sin enemigos y sin explosiones)
    lda en_chal
    beq @nc
    lda wv_n
    cmp #40
    bcc @r
    bcs @cv
@nc: lda en_vivos
    bne @r
@cv: jsr cuenta_vuelo
    bne @r
    lda st_tmr
    bne @c
    lda #120
    sta st_tmr
@c: dec st_tmr
    bne @r
    lda en_chal
    beq @n1
    lda #2
    bne @n2
@n1: lda #1
@n2: sta en_nuevo
    inc en_stage
    jsr en_cfg
    lda #50
    sta wv_tmr
    lda #90
    sta atk_tmr
@r: rts
.endproc

; -------------------------------------------------------- cola de oleada
; Cada entrada: nibble alto = fila, bajo = columna. 5 escuadrones de 8.
.proc en_oleada
    lda wv_n
    cmp #40
    bcs @fin
    lda wv_tmr
    beq @go
    dec wv_tmr
    ; entre escuadrones, si quedan pocos en vuelo se adelanta
    lda wv_n
    and #7
    bne @fin
    jsr cuenta_vuelo
    cmp #3
    bcs @fin
    lda #0
    sta wv_tmr
@fin:
    rts
@go:
    jsr libre2
    bcs @fin
    stx k
    ldy wv_n
    lda wv_cola,y
    pha
    and #$0F
    sta e_c,x
    pla
    lsr
    lsr
    lsr
    lsr
    sta e_r,x
    ; trayectoria = escuadrón; espejo = índice impar
    lda wv_n
    lsr
    lsr
    lsr
    sta t0                  ; escuadrón 0-4
    lda wv_n
    and #1
    sta e_mir,x
    ldy t0
    jsr arranca_entrada
    lda wv_n
    and #7
    bne @ns
    lda #FX_ENTRA
    jsr snd_play
@ns: inc wv_n
    lda wv_n
    and #7
    beq @gr                 ; fin de escuadrón: pausa larga
    and #1
    bne @fin                ; pareja: la espejada sale ya
    lda #9
    sta wv_tmr
    rts
@gr:
    lda #150
    sta wv_tmr
    rts
.endproc

; Cuenta naves en vuelo (ENTER, HOME, DIVE) -> A.
.proc cuenta_vuelo
    ldy #0
    ldx #NE-1
@l: lda e_st,x
    beq @n
    cmp #ES_EXPL
    beq @n
    iny
@n: dex
    bpl @l
    tya
    rts
.endproc

; Busca un registro libre -> X, C = 0; C = 1 si no hay.
.proc libre2                 ; deja siempre 2 registros para explosiones
    ldy #0
    ldx #NE-1
@c: lda e_st,x
    bne @n
    iny
@n: dex
    bpl @c
    cpy #3
    bcs libre
    sec
    rts
.endproc

.proc libre
    ldx #0
@l: lda e_st,x
    beq @ok
    inx
    cpx #NE
    bne @l
    sec
    rts
@ok: clc
    rts
.endproc

; X = nave con e_c/e_r/e_mir puestos, Y = trayectoria de entrada.
.proc arranca_entrada
    lda e_r,x
    tay
    lda row_tipo,y
    sta e_ty,x
    lda sq_ds,y
    sta e_ds,x
    lda sq_sp,y
    sta e_sp,x
    lda sq_hp,y
    sta e_hp,x
    lda en_chal
    beq @h1
    lda #1
    sta e_hp,x
@h1:
    ldy t0
    tya
    asl
    tay
    lda path_entradas,y
    sta pp
    lda path_entradas+1,y
    sta pp+1
    ldy #0
    lda (pp),y              ; x/2
    pha
    iny
    lda (pp),y              ; y
    sta t1
    iny
    lda (pp),y              ; ángulo inicial
    sta t2
    pla
    ldy e_mir,x
    beq @sin
    sta t3
    lda #152
    sec
    sbc t3                  ; x espejada
    pha
    lda #0
    sec
    sbc t2
    sta t2
    pla
@sin:
    ; x64 = b<<7
    lsr
    sta e_xh,x
    lda #0
    ror
    sta e_xl,x
    ; y64 = y<<6
    lda t1
    lsr
    lsr
    sta e_yh,x
    lda t1
    and #3
    lsr
    ror
    ror
    sta e_yl,x
    lda t2
    sta e_ah,x
    lda #0
    sta e_al,x
    sta e_seg,x
    sta e_fin,x
    sta e_tmr,x
    lda pp
    clc
    adc #3
    sta e_pl,x
    lda pp+1
    adc #0
    sta e_ph,x
    lda #ES_ENTER
    sta e_st,x
    rts
.endproc

; --------------------------------------------------- vuelo por trayectoria
.proc en_vuela
    ldx k
    lda e_pl,x
    sta pp
    lda e_ph,x
    sta pp+1
    lda e_seg,x
    bne @tiene
    ldy #0
    lda (pp),y
    bne @seg
    ; fin de trayectoria
    lda e_st,x
    cmp #ES_ENTER
    bne @ds
    lda en_chal
    bne @bn
    lda #ES_HOME            ; las entradas pasan a ocupar su casilla
    sta e_st,x
    rts
@bn: lda #ES_DIVE           ; etapa de bonus: sigue de largo y sale
    sta e_st,x
@ds: lda #1                 ; picada: sigue recto hasta salir
    sta e_fin,x
    lda #0
    sta e_trn,x
    jmp @tiene2
@seg:
    sta e_seg,x
    iny
    lda (pp),y
    cmp #$80
    beq @gu
    ldy e_mir,x
    beq @gu
    eor #$FF
    clc
    adc #1
@gu: sta e_trn,x
    ldy #2
    lda (pp),y
    sta e_spd,x
    lda pp
    clc
    adc #3
    sta e_pl,x
    lda pp+1
    adc #0
    sta e_ph,x
@tiene:
    dec e_seg,x
@tiene2:
    ; giro
    lda e_trn,x
    cmp #$80
    beq @apunta
    sta t0
    asl
    asl
    asl
    sta t1                  ; bajo de giro*8
    lda t0
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror                     ; alto: giro >> 5 con signo
    sta t2
    clc
    lda e_al,x
    adc t1
    sta e_al,x
    lda e_ah,x
    adc t2
    sta e_ah,x
    jmp @mueve
@apunta:
    jsr rumbo_jugador       ; A = rumbo hacia el jugador
    sec
    sbc e_ah,x
    sta t0                  ; diferencia con signo
    bmi @neg
    cmp #4
    bcc @ap
    lda #3
    bne @ap
@neg:
    cmp #$FD
    bcs @ap
    lda #$FD
@ap: clc
    adc e_ah,x
    sta e_ah,x
@mueve:
    jsr avanza
    lda e_ds,x              ; ...y en zigzag
    cmp #6
    bne @recto
    lda e_st,x
    cmp #ES_DIVE
    bne @recto
    lda frm
    and #16
    bne @izq
    clc
    lda e_xl,x
    adc #96                 ; 1,5 px
    sta e_xl,x
    bcc @recto
    inc e_xh,x
    bcs @recto
@izq:
    sec
    lda e_xl,x
    sbc #96
    sta e_xl,x
    bcs @recto
    dec e_xh,x
@recto:
    ; ¿se salió por abajo en picada?
    lda e_st,x
    cmp #ES_DIVE
    bne @fin
    lda e_fin,x
    beq @fin
    lda suelto
    beq @nc
    lda e_yh,x
    bmi @lib                ; salió por arriba
    jsr oculta
    bcc @fin
@lib:
    lda #ES_FREE
    sta e_st,x
    rts
@nc: jsr oculta
    bcc @fin
    jsr reaparece_arriba
@fin:
    rts
.endproc

; Avanza la nave k según rumbo y velocidad.
.proc avanza
    ldx k
    lda e_spd,x
    sta mvs
    lda e_ds,x
    cmp #6                  ; el aguijón pica un cuarto más rápido
    bne @v
    lda e_st,x
    cmp #ES_DIVE
    bne @v
    lda mvs
    lsr
    lsr
    clc
    adc mvs
    bcc @s
    lda #255
@s: sta mvs
@v: ldy e_ah,x
    lda sin_tab,y
    jsr mul_vel             ; dx
    clc
    lda e_xl,x
    adc mr
    sta e_xl,x
    lda e_xh,x
    adc mr+1
    sta e_xh,x
    lda e_ah,x
    clc
    adc #64
    tay
    lda sin_tab,y
    jsr mul_vel             ; dy
    clc
    lda e_yl,x
    adc mr
    sta e_yl,x
    lda e_yh,x
    adc mr+1
    sta e_yh,x
    rts
.endproc

; mr = (velocidad de la nave k * A) >> 6, con signo.
.proc mul_vel
    sta $C052               ; B = seno (con signo, extendido)
    bmi @n
    lda #0
    beq @h
@n: lda #$FF
@h: sta $C053
    lda mvs
    sta $C050
    lda #0
    sta $C051
    lda $C054
    sta mr
    lda $C055
    sta mr+1
    ldy #6
@s: lda mr+1
    cmp #$80
    ror mr+1
    ror mr
    dey
    bne @s
    rts
.endproc

; C = 1 si la nave k está fuera de la pantalla (por abajo o por los lados).
.proc oculta
    lda e_yh,x
    cmp #$3C                ; 240 px
    bcc @x
    cmp #$80
    bcs @x                  ; negativa: arriba, no cuenta como salida
    sec
    rts
@x: lda e_xh,x
    cmp #$50                ; 320 px
    bcc @no
    cmp #$C0
    bcs @no
    sec
    rts
@no: clc
    rts
.endproc

; La picada acabó fuera: reaparece arriba y vuelve a su casilla.
.proc reaparece_arriba
    ldx k
    jsr base_x              ; A = x de la casilla en píxeles
    lsr
    sta e_xh,x
    lda #0
    ror
    sta e_xl,x
    ror e_xh,x
    ror e_xl,x
    lda #0
    sta e_yl,x
    sta e_yh,x
    sta e_ah,x
    sta e_al,x
    lda #ES_HOME
    sta e_st,x
    rts
.endproc

; A = x en píxeles de la casilla (c,r) de la nave k, ya con la respiración.
.proc base_x
    lda e_c,x
    asl
    asl
    asl
    asl
    clc
    adc #80
    sec
    sbc form_dx
    rts
.endproc

; Pasa la nave k a su casilla suavemente y aterriza en tile.
.proc en_casa
    ldx k
    lda #0
    sta t3
    jsr base_x
    ; x64 objetivo = px << 6 -> (A>>2 : (A&3)<<6)
    sta t0
    lsr
    lsr
    sta t1                  ; alto
    lda t0
    and #3
    lsr
    ror
    ror
    sta t0                  ; bajo
    ; dx = objetivo - x
    sec
    lda t0
    sbc e_xl,x
    sta adx
    lda t1
    sbc e_xh,x
    sta adx+1
    jsr paso_casa           ; adx -> mr
    clc
    lda e_xl,x
    adc mr
    sta e_xl,x
    lda e_xh,x
    adc mr+1
    sta e_xh,x
    ; y objetivo = (48 + 16 r) << 6
    lda e_r,x
    asl
    asl
    asl
    asl
    clc
    adc #48
    sta t0
    lsr
    lsr
    sta t1
    lda t0
    and #3
    lsr
    ror
    ror
    sta t0
    sec
    lda t0
    sbc e_yl,x
    sta adx
    lda t1
    sbc e_yh,x
    sta adx+1
    jsr paso_casa
    clc
    lda e_yl,x
    adc mr
    sta e_yl,x
    lda e_yh,x
    adc mr+1
    sta e_yh,x
    ; gira hacia 0 por el camino corto, 6 unidades por frame
    lda e_ah,x
    beq @g
    cmp #128
    bcs @der
    sec
    sbc #6
    bcs @ok
    lda #0
    beq @ok
@der: clc
    adc #6
    bcc @ok
    lda #0
@ok: sta e_ah,x
    lda #1
    sta t3
@g: lda t3
    bne @fin
    jmp aterriza
@fin:
    rts
.endproc

; adx (con signo) -> mr = adx>>3 limitado a ±192, o ±1 si no llega a 8.
.proc paso_casa
    lda adx+1
    beq @p
    cmp #$FF
    beq @n
    bne @big
@p: lda adx
    bpl @sm
    bmi @big
@n: lda adx
    bmi @sm
@big:
    lda #1
    sta t3
@sm:
    lda adx
    sta mr
    lda adx+1
    sta mr+1
    ldy #3
@s: lda mr+1
    cmp #$80
    ror mr+1
    ror mr
    dey
    bne @s
    lda mr
    ora mr+1
    bne @lim
    lda adx
    ora adx+1
    beq @fin
    lda adx+1
    bmi @m1
    lda #1
    sta mr
    rts
@m1: lda #$FF
    sta mr
    sta mr+1
    rts
@lim:
    lda mr+1
    bmi @neg
    bne @max                ; >= 256
    lda mr
    cmp #193
    bcc @fin
@max: lda #192
    sta mr
    lda #0
    sta mr+1
    rts
@neg:
    cmp #$FF
    bne @min
    lda mr
    cmp #$41                ; -191 = $FF41
    bcs @fin
@min: lda #$40              ; -192 = $FF40
    sta mr
    lda #$FF
    sta mr+1
@fin:
    rts
.endproc

; La nave k llega: deja de ser sprite y pasa a ser tile.
.proc aterriza
    ldx k
    lda cap_st
    cmp #3
    bne @nc
    cpx cap_k
    bne @nc
    lda #2
    sta cap_st
    lda e_c,x
    sta cap_c
@nc:
    lda e_r,x
    tay
    lda rowbase,y
    clc
    adc e_c,x
    tay
    lda e_hp,x
    sta f_alive,y
    lda #ES_FREE
    sta e_st,x
    lda e_c,x
    pha
    lda e_r,x
    tay
    pla
    tax
    jmp form_cell
.endproc

; ------------------------------------------------------------- ataques
.proc en_ataque
    lda etapa_tipo
    bne @fin
    lda wv_n
    cmp #40
    bcc @fin                ; aún están entrando
    jsr cuenta_vuelo
    cmp mxd                 ; límite de naves en vuelo a la vez
    bcs @fin
    lda atk_tmr
    beq @go
    dec atk_tmr
@fin:
    rts
@go:
    lda fase                ; a veces, a propósito un comandante (para el rayo)
    beq @az
    lda cap_st
    ora dual
    bne @az
.ifndef FORCE_BEAM
    jsr rnd
    and #3
    bne @az
.endif
    jsr rnd
    and #3
    clc
    adc #3
    sta t0
    lda #0
    sta t1
    tay
    lda f_alive+3,y
    ldy t0
    lda f_alive,y
    beq @az
    jmp @sale
@az:
    ; elige casilla con enemigo
    ldy #12
@try:
    sty t3
    jsr rnd
    and #15
    cmp #10
    bcs @otra
    sta t0                  ; columna
    jsr rnd
    and #7
    cmp #5
    bcs @otra
    sta t1                  ; fila
    tay
    lda rowbase,y
    clc
    adc t0
    tay
    lda f_alive,y
    bne @sale
@otra:
    ldy t3
    dey
    bne @try
    lda #20
    sta atk_tmr
    rts
@sale:
    lda cap_st              ; el comandante que retiene la nave no se mueve
    cmp #2
    bne @ok2
    lda t1
    bne @ok2
    lda t0
    cmp cap_c
    bne @ok2
    lda #20
    sta atk_tmr
    rts
@ok2:
    jsr libre2
    bcs @fin
    stx k
    lda t0
    sta e_c,x
    lda t1
    sta e_r,x
    tay
    lda row_tipo,y
    sta e_ty,x
    lda sq_ds,y
    sta e_ds,x
    lda sq_sp,y
    sta e_sp,x
    ; hp actual y casilla vacía
    lda rowbase,y
    clc
    adc t0
    tay
    lda f_alive,y
    sta e_hp,x
    lda #0
    sta f_alive,y
    ; posición = casilla + respiración
    jsr base_x
    sta t2
    lsr
    lsr
    sta e_xh,x
    lda t2
    and #3
    lsr
    ror
    ror
    sta e_xl,x
    lda e_r,x
    asl
    asl
    asl
    asl
    clc
    adc #48
    sta t2
    lsr
    lsr
    sta e_yh,x
    lda t2
    and #3
    lsr
    ror
    ror
    sta e_yl,x
    lda #0
    sta e_ah,x
    sta e_al,x
    sta e_seg,x
    sta e_fin,x
    sta e_tmr,x
    ; trayectoria de ataque según el tipo; espejo según el lado
    lda e_ty,x
    asl
    sta t0
    jsr rnd
    and #1
    ora t0
    and #3
    asl
    tay
    lda path_ataques,y
    sta e_pl,x
    lda path_ataques+1,y
    sta e_ph,x
    jsr rnd
    and #1
    sta e_mir,x
    lda #ES_DIVE
    sta e_st,x
    lda e_ty,x              ; ¿rayo tractor? un comandante, a veces, sin nave retenida ni gemela
    cmp #2
    bne @pic
    lda cap_st
    ora dual
    bne @pic
    lda fase
    beq @pic
.ifndef FORCE_BEAM
    jsr rnd
    and #3
    bne @pic
.endif
    lda #ES_BEAM
    sta e_st,x
    lda #0
    sta e_seg,x
    sta e_tmr,x
    stx bm_k
@pic:
    lda #FX_PICADA
    jsr snd_play
    ldx k
    ; borra los tiles de la casilla
    lda e_c,x
    pha
    lda e_r,x
    tay
    pla
    tax
    jsr form_cell
    ; siguiente ataque
    lda atk_iv
    sta atk_tmr
    lda fase                ; desde la fase 2, a veces pican en pareja
    beq @solo
    jsr rnd
    and #3
    bne @solo
    lda #9
    sta atk_tmr
@solo:
    rts
.endproc

; --------------------------------------------------------- rumbo hacia el jugador
; A = rumbo (0 abajo, 64 derecha) de la nave k hacia el jugador.
.proc rumbo_jugador
    ldx k
    ; px de la nave: x64 >> 6 (9 bits)
    lda e_xl,x
    asl
    sta t0
    lda e_xh,x
    rol
    sta t1
    asl t0
    rol t1
    lda #0
    rol
    sta t2                  ; px bit 8
    ; dx = jugador - nave
    sec
    lda plx
    sbc t1
    sta adx
    lda plx+1
    sbc t2
    sta adx+1
    ; py de la nave: y64 >> 6
    lda e_yl,x
    asl
    sta t0
    lda e_yh,x
    rol
    asl t0
    rol
    sta t1                  ; py (8 bits)
    lda #196
    sec
    sbc t1
    sta ady
    lda #0
    sbc #0
    sta ady+1
    jmp aim
.endproc

; adx, ady (16 bits con signo) -> A = rumbo 0-255. Conserva X.
.proc aim
    stx t3
    ; |dx|
    lda adx+1
    sta t0                  ; signo x
    bpl @ax
    sec
    lda #0
    sbc adx
    sta adx
    lda #0
    sbc adx+1
    sta adx+1
@ax:
    lda ady+1
    sta t1                  ; signo y
    bpl @ay
    sec
    lda #0
    sbc ady
    sta ady
    lda #0
    sbc ady+1
    sta ady+1
@ay:
    ; escala a 8 bits
@sc: lda adx+1
    ora ady+1
    beq @ok
    lsr adx+1
    ror adx
    lsr ady+1
    ror ady
    jmp @sc
@ok:
    lda adx
    ora ady
    bne @d
    lda #0
    ldx t3
    rts
@d: lda adx
    cmp ady
    bcc @vert               ; |dx| < |dy|
    beq @vert
    ; horizontal: theta0 = 64 - atan(ay/ax)
    lda ady
    ldy adx
    jsr cociente
    tax
    lda #64
    sec
    sbc atan_tab,x
    jmp @q
@vert:
    lda adx
    ldy ady
    jsr cociente
    tax
    lda atan_tab,x
@q: sta t2                  ; theta0
    lda t0
    bmi @izq
    lda t1
    bmi @dar
    lda t2                  ; derecha-abajo
    jmp @f
@dar:
    lda #128                ; derecha-arriba
    sec
    sbc t2
    jmp @f
@izq:
    lda t1
    bmi @iar
    lda #0                  ; izquierda-abajo
    sec
    sbc t2
    jmp @f
@iar:
    lda #128
    clc
    adc t2
@f: ldx t3
    rts
.endproc

; A = numerador (0-255), Y = denominador (1-255): A = (num*64)/den, máx. 64.
.proc cociente
    sta c0
    lda #0
    sta c1
    ldx #6
@s: asl c0
    rol c1
    dex
    bne @s
    lda c0
    sta $C050
    lda c1
    sta $C051
    sty $C052
    lda #0
    sta $C053
    sta $C05C               ; división sin signo
    lda $C058
    pha
    lda #1
    sta $C05C               ; de nuevo con signo
    pla
    cmp #65
    bcc @r
    lda #64
@r: rts
.endproc

; ------------------------------------------------------------ disparos enemigos
EBN = 8                     ; 4 en juego normal; 8 con jefe (usa los sprites del rayo)
.bss
eb_max: .res 1
eb_on:  .res EBN
eb_xl:  .res EBN
eb_xh:  .res EBN
eb_yl:  .res EBN
eb_yh:  .res EBN
eb_vxl: .res EBN
eb_vxh: .res EBN
eb_vyl: .res EBN
eb_vyh: .res EBN
.code

; Una nave en picada dispara a veces, apuntando al jugador.
.proc en_dispara
    ldx k
    lda e_tmr,x
    beq @p
    dec e_tmr,x
    rts
@p: lda e_yh,x
    cmp #$08                ; y > 32
    bcc @fin
    cmp #$32                ; y < 200
    bcs @fin
    jsr rnd
    and fmask               ; más probabilidad cuanto más avanzada la etapa
    bne @fin
    ; hueco de disparo
    ldy eb_max
@h: lda eb_on,y
    beq @pon
    dey
    bpl @h
@fin:
    rts
@pon:
    lda fcd
    sta e_tmr,x
    ; posición = centro de la nave
    clc
    lda e_xl,x
    adc #<(8*64)
    sta eb_xl,y
    lda e_xh,x
    adc #>(8*64)
    sta eb_xh,y
    clc
    lda e_yl,x
    adc #<(8*64)
    sta eb_yl,y
    lda e_yh,x
    adc #>(8*64)
    sta eb_yh,y
    sty t3
    jsr rumbo_jugador       ; conserva X
    sta bt_c
    ldy t3
    stx t2
    jsr eb_dir
    lda #FX_EDISP
    jsr snd_play
    ldx k
    ldy e_ds,x
    lda extra,y             ; la flota 2 dispara doble y la coraza en abanico
    sta nx
    lda bt_c
    sta ang0
@mas:
    lda nx
    beq @r
    ldy eb_max
@h2: lda eb_on,y
    beq @dos
    dey
    bpl @h2
    bmi @r
@dos:
    ldx t3
    lda eb_xl,x
    sta eb_xl,y
    lda eb_xh,x
    sta eb_xh,y
    lda eb_yl,x
    sta eb_yl,y
    lda eb_yh,x
    sta eb_yh,y
    ldx nx
    dec nx
    lda ang0
    clc
    adc abre_d-1,x
    sta bt_c
    jsr eb_dir
    jmp @mas
@r: ldx t2
    rts
.endproc

; Desde la fase 3, la formación completa también dispara de vez en cuando: la nave
; más baja de una columna al azar, hacia abajo.
.proc form_dispara
    lda etapa_tipo
    bne @r
    lda fase
    cmp #3
    bcc @r
    lda wv_n
    cmp #40
    bcc @r
    lda fd_t
    beq @go
    dec fd_t
@r: rts
@go:
    jsr rnd
    and #31
    ldy fase
    cpy #4
    bcs @rap
    adc #50
@rap:
    adc #45
    sta fd_t
    jsr rnd
    and #15
    cmp #10
    bcc @col
    sbc #10
@col:
    sta t2                  ; columna
    ldy #4
@f: lda rowbase,y
    clc
    adc t2
    tax
    lda f_alive,x
    bne @hay
    dey
    bpl @f
    rts
@hay:
    tya
    asl
    asl
    asl
    asl
    clc
    adc #48+14
    tay                     ; y
    lda t2
    asl
    asl
    asl
    asl
    clc
    adc #88
    sec
    sbc form_dx
    ldx #0
    jsr bala_pos
    jsr rnd
    and #15
    sec
    sbc #8
    jmp bala_nueva
.endproc

; Bala Y con rumbo bt_c: velocidad bspd. Conserva Y.
.proc eb_dir
    sty bt_k
    lda bspd
    sta mvs
    ldy bt_c
    lda sin_tab,y
    jsr mul_vel
    ldy bt_k
    lda mr
    sta eb_vxl,y
    lda mr+1
    sta eb_vxh,y
    lda bt_c
    clc
    adc #64
    tay
    lda sin_tab,y
    jsr mul_vel
    ldy bt_k
    lda mr
    sta eb_vyl,y
    lda mr+1
    sta eb_vyh,y
    lda #1
    sta eb_on,y
    rts
.endproc

; (A = x bajo, X = x alto, Y = y en píxeles) -> pos_t / tgy
.proc bala_pos
    sta pos_t
    stx pos_t+1
    sty tgy
    rts
.endproc

; Bala enemiga con rumbo A desde la posición guardada con bala_pos.
.proc bala_nueva
    sta bt_c
    ldy eb_max
@h: lda eb_on,y
    beq @p
    dey
    bpl @h
    rts
@p: lda pos_t+1             ; x64 = píxel << 6
    lsr
    sta t0
    lda pos_t
    ror
    sta t1
    lsr t0
    ror t1
    lda pos_t
    and #3
    lsr
    ror
    ror
    sta eb_xl,y
    lda t1
    sta eb_xh,y
    lda tgy
    lsr
    lsr
    sta eb_yh,y
    lda tgy
    and #3
    lsr
    ror
    ror
    sta eb_yl,y
    jsr eb_dir
    lda #FX_EDISP
    jmp snd_play
.endproc

; (A = dx bajo, X = dx alto, Y = dy > 0) -> A = rumbo.
.proc apunta_px
    sta adx
    stx adx+1
    sty ady
    lda #0
    sta ady+1
    jmp aim
.endproc

; Quita todas las balas enemigas (al cambiar de etapa no deben quedar congeladas).
.proc eb_limpia
    lda #0
    ldx #EBN-1
@l: sta eb_on,x
    dex
    bpl @l
    rts
.endproc

.proc eb_frame
    ldx #EBN-1
@l: lda eb_on,x
    beq @n
    clc
    lda eb_xl,x
    adc eb_vxl,x
    sta eb_xl,x
    lda eb_xh,x
    adc eb_vxh,x
    sta eb_xh,x
    clc
    lda eb_yl,x
    adc eb_vyl,x
    sta eb_yl,x
    lda eb_yh,x
    adc eb_vyh,x
    sta eb_yh,x
    ; fuera de pantalla: x >= 320 o y >= 240 (las negativas son enormes)
    lda eb_xh,x
    cmp #$50
    bcs @off
    lda eb_yh,x
    cmp #$3C
    bcs @off
@n: dex
    bpl @l
    rts
@off:
    lda #0
    sta eb_on,x
    jmp @n
.endproc

; (A = bajo, Y = alto en 1/64 px) -> t1 = píxel (8 bits bajos), A = bit 8. Conserva X.
.proc x64px
    sta t0
    tya
    asl t0
    rol
    asl t0
    rol
    sta t1
    lda #0
    rol
    rts
.endproc

; ---- Piloto automático de la demo -----------------------------------------------------
; C = 1 si el punto (t1 = x bajo, t2 = bit 8) está a 20 px o más del centro de la nave;
; si no, C = 0 y A = distancia con signo.
.proc dx_cerca
    sec
    lda t1
    sbc bc_l
    sta t3
    lda t2
    sbc bc_h
    beq @p
    cmp #$FF
    bne @lejos
    lda t3
    cmp #$EC                ; hasta -20
    bcc @lejos
    clc
    rts
@p: lda t3
    cmp #20
    bcs @lejos
    clc
    rts
@lejos:
    sec
    rts
.endproc

; Devuelve en A los bits J_LEFT / J_RIGHT y J_FIRE que pulsaría un jugador razonable:
; esquiva balas y naves que bajan y, si no hay peligro, se coloca bajo una columna viva.
.proc en_bot
    clc
    lda plx
    adc #8
    sta bc_l
    lda plx+1
    adc #0
    sta bc_h
    ldx #EBN-1
@b: lda eb_on,x
    beq @nb
    lda eb_yl,x
    ldy eb_yh,x
    jsr x64px
    lda t1
    cmp #110
    bcc @nb
    cmp #205
    bcs @nb
    lda eb_xl,x
    ldy eb_xh,x
    jsr x64px
    sta t2
    jsr dx_cerca
    bcc @amen
@nb: dex
    bpl @b
    ldx #NE-1
@n: lda e_st,x
    cmp #ES_DIVE
    beq @c
    cmp #ES_ROCK
    beq @c
    cmp #ES_ENTER
    bne @nn
@c: lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    cmp #120
    bcc @nn
    cmp #215
    bcs @nn
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta t2
    jsr dx_cerca
    bcc @amen
@nn: dex
    bpl @n
    jmp @busca
@amen:                      ; A = distancia con signo: se huye hacia el otro lado
    bmi @der
    lda #J_LEFT
    bne @gd
@der:
    lda #J_RIGHT
@gd: sta bd_r
    cmp #J_LEFT             ; sin empujar contra una pared
    bne @mr
    lda plx+1
    bne @sal
    lda plx
    cmp #24
    bcs @sal
    lda #J_RIGHT
    sta bd_r
    bne @sal
@mr: lda plx+1
    beq @sal
    lda plx
    cmp #12
    bcc @sal
    lda #J_LEFT
    sta bd_r
@sal:
    lda bd_r
    ora #J_FIRE
    rts
@busca:
    lda frm                 ; columna de partida: cambia cada 32 frames
    lsr
    lsr
    lsr
    lsr
    lsr
    and #7
    clc
    adc #1
    sta bt_c
    lda #10
    sta bt_k
@col:
    lda bt_c
    clc
    adc #40
    tax
    ldy #5
@fil: lda f_alive,x
    bne @viva
    txa
    sec
    sbc #10
    tax
    dey
    bne @fil
    inc bt_c
    lda bt_c
    cmp #10
    bcc @s
    lda #0
    sta bt_c
@s: dec bt_k
    bne @col
    lda #152                ; nada vivo en la formación: al centro
    bne @obj
@viva:
    lda bt_c
    asl
    asl
    asl
    asl
    clc
    adc #80
    clc
    adc form_dx
@obj:
    sta bt_o
    lda plx+1
    bne @izq
    lda bt_o
    sec
    sbc plx
    bcc @menor
    cmp #4
    bcc @quieto
    lda #J_RIGHT
    bne @salida
@menor:
    lda plx
    sec
    sbc bt_o
    cmp #4
    bcc @quieto
@izq:
    lda #J_LEFT
    bne @salida
@quieto:
    lda #0
@salida:
    ora #J_FIRE
    rts
.endproc

; ¿Algo hiere al jugador? C = 1 si sí. El jugador ocupa (plx, PLAYER_Y) 16x16.
.proc hit_player
    lda #14
    ldx #12
    ldy dual
    beq @w
    lda #30
    ldx #28
@w: sta pw_b
    stx pw_s
    lda #PLAYER_Y+2         ; ventana normal
    sta pw_bv
    lda #12
    sta pw_bh
    sta pw_ed
    lda #$F4
    sta pw_en
    lda plx
    sta pxe
    lda plx+1
    sta pxe+1
    lda esc_t
    beq @nesc
    lda #46                 ; con la barrera la zona es la burbuja entera
    sta pw_b
    lda #60
    sta pw_s
    lda #PLAYER_Y-12
    sta pw_bv
    lda #36
    sta pw_bh
    lda #28
    sta pw_ed
    lda #$E4
    sta pw_en
    sec
    lda plx
    sbc #16
    sta pxe
    lda plx+1
    sbc #0
    sta pxe+1
@nesc:
    lda #0
    sta hit_kind
    lda bm_on               ; ¿el rayo tractor la agarra?
    beq @sb
    lda cap_st
    ora dual
    ora esc_t               ; la barrera también frena el rayo
    bne @sb
    clc
    lda plx
    adc #8
    sta t0
    lda plx+1
    adc #0
    sta t2
    sec
    lda t0
    sbc bm_cx
    sta t0
    lda t2
    sbc bm_cx+1
    beq @p1
    cmp #$FF
    bne @sb
    lda t0
    cmp #$EC                ; -20
    bcc @sb
    bcs @cap
@p1:
    lda t0
    cmp #20
    bcs @sb
@cap:
    lda #1
    sta hit_kind
    sta cap_st
    lda #0
    sta cap_t
    lda bm_k
    sta cap_k
    lda plx
    sta cp_x
    lda plx+1
    sta cp_x+1
    lda #PLAYER_Y
    sta cp_y
    lda #FX_CAPTURA
    jsr snd_play
    sec
    rts
@sb:
.ifdef GODMODE
    clc
    rts
.endif
    ldx #EBN-1
@b: lda eb_on,x
    beq @nb
    lda eb_xl,x
    ldy eb_xh,x
    jsr x64px
    sta t2
    sec
    lda t1
    sbc pxe
    sta t3
    lda t2
    sbc pxe+1
    bne @nb
    lda t3
    cmp #2
    bcc @nb
    cmp pw_b
    bcs @nb
    lda eb_yl,x
    ldy eb_yh,x
    jsr x64px
    lda t1
    sec
    sbc pw_bv
    cmp pw_bh
    bcs @nb
    lda #0
    sta eb_on,x
    jmp @gol
@nb: dex
    bpl @b
    ldx #NE-1
@s: lda e_st,x
    cmp #ES_DIVE
    beq @c
    cmp #ES_ROCK
    beq @c
    cmp #ES_ENTER
    bne @ns
@c: lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta t2
    sec
    lda t1
    sbc pxe
    sta t3
    lda t2
    sbc pxe+1
    beq @pos
    cmp #$FF
    bne @ns
    lda t3
    cmp #$F4                ; -12
    bcc @ns
    bcs @y
@pos:
    lda t3
    cmp pw_s
    bcs @ns
@y: lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sec
    sbc #PLAYER_Y
    cmp pw_ed
    bcc @hit
    cmp pw_en
    bcc @ns
@hit:
    stx k
    jsr explota_nave
    jsr menos_vivo
    jmp @gol
@ns: dex
    bpl @s
    clc
    rts
@gol:                       ; impacto: con barrera se absorbe sin daño
    lda esc_t
    bne @abs
    sec
    rts
@abs:
    lda #FX_CLIC
    jsr snd_play
    clc
    rts
.endproc

; ------------------------------------------------ disparos del jugador
.proc en_balas_jug
    ldx #NB-1
@b: lda b_on,x
    bne @a
    jmp @nx
@a: stx t3
    ; punto de impacto: centro-arriba de la bala
    lda b_xl,x
    clc
    adc #4
    sta t0                  ; x px (bajo)
    lda b_xh,x
    adc #0
    sta t1                  ; x px (alto)
    lda b_y,x
    sta t2
    stx t3
    ldy etapa_tipo
    cpy #TE_JEFE
    bne @cont
    tay                     ; ¿da en el jefe?
    lda t1
    pha
    ldx t0
    pla
    jsr jefe_bala
    ldx t3
    bcc @nj
    lda #0
    sta b_on,x
    jmp @sig
@nj:
    jmp @vuelo
@cont:
    jmp @cont2
@vj: jmp @vuelo
@cont2:
    ; ¿en la banda de formación (y 48-127)?
    lda t2
    cmp #48
    bcc @vj
    cmp #128
    bcs @vj
    sec
    sbc #48
    lsr
    lsr
    lsr
    lsr
    sta t2                  ; fila 0-4
    ; columna: (x + dx_form - 80) >> 4
    lda form_dx
    bmi @ng
    clc
    adc t0
    sta t0
    lda t1
    adc #0
    jmp @sd
@ng:
    eor #$FF
    clc
    adc #1
    sta mvs
    lda t0
    sec
    sbc mvs
    sta t0
    lda t1
    sbc #0
@sd: sta t1
    bne @vj              ; fuera de la formación (x >= 256 o negativa)
    lda t0
    sec
    sbc #80
    bcc @vj
    lsr
    lsr
    lsr
    lsr
    cmp #10
    bcs @vj
    sta t0                  ; columna
    ldy t2
    lda rowbase,y
    clc
    adc t0
    tay
    lda f_alive,y
    beq @vj
    ; impacto en la formación
    lda f_alive,y
    sec
    sbc #1
    sta f_alive,y
    lda t3
    tax
    lda #0
    sta b_on,x
    lda f_alive,y
    bne @dano
    ; destruido: puntos y explosión
    ldy t2
    lda row_tipo,y
    tax
    jsr score_ev
    ldy t2
    lda row_tipo,y
    jsr popup_form
    jsr baja_casilla
    jsr rescata_casilla
    ldx t0
    ldy t2
    jsr form_cell
    ldx t0
    ldy t2
    jsr explota_casilla
    jsr menos_vivo
    jmp @sig
@dano:
    ldx t0
    ldy t2
    jsr form_cell           ; comandante dañado: cambia de color
    lda #FX_GOLPE
    jsr snd_play
    jmp @sig
@vuelo:
    ; contra naves en vuelo
    ldx #NE-1
@v: lda e_st,x
    cmp #ES_ENTER
    beq @q
    cmp #ES_BEAM
    beq @q
    cmp #ES_DIVE
    beq @q
    cmp #ES_ROCK
    beq @q
    cmp #ES_HOME
    bne @nvj
    jmp @q
@nvj: jmp @nv
@q: stx k
    ; |bala - nave| < 12 en x, < 12 en y (centros)
    lda e_xl,x
    sta t0
    lda e_xh,x
    asl t0
    rol
    asl t0
    rol
    sta t1                  ; px nave (bajo)
    lda #0
    rol
    sta t2                  ; alto
    ldy t3
    lda b_xl,y
    sec
    sbc t1
    sta t0
    lda b_xh,y
    sbc t2
    beq @p1
    cmp #$FF
    bne @nvj
    lda t0
    cmp #$F8                ; -8
    bcc @nvj
    jmp @yy
@p1: lda t0
    cmp #14
    bcs @nvj
@yy:
    lda e_yl,x
    sta t0
    lda e_yh,x
    asl t0
    rol
    asl t0
    rol
    sta t1                  ; py nave
    ldy t3
    lda b_y,y
    sec
    sbc t1
    cmp #16
    bcc @tocado
    cmp #$F8
    bcc @nvj
@tocado:
    ldy t3
    lda #0
    sta b_on,y
    dec e_hp,x
    bne @sig                ; comandante: aguanta un golpe más
    lda e_ty,x
    clc
    adc #3
    ldy en_chal
    beq @pv
    lda #3
    inc ch_hits
@pv: pha
    tax
    jsr score_ev
    ldx k
    pla
    jsr popup_nave
    ldx k
    jsr rescata_nave
    ldx k
    jsr baja_nave
    ldx k
    jsr explota_nave
    jsr menos_vivo
    jmp @sig
@nv: dex
    bmi @sig
    jmp @v
@sig:
    ldx t3
@nx: dex
    bpl @loop
    rts
@loop:
    jmp @b
.endproc

; Un enemigo menos (con jefe no: la etapa sólo acaba al destruirlo).
.proc menos_vivo
    lda etapa_tipo
    cmp #TE_JEFE
    beq @r
    dec en_vivos
@r: rts
.endproc

; Posible cápsula donde estaba la casilla (t0 columna, t2 fila).
.proc baja_casilla
    lda t2
    asl
    asl
    asl
    asl
    clc
    adc #48
    tay
    lda t0
    asl
    asl
    asl
    asl
    clc
    adc #80
    sec
    sbc form_dx
    ldx #0
    jmp pw_baja
.endproc

; Posible cápsula donde estaba la nave X.
.proc baja_nave
    lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sta pos_t
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    tax
    lda t1
    ldy pos_t
    jmp pw_baja
.endproc

; --------------------------------------------------------------- asteroides
.proc met_oleada
    lda met_n
    beq @r
    dec met_t
    bne @r
    lda #22
    sta met_t
    jsr libre2
    bcs @r
    dec met_n
    jsr rnd                 ; x = 16..270
    sta t0
    jsr rnd
    and #1
    beq @x
    lda t0
    and #15
    sta t0
    lda #1
@x: sta t1                  ; x = t1:t0
    lda t1                  ; x64 = x << 6
    lsr
    sta t2
    lda t0
    ror
    sta t3
    lsr t2
    ror t3
    lda t0
    and #3
    lsr
    ror
    ror
    sta e_xl,x
    lda t3
    sta e_xh,x
    lda #0
    sta e_yl,x
    lda #8                  ; y = 32
    sta e_yh,x
    jsr rnd                 ; rumbo: hacia abajo, algo torcido
    and #31
    sec
    sbc #16
    sta e_ah,x
    jsr rnd
    and #31
    clc
    adc #34
    sta e_spd,x
    lda #ES_ROCK
    sta e_st,x
    lda #0
    sta e_ty,x
    sta e_tmr,x
    lda #2
    sta e_hp,x
@r: rts
.endproc

.proc roca_vuela
    jsr avanza
    lda e_st,x
    jsr oculta
    bcc @r
    lda #ES_FREE
    sta e_st,x
    jsr menos_vivo
@r: rts
.endproc

; ------------------------------------------------------------------- jefe
; Explosión en (A = x bajo, X = x alto, Y = y).
.proc explota_px
    jsr bala_pos
    jsr libre
    bcc @ok
    rts
@ok:
    lda #ES_EXPL
    sta e_st,x
    lda #0
    sta e_tmr,x
    jsr pon_pos
    lda #FX_BOOM
    jmp snd_play
.endproc

; Nave X en la posición guardada con bala_pos.
.proc pon_pos
    lda pos_t+1
    lsr
    sta t0
    lda pos_t
    ror
    sta t1
    lsr t0
    ror t1
    lda t1
    sta e_xh,x
    lda pos_t
    and #3
    lsr
    ror
    ror
    sta e_xl,x
    lda tgy
    lsr
    lsr
    sta e_yh,x
    lda tgy
    and #3
    lsr
    ror
    ror
    sta e_yl,x
    rts
.endproc

; Un escolta que sale de (A = x bajo, X = x alto, Y = y) y pica.
.proc secuaz
    jsr bala_pos
    jsr libre2
    bcc @ok
    rts
@ok:
    stx k
    jsr pon_pos
    lda sq_ds+1
    sta e_ds,x
    lda sq_sp+1
    sta e_sp,x
    lda #1
    sta e_ty,x
    sta e_hp,x
    lda #0
    sta e_ah,x
    sta e_al,x
    sta e_seg,x
    sta e_fin,x
    sta e_tmr,x
    jsr rnd
    and #1
    sta e_mir,x
    lda path_ataques+2
    sta e_pl,x
    lda path_ataques+3
    sta e_ph,x
    lda #ES_DIVE
    sta e_st,x
    lda #FX_PICADA
    jmp snd_play
.endproc

; ------------------------------------------------------------------- bomba
; Destruye todo lo que vuela, limpia las balas y quita un golpe a toda la formación.
.proc en_bomba
    jsr eb_limpia
    lda #0
    sta bm_on
    ldx #NE-1
@v: stx bm_i
    lda e_st,x
    beq @s
    cmp #ES_EXPL
    beq @s
    stx k
    jsr rescata_nave
    ldx bm_i
    lda #ES_EXPL
    sta e_st,x
    lda #0
    sta e_tmr,x
    jsr menos_vivo
@s: ldx bm_i
    dex
    bpl @v
    lda #4
    sta bm_f
@f: lda #9
    sta bm_c
@c: ldy bm_f
    lda rowbase,y
    clc
    adc bm_c
    tay
    lda f_alive,y
    beq @n
    sec
    sbc #1
    sta f_alive,y
    bne @pinta
    lda bm_c
    sta t0
    lda bm_f
    sta t2
    jsr rescata_casilla
    ldx bm_c
    ldy bm_f
    jsr form_cell
    ldx bm_c
    ldy bm_f
    jsr explota_casilla
    jsr menos_vivo
    jmp @n
@pinta:
    ldx bm_c
    ldy bm_f
    jsr form_cell
@n: dec bm_c
    bpl @c
    dec bm_f
    bpl @f
    lda #FX_BOOM
    jsr snd_play
    lda #$00
    ldy #$20                ; 2000 puntos
    jmp score_add
.endproc

; Convierte la nave k en explosión.
.proc explota_nave
    lda #FX_BOOM
    jsr snd_play
    ldx k
    lda #ES_EXPL
    sta e_st,x
    lda #0
    sta e_tmr,x
    rts
.endproc

; Explosión sobre la casilla (X = columna, Y = fila) en un registro libre.
.proc explota_casilla
    stx t0
    sty t1
    lda #FX_BOOM
    jsr snd_play
    jsr libre
    bcc @ok
    ldx #NE-1               ; sin hueco: se reutiliza una explosión más antigua
@st: lda e_st,x
    cmp #ES_EXPL
    beq @ok
    dex
    bpl @st
    rts
@ok:
    lda #ES_EXPL
    sta e_st,x
    lda #0
    sta e_tmr,x
    sta e_xl,x
    sta e_yl,x
    lda t0
    asl
    asl
    asl
    asl
    clc
    adc #80
    sec
    sbc form_dx
    sta t2
    lsr
    lsr
    sta e_xh,x
    lda t2
    and #3
    lsr
    ror
    ror
    sta e_xl,x
    lda t1
    asl
    asl
    asl
    asl
    clc
    adc #48
    sta t2
    lsr
    lsr
    sta e_yh,x
    lda t2
    and #3
    lsr
    ror
    ror
    sta e_yl,x
@fin:
    rts
.endproc


; ----------------------------------------------------------- rayo tractor
; Comandante con rayo: baja hasta y=148 siguiendo al jugador, emite el rayo y,
; si pilla la nave del jugador, se la lleva; si no, vuelve a su casilla.
.proc en_rayo
    ldx k
    lda e_seg,x
    beq @f0
    jmp @f1
@f0:
    clc                     ; fase 0: baja 1,8 px/frame
    lda e_yl,x
    adc #115
    sta e_yl,x
    lda e_yh,x
    adc #0
    sta e_yh,x
    lda e_xl,x              ; y se centra sobre el jugador, 1 px/frame
    ldy e_xh,x
    jsr x64px
    sta t2
    sec
    lda plx
    sbc t1
    sta t3
    lda plx+1
    sbc t2
    sta t2
    bmi @izq
    bne @der
    lda t3
    cmp #2
    bcc @y
@der:
    clc
    lda e_xl,x
    adc #64
    sta e_xl,x
    lda e_xh,x
    adc #0
    sta e_xh,x
    jmp @y
@izq:
    cmp #$FF
    bne @mi
    lda t3
    cmp #$FE
    bcs @y
@mi:
    sec
    lda e_xl,x
    sbc #64
    sta e_xl,x
    lda e_xh,x
    sbc #0
    sta e_xh,x
@y: lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    cmp #148
    bcc @r
    lda #1
    sta e_seg,x
    sta bm_on
    lda #0
    sta e_tmr,x
    stx bm_k
    lda #FX_RAYO
    jsr snd_play
@r: rts
@f1:
    lda e_xl,x              ; fase 1: el rayo está encendido
    ldy e_xh,x
    jsr x64px
    sta t2
    lda t1
    clc
    adc #8
    sta bm_cx
    lda t2
    adc #0
    sta bm_cx+1
    lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sta bm_y
    inc e_tmr,x
    lda e_tmr,x
    and #31
    bne @c1
    lda #FX_RAYO
    jsr snd_play
@c1:
    lda cap_st
    cmp #1
    bne @nocap
    lda cap_t
    cmp #110
    bcc @r
    lda #3                  ; se la lleva
    sta cap_st
    stx cap_k
    bne @sale
@nocap:
    lda cap_st
    bne @r
    lda e_tmr,x
    cmp #180
    bcc @r
@sale:
    lda #0
    sta bm_on
    lda #ES_HOME
    sta e_st,x
    rts
.endproc

; Mueve cp (nave capturada) hacia (tgx, tgy) a A píxeles/frame. C = 1 si llegó.
.proc mueve_cap
    sta t3
    lda #0
    sta t2                  ; ejes que ya llegaron
    sec
    lda tgx
    sbc cp_x
    sta t0
    lda tgx+1
    sbc cp_x+1
    sta t1
    bmi @xn
    bne @xa
    lda t0
    cmp t3
    bcs @xa
    jmp @xs
@xa:
    clc
    lda cp_x
    adc t3
    sta cp_x
    lda cp_x+1
    adc #0
    sta cp_x+1
    jmp @y
@xn:
    lda t1
    cmp #$FF
    bne @xr
    lda t0
    clc
    adc t3
    bcs @xs                 ; |dif| <= velocidad: llega
@xr:
    sec
    lda cp_x
    sbc t3
    sta cp_x
    lda cp_x+1
    sbc #0
    sta cp_x+1
    jmp @y
@xs:
    lda tgx
    sta cp_x
    lda tgx+1
    sta cp_x+1
    inc t2
@y: lda cp_y
    cmp tgy
    beq @ys
    bcc @yd                 ; cp_y < tgy: baja
    sec
    sbc tgy
    cmp t3
    bcc @ys
    lda cp_y
    sec
    sbc t3
    sta cp_y
    jmp @f
@yd:
    lda tgy
    sec
    sbc cp_y
    cmp t3
    bcc @ys
    lda cp_y
    clc
    adc t3
    sta cp_y
    jmp @f
@ys:
    lda tgy
    sta cp_y
    inc t2
@f: lda t2
    cmp #2
    rts
.endproc

; Animación de la nave capturada / rescatada.
.proc cap_frame
    lda cap_st
    beq @r
    cmp #1
    beq @ab
    cmp #4
    beq @rs
@r: rts
@ab:
    inc cap_t               ; sube hacia el comandante que la rapta
    ldx cap_k
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta tgx+1
    lda t1
    sta tgx
    lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sec
    sbc #16
    sta tgy
    lda #2
    jmp mueve_cap
@rs:
    lda plx                 ; la rescatada baja hasta el jugador
    sta tgx
    lda plx+1
    sta tgx+1
    lda #PLAYER_Y
    sta tgy
    lda #3
    jsr mueve_cap
    bcc @r
    lda #1
    sta dual
    lda #0
    sta cap_st
    lda #FX_BONUS
    jmp snd_play
.endproc

; Empieza el rescate desde la posición (cp_x, cp_y).
.proc rescate
    lda #4
    sta cap_st
    lda #0
    sta bm_on
    lda #FX_BONUS
    jmp snd_play
.endproc

; X = nave k que muere: si era la que llevaba o raptaba, la capturada se libera.
.proc rescata_nave
    lda cap_st
    beq @r
    cmp #2
    bcs @c3
    cpx cap_k               ; 1: raptando
    bne @r
    beq @go
@c3:
    cmp #3
    bne @r
    cpx cap_k
    bne @r
@go:
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta cp_x+1
    lda t1
    sta cp_x
    lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sec
    sbc #16
    sta cp_y
    ldx k
    jmp rescate
@r: rts
.endproc

; Muere el comandante de la casilla (t0 columna, t2 fila): si retenía la nave, se libera.
.proc rescata_casilla
    lda cap_st
    cmp #2
    bne @r
    lda t2
    bne @r
    lda t0
    cmp cap_c
    bne @r
    asl
    asl
    asl
    asl
    clc
    adc #80
    sec
    sbc form_dx
    sta cp_x
    lda #0
    sta cp_x+1
    lda #32
    sta cp_y
    jmp rescate
@r: rts
.endproc

; Oculta los sprites 4-7.
.proc cap_draw_hide
    ldx #20
@l: lda #SPR_OFF
    sta OAM_SHADOW+1,x
    txa
    clc
    adc #5
    tax
    cpx #40
    bne @l
    rts
.endproc

.proc cap_draw
    lda cap_st
    bne @on
    rts
@on:
    cmp #2
    beq @fm
    cmp #3
    beq @ll
    lda cp_x                ; 1 y 4: posición propia
    sta sx
    lda cp_x+1
    sta sx+1
    lda cp_y
    sta sy
    jmp @fl
@fm:                        ; retenida en su casilla, encima del comandante
    lda cap_c
    asl
    asl
    asl
    asl
    clc
    adc #80
    sec
    sbc form_dx
    sta sx
    lda #0
    sta sx+1
    lda #32
    sta sy
    jmp @fl
@ll:                        ; llevada: sigue al comandante
    ldx cap_k
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta sx+1
    lda t1
    sta sx
    lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sec
    sbc #16
    sta sy
@fl:
    lda #S_JUG
    sta st
    lda cap_st
    cmp #4
    bne @rojo
    lda #SP_PAL0
    bne @g
@rojo:
    lda #SP_PAL1
@g: sta sf
    lda cap_st              ; girando mientras sube o baja
    cmp #1
    beq @gira
    cmp #4
    bne @d
@gira:
    lda frm
    and #$0C
    asl
    asl
    asl
    asl
    ora sf
    sta sf
@d: ldx #20
    jmp spr16
.endproc

; Rayo tractor: sprites 40-43, un bloque de 32x32 al doble de tamaño.
.proc beam_draw
    lda bm_on
    bne @on
    lda etapa_tipo
    cmp #TE_JEFE            ; con jefe llevan balas
    bne @no
    rts
@no:
    lda #0
    lda #0
    sta bq
@h: lda bq
    clc
    adc #40
    tay
    lda x5,y
    tay
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
    inc bq
    lda bq
    cmp #4
    bne @h
    rts
@on:
    lda bm_cx
    sec
    sbc #16
    sta t0
    lda bm_cx+1
    sbc #0
    sta t3
    lda frm
    lsr
    lsr
    and #1
    asl
    asl
    clc
    adc #S_RAYO
    sta t2
    lda #0
    sta bq
@q: lda bq
    clc
    adc #40
    tay
    lda x5,y
    tay
    lda bq
    and #1
    asl
    asl
    asl
    asl
    clc
    adc t0
    sta OAM_SHADOW,y
    lda t3
    adc #0
    tax
    lda #SP_PAL2|SCALE2X
    cpx #0
    beq @f
    ora #SPR_X8
@f: sta OAM_SHADOW+3,y
    lda bq
    and #2
    asl
    asl
    asl
    clc
    adc bm_y
    clc
    adc #16
    sta OAM_SHADOW+1,y
    lda bq
    clc
    adc t2
    sta OAM_SHADOW+2,y
    lda #0
    sta OAM_SHADOW+4,y
    inc bq
    lda bq
    cmp #4
    bne @q
    rts
.endproc

; ------------------------------------------------------------ puntos flotantes
; Evento 0-5 -> dígitos de la puntuación en pop_d (3 por evento; $FF = vacío).
; popup_form: A = evento; casilla (t0 columna, t2 fila).
.proc popup_form
    pha
    lda t0
    asl
    asl
    asl
    asl
    clc
    adc #80+4
    sec
    sbc form_dx
    sta pp_x
    lda #0
    sta pp_x+1
    lda t2
    asl
    asl
    asl
    asl
    clc
    adc #48
    sta pp_y
    pla
    jmp popup
.endproc

; popup_nave: A = evento; X = nave k.
.proc popup_nave
    pha
    lda e_xl,x
    ldy e_xh,x
    jsr x64px
    sta pp_x+1
    lda t1
    clc
    adc #4
    sta pp_x
    bcc @y
    inc pp_x+1
@y: lda e_yl,x
    ldy e_yh,x
    jsr x64px
    lda t1
    sta pp_y
    pla
.endproc
.proc popup
    sta t1
    asl
    clc
    adc t1
    tax
    lda pop_d,x
    sta pp_d
    lda pop_d+1,x
    sta pp_d+1
    lda pop_d+2,x
    sta pp_d+2
    lda #50
    sta pp_t
    rts
.endproc

; Se dibujan en los sprites 40-42; suben despacio y parpadean al final.
.proc popup_draw
    lda cap_st
    ora dual
    beq @libre
    rts
@libre:
    jsr fx_activo           ; la explosión grande de la nave usa estos mismos sprites
    beq @pl
    rts
@pl:
    ldx #2
@l: stx t2
    lda x5+4,x
    tay
    lda pp_t
    beq @off
    cmp #14
    bcs @ver
    and #2
    beq @off
@ver:
    lda pp_d,x
    cmp #$FF
    beq @off
    clc
    adc #S_DIG
    sta OAM_SHADOW+2,y
    ; x = pp_x - 12 + 8*d (centrado en 3 cifras)
    txa
    asl
    asl
    asl
    clc
    adc pp_x
    sta t0
    lda pp_x+1
    adc #0
    sta t3
    lda t0
    sec
    sbc #12
    sta OAM_SHADOW,y
    lda t3
    sbc #0
    sta t3
    ; y sube: pp_y - (50-pp_t)/2
    lda #50
    sec
    sbc pp_t
    lsr
    sta t0
    lda pp_y
    sec
    sbc t0
    sec
    sbc #4
    cmp #240
    bcs @off
    sta OAM_SHADOW+1,y
    lda #SP_PAL6
    ldx t3
    beq @f
    ora #SPR_X8
@f: sta OAM_SHADOW+3,y
    lda #0
    sta OAM_SHADOW+4,y
    jmp @n
@off:
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
@n: ldx t2
    dex
    bpl @l
    rts
.endproc

; ------------------------------------------------------------------- dibujo
.proc en_draw
    ldx #0
@n: stx k
    lda e_st,x
    bne @v
    lda e_vis,x
    bne @ap
    jmp @sig
@ap: jsr apaga
    ldx k
    lda #0
    sta e_vis,x
    jmp @sig
@v: lda #1
    sta e_vis,x
    ; px
    lda e_xl,x
    sta t0
    lda e_xh,x
    asl t0
    rol
    asl t0
    rol
    sta sx
    lda #0
    rol
    sta sx+1
    lda e_yl,x
    sta t0
    lda e_yh,x
    asl t0
    rol
    asl t0
    rol
    sta sy
    ; fuera de pantalla
    lda e_yh,x
    cmp #$3C
    bcc @y
    lda #255
    sta sy
@y: lda e_xh,x
    cmp #$50
    bcc @t
    lda #255
    sta sy
@t: lda e_st,x
    cmp #ES_EXPL
    bne @nave
    lda e_tmr,x
    lsr
    lsr
    asl
    asl
    clc
    adc #S_EXP
    sta st
    lda #SP_PAL7
    sta sf
    jmp @dib
@nave:
    cmp #ES_ROCK
    bne @nr
    txa                     ; gira: 4 cuadros, desfasados por nave
    asl
    asl
    asl
    clc
    adc frm
    lsr
    lsr
    lsr
    and #3
    tay
    lda roca_t,y
    sta st
    lda #SP_PAL6
    sta sf
    jmp @dib
@nr:
    ; orientación: (ángulo + 8) >> 4
    lda e_ah,x
    clc
    adc #8
    lsr
    lsr
    lsr
    lsr
    tay
    lda dir_k,y
    asl
    asl
    sta t1                  ; k*4
    lda dir_fl,y
    sta t2                  ; espejos
    ; aleteo: 2 cuadros
    lda frm
    lsr
    lsr
    lsr
    lsr
    and #1
    sta t3
    lda t1
    lsr
    lsr
    tay                     ; orientación
    lda e_ds,x
    jsr nv_pat
    ldy t3
    beq @pat
    clc
    adc #4
@pat:
    sta st
    ldx k
    ; paleta
    lda e_sp,x
    ldy e_ty,x
    cpy #2
    bne @pf
    lda #SP_PAL3            ; comandante: dañado cambia de color
    ldy e_hp,x
    cpy #2
    beq @pf
    lda #SP_PAL4
@pf: ora t2
    sta sf
@dib:
    ldx k
    lda oam_nave,x
    tax
    jsr spr16
@sig:
    ldx k
    inx
    cpx #NE
    beq @f
    jmp @n
@f: jsr popup_draw
    jsr cap_draw
    jsr beam_draw
    jmp eb_draw
.endproc

.proc apaga
    lda oam_nave,x
    tax
    ldy #4
@l: lda #SPR_OFF
    sta OAM_SHADOW+1,x
    txa
    clc
    adc #5
    tax
    dey
    bne @l
    rts
.endproc

;  Balas enemigas: sprites 44-47.
.proc eb_draw
    ldx #EBN-1
@l: cpx #4
    bcc @m
    lda etapa_tipo          ; sin jefe, los sprites 40-43 son del rayo
    cmp #TE_JEFE
    beq @m
    jmp @r
@m: ldy eb_oam,x
    lda eb_on,x
    beq @off
    lda eb_xl,x
    sty t2                  ; (x64px no toca Y: se guarda por si acaso)
    ldy eb_xh,x
    jsr x64px
    sta t3                  ; bit 8
    lda t1
    sec
    sbc #4
    ldy t2
    sta OAM_SHADOW,y
    lda t3
    sbc #0
    sta t3
    lda eb_yl,x
    ldy eb_yh,x
    jsr x64px
    lda t1
    sec
    sbc #4
    ldy t2
    sta OAM_SHADOW+1,y
    lda frm
    lsr
    lsr
    and #1
    clc
    adc #S_EBALA
    sta OAM_SHADOW+2,y
    lda #SP_PAL5
    ldy t3
    beq @f
    ora #SPR_X8
@f: ldy t2
    sta OAM_SHADOW+3,y
    jmp @r
@off:
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
@r: dex
    bpl @l
    rts
.endproc

.rodata
; por fase: naves atacando, frames entre disparos de una nave, máscara de azar del
; disparo, velocidad de bala, frames entre picadas y balas en pantalla - 1
f_mxd:    .byte  3,  4,  4,  5,  6
f_fcd:    .byte 36, 28, 22, 18, 16
f_azar:   .byte  7,  7,  3,  3,  3
f_vel:    .byte 80, 92,100,112,124
f_iv:     .byte 80, 62, 52, 42, 32
f_balas:  .byte  2,  3,  3,  3,  3
pop_d:    .byte $FF,5,0, $FF,8,0, 1,5,0, 1,0,0, 1,6,0, 4,0,0
row_tipo: .byte 2, 1, 1, 0, 0
; balas de más por nave, y cuánto se abre cada una
extra:    .byte 0, 0, 0, 1, 1, 1, 0, 2
abre_d:   .byte 20, 236
rowbase:  .byte 0, 10, 20, 30, 40
eb_oam:   .byte 220, 225, 230, 235, 200, 205, 210, 215
; índice de OAM del primer sprite de cada nave: 5 * (12 + 4k)
oam_nave: .byte 60, 80, 100, 120, 140, 160
tipos_etapa: .byte TE_NORM, TE_NORM, TE_JEFE, TE_BONUS, TE_NORM, TE_METEO, TE_JEFE, TE_BONUS
roca_t:   .byte S_ROCA, 186, 246, 250
; orden de entrada (fila<<4 | columna); cada escuadrón son 8
wv_cola:
    ; 1: comandantes y escoltas de los flancos, por parejas espejadas
    .byte $03,$06, $04,$05, $11,$18, $12,$17
    ; 2: escoltas
    .byte $13,$16, $14,$15, $23,$26, $24,$25
    ; 3: escoltas y interceptores
    .byte $21,$28, $22,$27, $33,$36, $34,$35
    ; 4: interceptores
    .byte $30,$39, $31,$38, $32,$37, $44,$45
    ; 5: interceptores
    .byte $40,$49, $41,$48, $42,$47, $43,$46
.include "paths.inc"
