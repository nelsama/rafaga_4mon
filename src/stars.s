; Campo de estrellas: filas 16-31 del mapa (128 líneas, se repiten). La tabla
; de scroll por línea elige, para cada línea de pantalla, qué línea del mapa
; ve: las franjas de juego recorren las estrellas a distinta velocidad
; (paralaje por profundidad) y las franjas fijas (HUD y formación) ven las
; filas 0-15, que no se mueven.
.include "hardware.s"
.include "gfx.inc"
.import rnd, ls_y, ls_x, vram_addr
NFS = 44
.importzp ls_a, ls_n, ls_vl, ls_vh
.import f_alive
.export band_limpia, fs_frame
.exportzp band_on
.export band_stars, star_tile, stars_init, stars_frame, ls_init, stars_llena
.exportzp st_modo, st_vel, st_tbase, st_tmask
.exportzp warp
.zeropage
band_on: .res 1             ; 1 = las estrellas de la banda de la formación caen
bf_m:    .res 1
fz:      .res 1
fz2:     .res 1
fz3:     .res 1
fz4:     .res 1
fzi:     .res 1
fzc:     .res 1
fzr:     .res 1
modo:    .res 1
warp: .res 1                ; 0 normal, 1-3: velocidad x2, x4, x8
st_modo:  .res 1            ; 0 = cuatro franjas; 1 = abajo hay decorado (tres franjas, periodo 64)
st_vel:   .res 1            ; 0 mitad, 1 normal, 2 doble
st_tbase: .res 1            ; patrones de estrella: base y máscara
st_tmask: .res 1
per:      .res 1            ; periodo de las filas de estrellas (128 o 64)
ba:   .res 1
bn:   .res 1
bs:   .res 1
bt:   .res 1
n1:   .res 1
spl:  .res 1
sph:  .res 1
.bss
fs_c: .res NFS
fs_y: .res NFS
fs_f: .res NFS
fs_sl: .res NFS
fs_sh: .res NFS
fs_p: .res NFS
s_lo: .res 4
s_hi: .res 4
.code

; A = tile de fondo: casi siempre vacío, a veces una estrella tenue.
.proc star_tile
    jsr rnd
    and #7
    beq @e
    lda #T_VACIO
    rts
@e: jsr rnd
    and #15
    clc
    adc #T_ESTR
    rts
.endproc

; Rellena las filas 6-15 (la banda de la formación, que no se mueve de línea).
; band_stars: estrellas tenues fijas (título, textos). band_limpia: vacía y activa las que caen.
.proc band_stars
    lda #0
    sta band_on
    sta bf_m
    jmp band_fill
.endproc

.proc band_limpia
    lda #1
    sta bf_m
    jsr band_fill
    lda #1
    sta band_on
    ldx #NFS-1
@i: jsr fs_nueva
    jsr rnd
    and #127
    cmp #80
    bcc @y
    and #63
@y: sta fs_y,x
    dex
    bpl @i
    rts
.endproc

.proc band_fill
    lda #$80
    sta VID_ADDR_LO
    lda #AREA_MAP | $01     ; fila 6 = desplazamiento $0180
    sta VID_ADDR_HI
    ldx #3                  ; 640 casillas = 2*256 + 128
@p: ldy #0
@t: cpx #1
    bne @g
    cpy #128
    beq @a
@g: lda bf_m
    beq @s
    lda #T_VACIO
    bne @w
@s: jsr star_tile
@w: sta VID_INC
    iny
    bne @t
    dex
    bne @p
@a: lda #$80
    sta VID_ADDR_LO
    lda #AREA_ATTR | $01
    sta VID_ADDR_HI
    ldx #3
@q: ldy #0
@u: cpx #1
    bne @h
    cpy #128
    beq @r
@h: lda #3
    sta VID_INC
    iny
    bne @u
    dex
    bne @q
@r: rts
.endproc

