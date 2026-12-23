; Ráfaga - arranque, estados de juego y bucle principal.
.include "hardware.s"
.include "gfx.inc"
.import vid_init, vid_sync, put_txt, oam_clear, vram_addr
.import input_init, input_read
.import band_stars, band_limpia, fs_frame
.import stars_init, stars_frame, ls_init
.import form_init, form_frame, form_centra
.import jug_init, jug_frame, jug_draw, jug_hide, jug_balas
.import en_cfg, hit_kind, cap_draw_hide
.import dual
.import rec_carga, rec_pos, rec_inserta, rec_linea, ini, lin
.import hud_init, hud_draw, score_add
.importzp sc, hi
.import eb_limpia
.import en_init, en_frame, en_draw, hit_player, en_nuevo, en_stage, en_chal, ch_hits
.import neb_init
.import amb_ini, amb_titulo, amb_etapa, amb_frame
.import nv_ini, escuadra, escuadra_etapa
.import snd_mute, en_bot
.import snd_init, snd_play, snd_frame, snd_song, snd_stop
.import esc_reset, esc_gana, esc_t, b_on
.import fx_titulo_ini, fx_titulo, fx_titulo_off, fx_frame, fx_draw, fx_muerte
.importzp tp, joy, joy_new, plx, warp

ST_TITULO = 0
ST_ETAPA  = 1
ST_JUEGO  = 2
ST_FIN    = 3
ST_RESUL  = 4
ST_NOMBRE = 5
ST_DEMO   = 6

.exportzp invul, vidas
.importzp band_on
.export dibuja_vidas
.import etapa_tipo, jefe_ini, jefe_off, jefe_scroll
.import jefe_carga, gfx_ini, gfx_ok
.import esc_hud, pw_reset, pw_etapa, pw_premio, pw_limpia, pw_muerte, pw_frame, pw_draw, pw_hud, bal_limpia, arma
.zeropage
estado: .res 1
reloj:  .res 2
muerto: .res 1
vidas:  .res 1
invul:  .res 1
xl1:    .res 1              ; vidas extra ya concedidas
xl2:    .res 1
hc:     .res 1
icono:  .res 1
bt:     .res 1
.bss
buf:    .res 16
nm_pend: .res 1             ; posición en la tabla ($FF = no entra)
nm_i:   .res 1              ; letra que se está eligiendo
tfase:  .res 1              ; 0 logo, 1 tabla
tt:     .res 2
msel:   .res 1              ; opción del menú del título: 0 jugar, 1 salir
ctr:    .res 1              ; 1 = hay que dejar la banda de la formación sin desplazar
demo:   .res 1              ; 1 = demo (modo atracción) en marcha
dm_t:   .res 2
dm_sc:  .res 3              ; puntaje y récord a restaurar al salir de la demo
dm_hi:  .res 3
.code
reset:
    sei
    cld
    ldx #$FF
    txs
    jsr vid_init
    jsr jefe_off
    jsr stars_init
    jsr ls_init
    jsr form_init
    jsr rec_carga           ; récord guardado en la SD (o 30.000)
    jsr gfx_ini             ; jefes y fondos (RAFAGA.GFX)
    jsr nv_ini              ; naves a la PSRAM (RAFAGA.NAV)
    bcc @hay
    jmp sin_naves
@hay:
    lda #0
    jsr escuadra
    jsr hud_init
    jsr input_init
    jsr jug_init
    jsr snd_init
    jsr neb_init
    jsr amb_ini
    lda #0
    sta demo
    sta ctr
    lda #0
    sta muerto
    sta invul
    sta vidas
    jsr a_titulo
bucle:
    jsr vid_sync
    lda ctr                 ; las tablas de scroll sólo se tocan al empezar el VBLANK
    beq @noctr
    lda #0
    sta ctr
    jsr form_centra
@noctr:
    lda UART_STAT           ; una 'q' por el UART devuelve la placa al monitor
    and #2                  ; (así se puede subir otra versión sin pulsar reset)
    beq @sinuart
    lda UART_DATA
    and #$DF                ; mayúscula
    cmp #'Q'
    bne @sinuart
    sei
    lda #0
    sta IRQ_CTRL            ; sin interrupción de línea
    jsr snd_stop
    jmp ($FFFC)             ; reset por software: arranca el monitor
