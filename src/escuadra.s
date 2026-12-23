; Escuadras: qué nave va en cada fila de la formación y con qué colores. La fila
; 0 es la de los comandantes; las otras cuatro se reparten dos paletas, así que
; con tres o cuatro naves distintas algunas comparten color.
;   0 interceptor  1 escolta  2 comandante A  3 zángano  4 manta  5 araña
;   6 aguijón      7 coraza
.include "hardware.s"
.include "gfx.inc"
.export escuadra, escuadra_etapa, sq_ds, sq_bg, sq_sp, sq_hp
.import en_stage, nv_flush, nv_form, nv_color

.bss
sq_ds:  .res 5              ; nave de cada fila
sq_bg:  .res 5              ; su paleta de fondo
sq_sp:  .res 5              ; y de sprite
sq_hp:  .res 5              ; golpes que aguanta
reg:    .res 1
.code

; La escuadra de la etapa en_stage.
.proc escuadra_etapa
    lda en_stage
    lsr
    lsr
    cmp #4
    bcc escuadra            ; etapas 1-16: una por fase
    bne @mas
    lda en_stage            ; 17-20: tres naves mezcladas
    and #3
    clc
    adc #4
    bne escuadra
@mas:
    clc                     ; 21 en adelante: cuatro, y cambian de una fase a otra
    adc en_stage
    and #3
    clc
    adc #8
.endproc                    ; sigue en escuadra

; A = escuadra (0-11).
.proc escuadra
    sta reg
    asl
    sta sq_ds               ; (de paso) A*2
    asl
    asl                     ; A*8
    clc
    adc sq_ds
    adc reg                 ; A*11
    tax
    ldy #0
@n: lda tabla,x
    sta sq_ds,y
    inx
    iny
    cpy #5
    bne @n
    stx reg
    ldy #0                  ; golpes: 2 el comandante y la coraza
@h: lda #1
    cpy #0
    beq @dos
    lda sq_ds,y
    cmp #7
    beq @dos
    lda #1
    bne @p
@dos:
    lda #2
@p: sta sq_hp,y
    iny
    cpy #5
    bne @h
    ldx reg
    lda #4                  ; fila 0: paleta del comandante
    sta sq_bg
    lda #SP_PAL3
    sta sq_sp
    ldy #1
@b: lda tabla,x
    sta sq_bg,y             ; 1 o 2
    sta sq_sp,y             ; SP_PAL1 y SP_PAL2 valen 1 y 2
    inx
    iny
    cpy #5
    bne @b
    lda tabla,x             ; colores de las paletas 1 y 2
    pha
    lda tabla+1,x
    pha
    jsr nv_flush
    pla
    ldx #9
    ldy #25
    jsr nv_color
    pla
    ldx #5
    ldy #21
    jsr nv_color
    lda sq_ds               ; comandante intacto y dañado
    ldx #33
    ldy #29
    jsr nv_color
    lda #8
    ldx sq_ds
    cpx #2
    beq @d
    lda #9
@d: ldx #37
    ldy #49
    jsr nv_color
    lda #0
    jmp nv_form
.endproc

.rodata
; naves de las filas 0-4 | paleta de las filas 1-4 | nave que da color a la 1 y a la 2
tabla:
    .byte 2,1,1,0,0,  2,2,1,1,  0,1     ; 1-4: flota 1
    .byte 5,4,4,3,3,  2,2,1,1,  3,4     ; 5-8: flota 2
    .byte 2,6,1,0,0,  1,2,1,1,  6,1     ; 9-12: debuta el aguijón
    .byte 5,7,4,4,3,  1,2,2,1,  7,4     ; 13-16: debuta la coraza
    .byte 2,4,4,0,0,  2,2,1,1,  0,4     ; 17-20
    .byte 5,6,6,1,1,  1,1,2,2,  6,1
    .byte 2,7,3,3,0,  2,1,1,1,  3,7
    .byte 5,6,4,4,1,  1,2,2,1,  6,4
    .byte 2,7,6,4,3,  2,1,2,1,  6,7     ; 21+
    .byte 5,7,1,6,0,  2,1,1,2,  6,7
    .byte 2,6,4,7,1,  1,2,1,2,  6,4
    .byte 5,7,6,3,0,  2,1,1,2,  6,7
