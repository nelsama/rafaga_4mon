; Tablas matemáticas compartidas.
.include "gfx.inc"
.export sin_tab, atan_tab, dir_k, dir_fl
.rodata
sin_tab:  GFX_SIN                   ; 127*sen(i*360/256), con signo
atan_tab: GFX_ATAN                  ; atan(i/64) en unidades de 1/256 de vuelta (0-32)
; 16 orientaciones (22,5 grados) -> cuál de las 5 pregiradas y qué espejos.
; Espejos: bit 6 = X, bit 7 = Y (como FLAGS de sprite).
dir_k:  .byte 0,1,2,3,4, 3,2,1,0, 1,2,3,4, 3,2,1
dir_fl: .byte $00,$00,$00,$00,$00, $80,$80,$80,$80, $C0,$C0,$C0,$C0, $40,$40,$40