@sinuart:
    jsr snd_frame
    jsr stars_frame
    jsr amb_frame
    jsr input_read
    jsr fx_frame
    lda estado
    asl
    tax
    lda tabla+1,x
    pha
    lda tabla,x
    pha
    rts                     ; salta al estado (dirección - 1)
tabla:
    .word e_titulo-1, e_etapa-1, e_juego-1, e_fin-1, e_resul-1, e_nombre-1, e_demo-1

; ------------------------------------------------------------------ cambios
.proc a_titulo
    jsr amb_titulo
    jsr jefe_off
    jsr pw_limpia
    lda #0
    jsr escuadra
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    lda #ST_TITULO
    sta estado
    lda #0
    sta reloj
    sta reloj+1
    sta warp
    sta vidas
    jsr en_init             ; deja la formación vacía
    jsr oam_clear
    jsr fx_titulo_ini
    lda #0
    sta msel
    sta tfase
    sta tt
    sta tt+1
    jsr blanquea_texto
    lda #<t_copy
    sta tp
    lda #>t_copy
    sta tp+1
    lda #0
    ldx #14
    ldy #15
    jsr put_txt
    jsr dibuja_vidas
    lda #SONG_TITULO
    jmp snd_song
.endproc

.proc a_partida
    jsr snd_stop
    lda #FX_COMIENZO
    jsr snd_play
    jsr fx_titulo_off
    jsr en_init
    jsr esc_reset
    jsr pw_reset
.ifdef START_STAGE
    lda #START_STAGE
    sta en_stage
    jsr en_cfg
.endif
    jsr hud_init
.ifdef START_ARMA
    lda #START_ARMA
    sta arma
.endif
    jsr pw_hud
    jsr jug_init
    lda #3
.ifdef START_LIVES
    lda #START_LIVES
.endif
    sta vidas
    jsr dibuja_vidas
    lda #0
    sta muerto
    sta invul
    sta xl1
    sta xl2
    jmp a_etapa
.endproc

.proc a_etapa
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    lda #ST_ETAPA
    sta estado
    lda #0
    sta reloj
    sta reloj+1
    sta en_nuevo
    sta esc_t               ; la barrera se apaga
    jsr bal_limpia
    jsr pw_limpia
    jsr jefe_off
    jsr eb_limpia           ; ni balas ni sprites: sólo el mensaje de etapa
    jsr oam_clear
    jsr esc_hud
    jsr blanquea_texto
    jsr amb_etapa           ; cada 4 etapas cambia el fondo
    jsr escuadra_etapa      ; qué naves trae esta etapa
    lda etapa_tipo
    cmp #1
    bne @nje
    lda #<t_jefe
    sta tp
    lda #>t_jefe
    sta tp+1
    lda #7
    ldx #16
    ldy #14
    jsr put_txt
    jsr jefe_carga          ; lee el dibujo de la SD; tp queda en su nombre
    bcs @sinj
    lda #6
    ldx #14
    ldy #12
    jsr put_txt
    jmp @mus
@sinj:
    lda #0                  ; no se pudo leer: etapa normal
    sta gfx_ok
    jsr en_cfg
    jmp a_etapa
@nje:
    cmp #3
    bne @nme
    lda #<t_meteo
    sta tp
    lda #>t_meteo
    sta tp+1
    lda #7
    ldx #13
    ldy #14
    jsr put_txt
    jmp @mus
@nme:
    lda en_chal
    beq @norm
    lda #<t_chal
    sta tp
    lda #>t_chal
    sta tp+1
    lda #7
    ldx #11
    ldy #14
    jsr put_txt
    jmp @mus
@norm:
    lda en_stage
    clc
    adc #1
    jsr dos_cifras
    lda #<t_stage
    sta tp
    lda #>t_stage
    sta tp+1
    lda #7
    ldx #14
    ldy #14
    jsr put_txt
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #0
    ldx #20
    ldy #14
    jsr put_txt
