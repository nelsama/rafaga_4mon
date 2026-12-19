; Vídeo de Ráfaga: arranque, patrones, paletas, tablas de scroll por línea,
; texto y utilidades de la VRAM. La OAM se escribe directamente en la sombra
; ($D900) y se confirma con OAM_COMMIT: nunca hay sprites a medio mover.
.include "hardware.s"
.include "gfx.inc"
.export vid_init, vid_sync, rnd, put_txt, ls_y, ls_x, vram_addr, oam_clear
.export x5, pal_set
.exportzp rng, ls_a, ls_n, ls_vl, ls_vh, tp, pt_pal
.zeropage
tp:     .res 2
ar:     .res 1
hb:     .res 1
rng:    .res 2
ls_a:   .res 1
ls_n:   .res 1
ls_vl:  .res 1
ls_vh:  .res 1
pt_pal: .res 1
pt_hi:  .res 1
pt_lo:  .res 1
.code

; Espera el comienzo del siguiente VBLANK.
.proc vid_sync
@f: bit VID_STATUS
    bmi @f
@i: bit VID_STATUS
    bpl @i
    rts
.endproc

; Generador xorshift de 16 bits. Devuelve A = byte alto (aleatorio).
.proc rnd
    lda rng
    asl
    rol rng+1
    bcc @a
    eor #$2D
@a: sta rng
    lda rng+1
    lsr
    eor rng+1
    sta rng+1
    lda rng
    eor rng+1
    rts
.endproc

; Escribe la entrada de la tabla ls: ls_a = primera línea, ls_n = cuántas
; (0 = 256), ls_vl/ls_vh = valor de 11 bits.
.proc ls_y
    lda ls_n
    sta LS_COUNT
    lda ls_a
    sta LS_LINE
    lda ls_vl
    sta LS_LO
    lda ls_vh
    and #7
    ora #$80
    sta LS_HI
    rts
.endproc

.proc ls_x
    lda ls_n
    sta LS_COUNT
    lda ls_a
    sta LS_LINE
    lda ls_vl
    sta LS_LO
    lda ls_vh
    and #7
    sta LS_HI
    rts
.endproc

; X = columna, Y = fila, A = área ($00 mapa, $40 atributos): fija la dirección.
.proc vram_addr
    sta ar
    tya
    lsr
    lsr
    ora ar
    sta VID_ADDR_HI
    tya
    and #3
    lsr
    ror
    ror
    stx pt_lo
    ora pt_lo
    sta VID_ADDR_LO
    rts
.endproc

; Texto terminado en 0 en (tp). X = columna, Y = fila, A = paleta (0-7).
.proc put_txt
    sta pt_pal
    stx pt_lo
    sty pt_hi
    lda #AREA_MAP
    jsr vram_addr
    ldy #0
@c: lda (tp),y
    beq @a
    sta VID_INC
    iny
    bne @c
@a: sty hb                  ; largo
    ldx pt_lo
    ldy pt_hi
    lda #AREA_ATTR
    jsr vram_addr
    ldx hb
    beq @f
@p: lda pt_pal
    sta VID_INC
    dex
    bne @p
@f: rts
.endproc

; A = entrada, X = byte bajo, Y = byte alto.
.proc pal_set
    sta VID_PAL_PTR
    stx VID_PAL_LO
    sty VID_PAL_HI
    rts
.endproc

; Sube la tabla de patrones (tp): A = área base ($80 fondo, $C8 sprite).
.proc up_pats
    sta ar
@n: ldy #0
    lda (tp),y
    cmp #$FF
    beq @f
    asl
    asl
    asl
    asl
    ora ar
    sta hb
    iny
    lda (tp),y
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
    ora hb
    sta VID_ADDR_HI
    ldy #2
    ldx #16
@b: lda (tp),y
    sta VID_INC
    iny
    dex
    bne @b
    lda tp
    clc
    adc #18
    sta tp
    bcc @n
    inc tp+1
    bne @n
@f: rts
.endproc

; Rellena n celdas (A = valor) desde la dirección ya fijada: X = páginas (256).
.proc fill_pages
@p: ldy #0
@b: sta VID_INC
    iny
    bne @b
    dex
    bne @p
    rts
.endproc

; Apaga los 48 sprites de la sombra y lo confirma.
.proc oam_clear
    ldx #0
@l: lda #0
    sta OAM_SHADOW,x        ; X
    lda #SPR_OFF
    sta OAM_SHADOW+1,x      ; Y
    lda #0
    sta OAM_SHADOW+2,x
    sta OAM_SHADOW+3,x
    sta OAM_SHADOW+4,x
    txa
    clc
    adc #5
    tax
    cpx #NSPR*5
    bne @l
    sta OAM_COMMIT
    rts
.endproc

.proc vid_init
@r: lda VID_STATUS
    and #ST_READY
    beq @r
    lda #3
    sta VID_FONT
    sta VID_SETUP
@b: lda VID_SETUP_ST
    and #$01
    bne @b
@s: lda VID_STATUS
    and #ST_READY
    beq @s
    lda #1
    sta VID_STEP
    ; paletas
    lda #<pal_tab
    sta tp
    lda #>pal_tab
    sta tp+1
@p: ldy #0
    lda (tp),y
    cmp #$FF
    beq @pat
    sta VID_PAL_PTR
    iny
    lda (tp),y
    sta VID_PAL_LO
    iny
    lda (tp),y
    sta VID_PAL_HI
    lda tp
    clc
    adc #3
    sta tp
    bcc @p
    inc tp+1
    bne @p
@pat:
    lda #<bg_tab
    sta tp
    lda #>bg_tab
    sta tp+1
    lda #AREA_BG0
    jsr up_pats
    lda #<spr_tab
    sta tp
    lda #>spr_tab
    sta tp+1
    lda #AREA_SPR
    jsr up_pats
    ; mapa y atributos vacíos
    lda #0
    sta VID_ADDR_LO
    sta VID_ADDR_HI
    lda #T_VACIO
    ldx #8
    jsr fill_pages
    lda #0
    sta VID_ADDR_LO
    lda #AREA_ATTR
    sta VID_ADDR_HI
    lda #0
    ldx #8
    jsr fill_pages
    ; sin bandas: manda la tabla por línea
    lda #$FF
    sta VID_LINE0
    sta VID_LINE1
    lda #0
    sta VID_SX_LO
    sta VID_SX_HI
    sta VID_SY_LO
    sta VID_SY_HI
    lda #3
    sta LS_CTRL
    lda #$A7
    sta rng
    lda #$3C
    sta rng+1
    jsr oam_clear
    rts
.endproc

; Tabla de n*5 (índice de OAM de cada sprite).
.rodata
x5:
.repeat NSPR, I
    .byte I*5
.endrepeat
pal_tab: GFX_PAL
bg_tab:  GFX_BG
spr_tab: GFX_SPR