; Estrella nueva en el hueco X: arriba de la banda, columna y velocidad al azar.
.proc fs_nueva
    jsr rnd
    and #31
    sta fs_c,x
    jsr rnd
    and #7
    clc
    adc fs_c,x
    sta fs_c,x
    lda #0
    sta fs_y,x
    sta fs_f,x
    jsr rnd
    and #3
    tay
    lda fs_vl,y
    sta fs_sl,x
    lda fs_vh,y
    sta fs_sh,x
    lda fs_pa,y
    sta fs_p,x
    rts
.endproc

; C = 1 si en la casilla (A = columna, Y = fila) no hay una nave de la formación.
.proc fs_libre
    cmp #10
    bcc @si
    cmp #30
    bcs @si
    sec
    sbc #10
    lsr
    sta fz
    tya
    sec
    sbc #6
    lsr
    tay
    lda fs_fila,y
    clc
    adc fz
    tay
    lda f_alive,y
    beq @si
    clc
    rts
@si: sec
    rts
.endproc

; Pone (draw) o quita la estrella X de la casilla de su posición actual / anterior.
; fz2 = y de píxel a usar.
.proc fs_pon
    lda fz2
    lsr
    lsr
    lsr
    clc
    adc #6
    tay
    sty fzr
    lda fs_c,x
    jsr fs_libre
    bcc @r
    lda fs_c,x
    sta fzc
    ldx fzc
    ldy fzr
    lda #AREA_MAP
    jsr vram_addr
    ldx fzi
    lda modo
    beq @q
    lda fz2                 ; dibujar: tile según la altura dentro de la casilla
    and #7
    clc
    adc #T_CAE
    bne @w
@q: lda #T_VACIO
@w: sta VID_INC
    ldx fzc
    ldy fzr
    lda #AREA_ATTR
    jsr vram_addr
    ldx fzi
    lda modo
    beq @a0
    lda fs_p,x
    bne @a1
@a0: lda #0
@a1: sta VID_INC
@r: ldx fzi
    rts
.endproc

.proc fs_frame
    lda band_on
    bne @on
    rts
@on:
    ldx #NFS-1
@l: stx fzi
    lda fs_y,x
    sta fz3                 ; y anterior
    lda fs_f,x
    clc
    adc fs_sl,x
    sta fs_f,x
    lda fs_y,x
    adc fs_sh,x
    sta fs_y,x
    cmp fz3
    beq @n                  ; sigue en el mismo píxel
    cmp #80
    bcs @cae                ; salió por abajo
    lda fz3
    lsr
    lsr
    lsr
    sta fz4
    lda fs_y,x
    lsr
    lsr
    lsr
    cmp fz4
    beq @mis                ; misma casilla: sólo cambia el tile
    lda #0                  ; casilla nueva: quita la anterior
    sta modo
    lda fz3
    sta fz2
    jsr fs_pon
@mis:
    lda #1
    sta modo
    lda fs_y,x
    sta fz2
    jsr fs_pon
    jmp @n
@cae:
    lda #0
    sta modo
    lda fz3
    sta fz2
    jsr fs_pon
    jsr fs_nueva
    lda #1
    sta modo
    lda #0
    sta fz2
    jsr fs_pon
@n: ldx fzi
    dex
    bpl @l
    rts
.endproc

.proc stars_init
    lda #0
    sta warp
    sta st_modo
    ldx #3
@z: sta s_lo,x
    sta s_hi,x
    dex
    bpl @z
    lda #1
    sta st_vel
    lda #T_ESTR
    sta st_tbase
    lda #15
    sta st_tmask
    ldx #4
    jmp stars_llena
.endproc

; X = páginas de 256 casillas desde la fila 16 (4 = filas 16-31, 2 = 16-23).
.proc stars_llena
    stx bn
    lda #0
    sta VID_ADDR_LO
    lda #AREA_MAP | $04     ; fila 16
    sta VID_ADDR_HI
    ldx bn
@pg: ldy #0
@t: jsr rnd
    and #3
    beq @e
    lda #T_VACIO
    bne @w
@e: jsr rnd
    and st_tmask
    clc
    adc st_tbase
@w: sta VID_INC
    iny
    bne @t
    dex
    bne @pg
    lda #0
    sta VID_ADDR_LO
    lda #AREA_ATTR | $04
    sta VID_ADDR_HI
    ldx bn