@mus:
    jsr pw_etapa            ; cápsulas de la etapa (y el premio del bonus)
    lda etapa_tipo
    cmp #1
    bne @sng
    jsr esc_gana            ; antes de cada jefe, una carga de barrera
@sng:
    lda #SONG_ETAPA
    jmp snd_song
.endproc

.proc a_resul
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    lda #ST_RESUL
    sta estado
    lda #0
    sta reloj
    sta reloj+1
    jsr blanquea_texto
    lda #<t_hits
    sta tp
    lda #>t_hits
    sta tp+1
    lda #7
    ldx #11
    ldy #11
    jsr put_txt
    lda ch_hits
    jsr dos_cifras
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #0
    ldx #27
    ldy #11
    jsr put_txt
    lda ch_hits
    cmp #40
    bne @par
    lda #<t_perf
    sta tp
    lda #>t_perf
    sta tp+1
    lda #7
    ldx #12
    ldy #13
    jsr put_txt
    jsr pw_premio           ; y una cápsula al empezar la etapa siguiente
    ldx #10                 ; 10.000 puntos
@p: txa
    pha
    lda #0
    ldy #$10
    jsr score_add
    pla
    tax
    dex
    bne @p
    jmp @mus
@par:
    ldx ch_hits             ; 100 por acierto
    beq @mus
@c: txa
    pha
    lda #0
    ldy #1
    jsr score_add
    pla
    tax
    dex
    bne @c
@mus:
    lda #SONG_LIMPIA
    jmp snd_song
.endproc

.proc a_fin
    jsr jefe_off
    jsr pw_limpia
    jsr bal_limpia          ; GAME OVER solo: ni balas ni naves ni explosiones
    jsr eb_limpia
    jsr oam_clear
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    lda #ST_FIN
    sta estado
    lda #0
    sta reloj
    sta reloj+1
.ifdef SC_TEST
    lda #$90                ; prueba: puntaje 9.000 para entrar en la tabla
    sta sc+1
.endif
    jsr rec_pos             ; ¿entra en la tabla de mejores?
    sta nm_pend
    jsr blanquea_texto
    lda #<t_over
    sta tp
    lda #>t_over
    sta tp+1
    lda #7
    ldx #15
    ldy #14
    jsr put_txt
    lda #SONG_FIN
    jmp snd_song
.endproc

; ---------------------------------------------------------------- demo (modo atracción)
; Partida con efectos de sonido pero sin música de fondo y con piloto automático, como en los arcades. Una vida: acaba al morir,
; al limpiar la etapa, a los 30 s o cuando alguien pulsa fuego (entonces empieza la partida).
.proc a_demo
    lda sc                  ; la demo no toca el puntaje ni el récord
    sta dm_sc
    lda sc+1
    sta dm_sc+1
    lda sc+2
    sta dm_sc+2
    lda hi
    sta dm_hi
    lda hi+1
    sta dm_hi+1
    lda hi+2
    sta dm_hi+2
    lda #1
    sta demo
    jsr snd_stop            ; sin música de fondo, pero los efectos suenan
    jsr fx_titulo_off
    jsr oam_clear
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    jsr en_init
    jsr esc_reset
    jsr pw_reset
    lda #2                  ; la demo enseña el arma triple
    sta arma
    jsr hud_init
    jsr pw_hud
    jsr jug_init
    lda #1
    sta vidas
    jsr dibuja_vidas
    lda #0
    sta muerto
    sta invul
    sta xl1
    sta xl2
    sta dm_t
    sta dm_t+1
    jsr blanquea_texto
    jsr band_limpia
    lda #ST_DEMO
    sta estado
    rts
.endproc

; Restaura el puntaje, quita el silencio y vuelve al título (con la tabla).
.proc demo_fin
    lda #0
    sta demo
    sta snd_mute
    lda dm_sc
    sta sc
    lda dm_sc+1
    sta sc+1
    lda dm_sc+2
    sta sc+2
    lda dm_hi
    sta hi
    lda dm_hi+1
    sta hi+1
    lda dm_hi+2
    sta hi+2
    jmp hud_draw            ; el marcador vuelve a lo que había
