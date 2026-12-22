; Tabla de los 5 mejores puntajes con iniciales, guardada en la SD (RAFAGA.TOP, 40 bytes)
; con la ROM API del monitor. Se lee al arrancar y se reescribe cuando entra un puntaje.
; MicroFS no recupera lo borrado: el archivo se crea una vez y luego se reescribe en su sitio.
; Formato de rec: "RF", versión 2, 5 entradas de 6 bytes (puntos BCD bajo/medio/alto + 3 letras),
; suma de comprobación y relleno.
.include "hardware.s"
.importzp sc, hi
.export rec_sd, rec_carga, rec_guarda, rec_pos, rec_inserta, rec_linea, ini, lin
R_MOUNT   = $BF03
R_OPEN    = $BF06
R_READ    = $BF09
R_CLOSE   = $BF0C
R_CREATE  = $BF3C
R_WRITE   = $BF3F
R_SDREADY = $BF78
R_MAGIC   = $BF87
REC_TAM   = 40
NREC      = 5
tab       = rec+3
.bss
rec_sd: .res 1              ; 1 = la SD responde
rec:    .res REC_TAM
ini:    .res 3              ; iniciales que se están escribiendo
lin:    .res 14             ; línea de texto de la tabla
rp:     .res 1
rq:     .res 1
.code

.macro PTR zpd, dir
    lda #<(dir)
    sta zpd
    lda #>(dir)
    sta zpd+1
.endmacro

; Suma de comprobación de los 33 primeros bytes de rec.
.proc suma
    lda #$A5
    ldx #32
@l: eor rec,x
    rol
    dex
    bpl @l
    rts
.endproc

; Tabla por defecto.
.proc por_defecto
    ldx #29
@l: lda def_tab,x
    sta tab,x
    dex
    bpl @l
    rts
.endproc

; hi = primera entrada
.proc fija_hi
    lda tab
    sta hi
    lda tab+1
    sta hi+1
    lda tab+2
    sta hi+2
    rts
.endproc

.proc rec_carga
    lda #0
    sta rec_sd
    jsr por_defecto
    jsr fija_hi
    ldx #5                  ; ¿está la ROM API?
@m: lda R_MAGIC,x
    cmp t_magic,x
    bne @sin
    dex
    bpl @m
    jmp @hay
@sin:
    rts
@hay:
    sei
    jsr R_SDREADY
    cmp #0
    beq @fc
    jsr R_MOUNT
    cmp #0
    bne @fc
    inc rec_sd
    PTR $F4, t_fich
    jsr R_OPEN
    cmp #0
    bne @fc                 ; aún no existe
    PTR $F0, rec
    PTR $F2, REC_TAM
    jsr R_READ
    jsr R_CLOSE
    lda rec
    cmp #'R'
    bne @malo
    lda rec+1
    cmp #'F'
    bne @malo
    lda rec+2
    cmp #2
    bne @malo
    jsr suma
    cmp rec+33
    bne @malo
    jsr fija_hi
    jmp @fc
@malo:
    jsr por_defecto
    jsr fija_hi
@fc: cli
    rts
.endproc

; Posición (0-4) que ocuparía `sc`, o $FF si no entra en la tabla (debe superar la entrada).
.proc rec_pos
    ldx #0
@e: txa
    jsr por6                ; Y = x*6 (por6 conserva X)
    lda sc+2
    cmp tab+2,y
    bcc @sig
    bne @si
    lda sc+1
    cmp tab+1,y
    bcc @sig
    bne @si
    lda sc
    cmp tab,y
    bcc @sig
    beq @sig
@si:
    txa
    rts
@sig:
    inx
    cpx #NREC
    bne @e
    lda #$FF
    rts
.endproc

; Offset de la entrada A (A*6) en Y.
.proc por6
    sta rq
    asl
    clc
    adc rq
    asl                     ; (A + 2A) * 2 = 6A
    tay
    rts
.endproc

; X = posición. Mete sc con las iniciales de `ini`, baja las demás y guarda en la SD.
.proc rec_inserta
    txa
    jsr por6
    sty rp                  ; pos*6
    lda #24
    sta rq
@d: lda rq
    cmp rp
    beq @poner
    ldy rq
    ldx #5
@c: lda tab-6,y             ; la entrada anterior baja un puesto
    sta tab,y
    iny
    dex
    bpl @c
    lda rq
    sec
    sbc #6
    sta rq
    jmp @d
@poner:
    ldy rp
    lda sc
    sta tab,y
    lda sc+1
    sta tab+1,y
    lda sc+2
    sta tab+2,y
    iny
    iny
    iny
    ldx #0
@i: lda ini,x
    sta tab,y
    iny
    inx
    cpx #3
    bne @i
    jsr fija_hi
    jmp rec_guarda
.endproc

; A = índice de entrada (0-4) -> texto en lin: "1 ABC 012340".
.proc rec_linea
    pha
    clc
    adc #'1'
    sta lin
    lda #' '
    sta lin+1
    sta lin+5
    pla
    jsr por6
    lda tab+3,y
    sta lin+2
    lda tab+4,y
    sta lin+3
    lda tab+5,y
    sta lin+4
    ldx #6
    lda tab+2,y
    jsr bcd2
    lda tab+1,y
    jsr bcd2
    lda tab,y
    jsr bcd2
    lda #0
    sta lin,x
    rts
.endproc

.proc bcd2
    pha
    lsr
    lsr
    lsr
    lsr
    ora #'0'
    sta lin,x
    inx
    pla
    and #$0F
    ora #'0'
    sta lin,x
    inx
    rts
.endproc

.proc rec_guarda
    lda rec_sd
    bne @ok
    rts
@ok:
    lda #'R'
    sta rec
    lda #'F'
    sta rec+1
    lda #2
    sta rec+2
    jsr suma
    sta rec+33
    sei
    PTR $F4, t_fich
    jsr R_OPEN
    cmp #0
    beq @escribe
    PTR $F4, t_fich
    PTR $F6, REC_TAM
    jsr R_CREATE
    cmp #0
    bne @sale
@escribe:
    PTR $F4, rec
    PTR $F6, REC_TAM
    jsr R_WRITE
    jsr R_CLOSE
@sale:
    cli
    rts
.endproc

.rodata
t_magic: .byte "ROMAPI"
t_fich:  .byte "RAFAGA.TOP",0
; puntos BCD (bajo, medio, alto) y tres letras
def_tab:
    .byte $00,$00,$03, "RAF"
    .byte $00,$00,$02, "SID"
    .byte $00,$00,$01, "CPU"
    .byte $00,$50,$00, "ASM"
    .byte $00,$25,$00, "FPG"