@pg2: ldy #0
@a: jsr rnd
    and #1
    beq @p3
    lda #6
    bne @w2
@p3: lda #3
@w2: sta VID_INC
    iny
    bne @a
    dex
    bne @pg2
    rts
.endproc

; Tablas por línea: todo a cero y las franjas fijas apuntando a su mapa.
.proc ls_init
    lda #0
    sta ls_vl
    sta ls_vh
    sta ls_a
    lda #240
    sta ls_n
    jsr ls_x
    jsr ls_y                ; Y = 0: líneas 0-31 y 48-127 ven las filas 0-15
    lda #216
    sta ls_a
    lda #16
    sta ls_n
    lda #72                 ; 216 + 72 = 288 = línea 32 del mapa (filas 4-5)
    sta ls_vl
    jsr ls_y
    lda #232
    sta ls_a
    lda #8
    sta ls_n
    lda #48                 ; 232 + 48 = 280 = línea 24 (fila 3, vacía)
    sta ls_vl
    jsr ls_y
    rts
.endproc

; Mueve las cuatro franjas y las escribe. Debe ir al empezar el VBLANK.
.proc stars_frame
    lda #128
    ldx #3
    ldy st_modo
    beq @m
    lda #64
    ldx #2
@m: sta per
@b: lda spd_lo,x
    sta spl
    lda spd_hi,x
    sta sph
    lda st_vel
    cmp #1
    beq @vn
    bcs @vd
    lsr sph
    ror spl
    jmp @vn
@vd: asl spl
    rol sph
@vn: ldy warp
    beq @n
@w: asl spl
    rol sph
    dey
    bne @w
@n: clc
    lda s_lo,x
    adc spl
    sta s_lo,x
    lda s_hi,x
    adc sph
    sta s_hi,x
    lda per
    sec
    sbc #1
    sta sph                 ; máscara
    lda s_hi,x
    and sph
    sta s_hi,x
    lda #0                  ; las estrellas bajan: el desplazamiento resta
    sec
    sbc s_hi,x
    and sph
    sta bs
    lda band_a,x
    sta ba
    lda band_n,x
    sta bn
    lda st_modo
    beq @nm
    lda deco_a,x
    sta ba
    lda deco_n,x
    sta bn
@nm:
    stx bt
    jsr band
    ldx bt
    dex
    bpl @b
    rts
.endproc

; ba = primera línea, bn = cuántas, bs = desplazamiento 0-127.
.proc band
    lda ba
    clc
    adc bs
    ldx per
    dex
    stx spl
    and spl
    sta spl                 ; t
    lda per
    sec
    sbc spl
    sta n1                  ; líneas hasta la costura
    lda #128
    clc
    adc spl
    sec
    sbc ba
    sta ls_vl
    lda #0
    sta ls_vh
    lda ba
    sta ls_a
    lda n1
    cmp bn
    bcs @solo
    sta ls_n
    jsr ls_y
    lda ba
    clc
    adc n1
    sta ls_a
    lda #128
    sec
    sbc ls_a
    sta ls_vl
    lda bn
    sec
    sbc n1
    sta ls_n
    jmp ls_y
@solo:
    lda bn
    sta ls_n
    jmp ls_y
.endproc

.rodata
band_a: .byte 32, 128, 160, 192
band_n: .byte 16,  32,  32,  24
deco_a: .byte 32, 128, 140         ; con decorado: sólo hasta la línea 151
deco_n: .byte 16,  12,  12
; velocidades 8.8 en píxeles por frame: 0,18 / 0,45 / 0,80 / 1,30
spd_lo: .byte 46, 115, 205, 77
spd_hi: .byte 0, 0, 0, 1

.rodata
fs_fila: .byte 0,10,20,30,40
; clases de estrella: lenta y tenue, media, rápida y cálida, media cálida
fs_vl: .byte 46, 115, 0, 90
fs_vh: .byte 0, 0, 1, 0
fs_pa: .byte 3, 3, 6, 6