.endproc

.proc demo_sale
    jsr demo_fin
    jsr a_titulo
    jmp fase_tabla
.endproc

.proc e_demo
    lda joy_new             ; botón de verdad: fuera de la demo, a jugar
    and #J_FIRE|J_FIRE2|J_PAUSE  ; cualquier botón
    beq @sigue
    jsr demo_fin
    jsr a_partida
    jmp @fin
@sigue:
    inc dm_t
    bne @t
    inc dm_t+1
@t: lda dm_t+1
    cmp #>1800
    bcc @bot
    lda dm_t
    cmp #<1800
    bcc @bot
    jsr demo_sale
    jmp @fin
@bot:
    jsr en_bot              ; el piloto manda en el joystick
    sta joy
    lda #0
    sta joy_new
    jmp e_juego
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

; Entrada de iniciales cuando el puntaje entra en la tabla.
.proc a_nombre
    lda #1                  ; centrar la banda: se hace al empezar el VBLANK (bucle)
    sta ctr
    lda #ST_NOMBRE
    sta estado
    lda #0
    sta reloj
    sta reloj+1
    sta nm_i
    jsr en_init
    jsr oam_clear
    lda #'A'
    sta ini
    sta ini+1
    sta ini+2
    jsr blanquea_texto
    lda #<t_nuevo
    sta tp
    lda #>t_nuevo
    sta tp+1
    lda #7
    ldx #13
    ldy #7
    jsr put_txt
    lda #<t_inic
    sta tp
    lda #>t_inic
    sta tp+1
    lda #0
    ldx #10
    ldy #9
    jsr put_txt
    lda #<t_ayuda
    sta tp
    lda #>t_ayuda
    sta tp+1
    lda #0
    ldx #9
    ldy #14
    jsr put_txt
    lda #SONG_TITULO
    jmp snd_song
.endproc

.proc nm_fin
    ldx nm_pend             ; mete el puntaje y guarda en la SD
    jsr rec_inserta
    jsr a_titulo
    jmp fase_tabla          ; y que se vea la tabla con su nombre
.endproc

.proc e_nombre
    inc reloj
    bne @a
    inc reloj+1
@a: lda reloj+1
    cmp #6                  ; ~25 s sin tocar nada: se queda con lo que haya
    bcc @in
    jsr nm_fin
    jmp @fin
@in:
    ldx nm_i
    lda joy_new
    and #J_UP
    beq @dn
    inc ini,x
    lda ini,x
    cmp #'Z'+1
    bcc @dn
    lda #'A'
    sta ini,x
@dn:
    lda joy_new
    and #J_DOWN
    beq @fr
    dec ini,x
    lda ini,x
    cmp #'A'
    bcs @fr
    lda #'Z'
    sta ini,x
@fr:
    lda joy_new
    and #J_FIRE
    beq @dib
    inc nm_i
    lda nm_i
    cmp #3
    bcc @dib
    jsr nm_fin
    jmp @fin
@dib:
    ; "A B C" con la letra activa parpadeando
    ldx #2
@b: txa
    asl
    tay
    lda ini,x
    sta buf,y
    lda #' '
    sta buf+1,y
    dex
    bpl @b
    lda #0
    sta buf+5
    lda reloj
    and #8
    beq @sp
    lda nm_i
    asl
    tay
    lda #' '                ; (el '_' de la fuente de la FPGA es un patrón rayado)
    sta buf,y
@sp:
    lda #<buf
    sta tp
    lda #>buf
    sta tp+1
    lda #7
    ldx #17
    ldy #11
    jsr put_txt
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

; ------------------------------------------------------------------ estados
; Pantalla de título: alterna el logo (8 s) con la tabla de mejores puntajes (8 s).
.proc fase_tabla
    lda #0
    sta msel
    jsr fx_titulo_off
    jsr band_stars
    lda #<t_top
    sta tp
    lda #>t_top
    sta tp+1
    lda #7
    ldx #13
    ldy #6
    jsr put_txt
    lda #0
    sta bt
