; Puntuación (BCD de 3 bytes) y marcador.
.include "hardware.s"
.import put_txt
.importzp tp
.import esc_n
.export esc_hud
.export hud_init, score_add, score_ev, sc, hi, hud_draw
.zeropage
sc:  .res 3                 ; puntos, BCD: bajo, medio, alto
hi:  .res 3
.bss
buf: .res 8
.code
.proc hud_init
    lda #0
    sta sc
    sta sc+1
    sta sc+2
    lda #<t_1up
    sta tp
    lda #>t_1up
    sta tp+1
    lda #7
    ldx #2
    ldy #1
    jsr put_txt
    lda #<t_hi
    sta tp
    lda #>t_hi
    sta tp+1
    lda #7
    ldx #15
    ldy #1
    jsr put_txt
    lda #<t_esc
    sta tp
    lda #>t_esc
    sta tp+1
    lda #7
    ldx #30
    ldy #1
    jsr put_txt
    jsr esc_hud
    jmp hud_draw
.endproc

; Número de cargas de barrera en el marcador.
.proc esc_hud
    lda esc_n
    clc
    adc #'0'
    sta buf
    lda #0
    sta buf+1
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #0
    ldx #37
    ldy #1
    jmp put_txt
.endproc

; Redibuja la puntuación y el récord.
.proc hud_draw
    ldx #2
    ldy #2
    lda sc+2
    sta v2
    lda sc+1
    sta v1
    lda sc
    sta v0
    jsr cifras
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #0
    ldx #2
    ldy #2
    jsr put_txt
    lda hi+2
    sta v2
    lda hi+1
    sta v1
    lda hi
    sta v0
    jsr cifras
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #0
    ldx #17
    ldy #2
    jmp put_txt
.endproc
.proc cifras                ; v2:v1:v0 BCD -> buf (6 ASCII y 0)
    lda v2
    lsr
    lsr
    lsr
    lsr
    ora #'0'
    sta buf
    lda v2
    and #$0F
    ora #'0'
    sta buf+1
    lda v1
    lsr
    lsr
    lsr
    lsr
    ora #'0'
    sta buf+2
    lda v1
    and #$0F
    ora #'0'
    sta buf+3
    lda v0
    lsr
    lsr
    lsr
    lsr
    ora #'0'
    sta buf+4
    lda v0
    and #$0F
    ora #'0'
    sta buf+5
    lda #0
    sta buf+6
    rts
.endproc

; Suma el evento X de la tabla de puntos.
.proc score_ev
    lda pts_lo,x
    ldy pts_hi,x
.endproc
; A = BCD bajo, Y = BCD alto (centenas y millares)
.proc score_add
    sed
    clc
    adc sc
    sta sc
    tya
    adc sc+1
    sta sc+1
    lda sc+2
    adc #0
    sta sc+2
    cld
    ; ¿récord?
    lda sc+2
    cmp hi+2
    bcc @n
    bne @s
    lda sc+1
    cmp hi+1
    bcc @n
    bne @s
    lda sc
    cmp hi
    bcc @n
@s: lda sc
    sta hi
    lda sc+1
    sta hi+1
    lda sc+2
    sta hi+2
@n: jmp hud_draw
.endproc

.zeropage
v0: .res 1
v1: .res 1
v2: .res 1
.rodata
t_esc: .byte "SHIELD",0
t_1up: .byte "1UP",0
t_hi:  .byte "HIGH SCORE",0
; eventos: 0 interceptor/escolta/comandante en formación, 3-5 en picada
pts_lo: .byte $50,$80,$50, $00,$60,$00
pts_hi: .byte $00,$00,$01, $01,$01,$04