@l: lda bt
    jsr rec_linea
    lda #<lin
    sta tp
    lda #>lin
    sta tp+1
    lda #0
    ldx bt
    bne @b
    lda #7                  ; el primero en ámbar
@b: pha
    lda bt
    clc
    adc #7
    tay
    pla
    ldx #14
    jsr put_txt
    inc bt
    lda bt
    cmp #5
    bne @l
    lda #1
    sta tfase
    rts
.endproc

.proc fase_logo
    lda #0
    sta msel
    jsr band_stars
    lda #<t_copy
    sta tp
    lda #>t_copy
    sta tp+1
    lda #0
    ldx #14
    ldy #15
    jsr put_txt
    jsr fx_titulo_ini
    lda #0
    sta tfase
    rts
.endproc

.proc e_titulo
    lda tfase
    bne @tb
    jsr fx_titulo
@tb:
    inc tt
    bne @nt
    inc tt+1
@nt:
    lda tt+1
    cmp #2                  ; 512 frames por fase
    bcc @fa
    lda #0
    sta tt
    sta tt+1
    lda tfase
    bne @vl
    jsr a_demo              ; tras el logo, la demo; después vuelve con la tabla
    jmp @fin
@vl:
    jsr fase_logo
@fa:
    inc reloj
    lda joy_new             ; arriba / abajo mueven el cursor
    and #J_UP|J_DOWN
    beq @pinta
    ldx #0
    and #J_DOWN
    beq @sel
    inx
@sel:
    cpx msel
    beq @quieto
    stx msel
    lda #FX_MENU
    jsr snd_play
@quieto:
    lda #0                  ; mientras se elige no salta la demo
    sta tt
    sta tt+1
@pinta:
    jsr pinta_menu
    lda reloj               ; el campo de estrellas alterna calma y salto
    and #$80
    asl
    rol
    sta warp
    lda joy_new
    and #J_FIRE|J_FIRE2|J_PAUSE  ; cualquier botón confirma
    beq @fin
    lda msel
    beq @jugar
    jmp salir_monitor
@jugar:
    jsr a_partida
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

; Las dos opciones del título; la elegida va en ámbar y entre flechas.
.proc pinta_menu
    lda #<t_jugar
    sta tp
    lda #>t_jugar
    sta tp+1
    ldx msel
    bne @j
    lda #<t_jugar_s
    sta tp
    lda #>t_jugar_s
    sta tp+1
    lda #7
    bne @p1
@j: lda #0
@p1:
    pha                     ; con la tabla en pantalla, una fila más abajo
    lda tfase
    clc
    adc #12
    tay
    pla
    ldx #15
    jsr put_txt
    lda #<t_salir
    sta tp
    lda #>t_salir
    sta tp+1
    lda #0
    ldx msel
    beq @p2
    lda #<t_salir_s
    sta tp
    lda #>t_salir_s
    sta tp+1
    lda #7
@p2:
    pha                     ; con la tabla en pantalla, una fila más abajo
    lda tfase
    clc
    adc #13
    tay
    pla
    ldx #15
    jmp put_txt
.endproc

; Sin RAFAGA.NAV (o sin PSRAM) no hay naves: aviso y, con un botón, al monitor.
sin_naves:
    jsr en_init             ; limpia lo que hubiera en la pantalla
    lda #<t_falta
    sta tp
    lda #>t_falta
    sta tp+1
    lda #7
    ldx #9
    ldy #14
    jsr put_txt
    jsr input_init
@e: jsr vid_sync
    lda UART_STAT
    and #2
    bne @sale
    jsr input_read
    lda joy_new
    and #J_FIRE|J_FIRE2|J_PAUSE
    beq @e
@sale:
    jmp salir_monitor

; Devuelve la placa al monitor con autoarranque: ejecuta BOOT.INI (p. ej. el launcher).
.proc salir_monitor
    sei
    lda #0
    sta IRQ_CTRL            ; sin interrupción de línea
    jsr snd_init            ; calla el SID
    jsr vid_init            ; pantalla vacía y sin sprites
    lda #0
    sta LS_CTRL             ; sin scroll por línea
    sta OAM_COMMIT
    sta SYSFLAGS            ; bit 0 = 0: el monitor hace autoarranque
    jmp ($FFFC)
.endproc

.proc e_etapa
    inc reloj
    lda reloj
    cmp #130
    bcc @fin
    jsr blanquea_texto
    jsr band_limpia
    lda etapa_tipo
    cmp #1
    bne @nj
    lda #0                  ; la banda se mueve con el jefe: sin estrellas en ella
    sta band_on
    jsr jefe_ini
@nj:
    lda en_chal             ; cada etapa su tema: bonus, jefe o uno de cinco
    beq @mnc
    lda #SONG_JUEGO+6
    bne @mus
@mnc:
    lda etapa_tipo
    cmp #1
    bne @mno
    lda #SONG_JUEGO+5
    bne @mus
@mno:
    lda en_stage
@mod:
    cmp #5
    bcc @mk
    sbc #5
    bcs @mod
@mk:
    clc
    adc #SONG_JUEGO
@mus:
    jsr snd_song
    lda #ST_JUEGO
    sta estado
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

.proc e_juego
    jsr fs_frame
    lda etapa_tipo
    cmp #1
    bne @forma
    jsr jefe_scroll
    jmp @tras
@forma:
    jsr form_frame
@tras:
    lda muerto              ; sin nave no hay disparos ni movimiento (las balas en vuelo siguen)
    beq @ctl
    lda #0
    sta joy
    sta joy_new
@ctl:
    jsr jug_frame
    jsr en_frame
    lda muerto              ; la cápsula cae siempre; sólo la recoge una nave viva
    eor #$FF
    cmp #$FF
    beq @vivo_c
    lda #0
@vivo_c:
    jsr pw_frame
    lda muerto
    beq @vivo
    jsr fx_draw
    dec muerto
    beq @fmu
    jmp @dib
@fmu:
    lda vidas
    bne @renace
    lda demo
    beq @real
    jsr demo_sale           ; la demo acaba al morir
    jmp @fin
@real:
    jsr a_fin
    jmp @fin
@renace:
    jsr jug_init
    lda #90
    sta invul
    jmp @dib
@vivo:
    lda invul
    beq @golpe
    dec invul
    jmp @dib
@golpe:
    jsr hit_player
    bcc @dib
    lda hit_kind
    beq @gp
    jsr jug_hide            ; el rayo se la lleva: sin explosión
    dec vidas
    jsr dibuja_vidas
    lda #130
    sta muerto
    jmp @dib
@gp:
    lda dual
    beq @muere
    lda #0                  ; con nave doble solo se pierde la gemela
    sta dual
    jsr cap_draw_hide
    lda #FX_MUERTE
    jsr snd_play
    clc
    lda plx
    adc #16
    pha
    lda plx+1
    adc #0
    tax
    pla
    jsr fx_muerte
    lda #70
    sta invul
    jmp @dib
@muere:
    jsr jug_hide
    lda #FX_MUERTE
    jsr snd_play
    lda plx
    ldx plx+1
    jsr fx_muerte
    jsr pw_muerte
    dec vidas
    jsr dibuja_vidas
    lda #130
    sta muerto
@dib:
    jsr pw_draw
    jsr en_draw             ; antes que la nave: la estela respeta los marcadores flotantes
    lda muerto
    bne @mu
    jsr jug_draw            ; siempre visible: la invulnerabilidad se nota por el color
    jmp @e
@mu: jsr jug_balas          ; muerta: sólo se siguen dibujando las balas en vuelo
@e: jsr vida_extra
    lda en_nuevo
    beq @fin
    lda demo
    beq @nd
    jsr demo_sale           ; etapa limpia en la demo: fin
    jmp @fin
@nd:
    lda en_nuevo
    cmp #2
    beq @rs
    lda #FX_BONUS
    jsr snd_play
    jsr a_etapa
    jmp @fin
@rs:
    jsr a_resul
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

.proc e_resul
    inc reloj
    jsr en_draw
    jsr jug_draw
    lda reloj
    cmp #200
    bcc @fin
    jsr a_etapa
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

; Vida extra a los 20.000 y a los 70.000 puntos.
.proc vida_extra
    lda xl1
    bne @b
    lda sc+2
    cmp #2
    bcc @r
    inc xl1
    jmp @da
@b: lda xl2
    bne @r
    lda sc+2
    cmp #7
    bcc @r
    inc xl2
@da:
    lda vidas
    cmp #5
    bcs @r
    inc vidas
    jsr dibuja_vidas
    lda #FX_BONUS
    jsr snd_play
@r: rts
.endproc

.proc e_fin
    inc reloj
    bne @a
    inc reloj+1
@a: lda reloj
    cmp #<420
    lda reloj+1
    sbc #>420
    bcs @sale
    lda joy_new
    and #J_FIRE
    beq @fin
    lda reloj
    cmp #90
    bcc @fin
@sale:
    jsr snd_stop
    lda nm_pend
    cmp #$FF
    beq @ti
    jsr a_nombre
    jmp @fin
@ti: jsr a_titulo
@fin:
    sta OAM_COMMIT
    jmp bucle
.endproc

; ------------------------------------------------------------------ utilidades
; Borra las filas 6-15 (la banda estática de las líneas 48-127) (zona de textos centrales).
.proc blanquea_texto
    jmp band_stars
.endproc

; A = número 0-99 -> buf = " n" o "nn", acabado en 0.
.proc dos_cifras
    ldx #0
@d: cmp #10
    bcc @u
    sbc #10
    inx
    bne @d
@u: pha
    txa
    ora #'0'
    cpx #0
    bne @s
    lda #' '
@s: sta buf
    pla
    ora #'0'
    sta buf+1
    lda #0
    sta buf+2
    rts
.endproc

; Vidas en pantalla: hasta 3 iconos en las filas 4-5 (líneas 216-231).
.proc dibuja_vidas
    ldx #0
@v: stx hc
    txa
    lsr
    cmp vidas
    bcc @si
    lda #T_VACIO
    bne @pon
@si: lda #T_VIDA
@pon:
    sta icono
    ldx hc
    inx
    inx
    ldy #4
    lda #AREA_MAP
    jsr vram_addr
    lda icono
    sta VID_INC
    cmp #T_VACIO
    beq @b1
    lda #T_VIDA+1
@b1: sta VID_INC
    ldx hc
    inx
    inx
    ldy #5
    lda #AREA_MAP
    jsr vram_addr
    lda icono
    cmp #T_VACIO
    beq @c0
    lda #T_VIDA+2
    sta VID_INC
    lda #T_VIDA+3
    sta VID_INC
    jmp @at
@c0:
    sta VID_INC
    sta VID_INC
@at:
    ldx hc
    inx
    inx
    ldy #4
    lda #AREA_ATTR
    jsr vram_addr
    lda #7
    sta VID_INC
    sta VID_INC
    ldx hc
    inx
    inx
    ldy #5
    lda #AREA_ATTR
    jsr vram_addr
    lda #7
    sta VID_INC
    sta VID_INC
    ldx hc
    inx
    inx
    cpx #10
    bne @v
    rts
.endproc

.rodata
t_jugar:  .byte "  JUGAR  ",0
t_jugar_s: .byte "> JUGAR <",0
t_salir:  .byte "  SALIR  ",0
t_salir_s: .byte "> SALIR <",0
t_falta:  .byte "RAFAGA.NAV NOT FOUND",0
t_copy:   .byte "(C) NELSOFT",0
t_jefe:   .byte "WARNING!",0
t_meteo:  .byte "ASTEROID FIELD",0
t_stage:  .byte "STAGE",0
t_over:   .byte "GAME OVER",0
t_chal:   .byte "CHALLENGING STAGE",0
t_hits:   .byte "NUMBER OF HITS",0
t_perf:   .byte "PERFECT! 10000",0
t_top:    .byte "- TOP SCORES -",0
t_nuevo:  .byte "NEW HIGH SCORE",0
t_inic:   .byte "ENTER YOUR INITIALS",0
t_ayuda:  .byte "UP/DOWN=LETTER  FIRE=OK",0
t_blancos: .byte "                                        ",0
