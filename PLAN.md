# Ráfaga — plan

Shooter vertical de arena espacial para la placa 6502 (Tang Nano 9K), todo en
ensamblador ca65. Binario `RAFAGA.BIN` (`LOAD RAFAGA.BIN 0800`, `R 0800`).
Especificación de mecánicas: `especificaci_n_t_cnica_de_dise_o_r_faga.md`.
Plataforma y referencias: `fpga-6502-16k` (manual de vídeo 3.8), `monitor_6502_TN-9k_16k`,
infraestructura de `DeathCanyon` y `Obsidiana`. Emulador: `D:\Proyectos\EmuladorFpga6502`.

Reglas de originalidad: nombre, naves, gráficos (generados por código), sonido y
tablas son propios. Se toman las mecánicas de la especificación, nada de otro juego.

## 1. Decisión de arquitectura: render híbrido

Hay 48 sprites de 8x8 y 40 enemigos de 16x16 (160 sprites): no caben. Por eso:

| Estado del enemigo | Se dibuja como | Coste |
|---|---|---|
| En formación | **tiles del fondo** (4 por nave, rejilla de 16x16) | 0 sprites, 0 CPU |
| Entrando / picando / volviendo | **sprites** (4 por nave, 16 orientaciones) | 4 sprites |

El traspaso es invisible: el mismo arte está en el banco de fondo y en el de sprites.
La **respiración** de la formación es un scroll X de su banda por la tabla de scroll
por línea (hardware, sin CPU). Las colisiones contra la formación son cálculo de
casilla, no recorrido de 40 enemigos.

### Pantalla (320x240, arena a todo el ancho)

| Líneas | Contenido |
|---|---|
| 0-31 | HUD (fijo) |
| 32-47 | estrellas |
| 48-127 | banda de formación (fija; X por línea = respiración) |
| 128-215 | estrellas, 3 franjas con distinta velocidad (paralaje) |
| 216-239 | HUD inferior (vidas, etapa) |

**Estrellas:** filas 16-31 del mapa (128 líneas que se repiten). La tabla de scroll Y
elige, por línea de pantalla, qué línea del mapa se ve: las franjas de juego recorren
las estrellas y las franjas fijas ven las filas 0-15. Cero CPU por estrella.

### Presupuesto de sprites (48)

| Slots | Uso |
|---|---|
| 0-3 | jugador (4-7: nave gemela) |
| 8-11 | disparos del jugador |
| 4-7 | nave gemela / nave capturada / puntos flotantes (4-6) |
| 12-39 | naves en vuelo (7 a la vez) y sus explosiones |
| 40-43 | rayo tractor (32x32, SCALE2X) |
| 44-47 | disparos enemigos |

## 2. Estrujar el hardware (lista de efectos)

- Tabla de scroll por línea: paralaje por franjas, respiración, ondas de «hiperespacio»
  al empezar etapa, temblor de pantalla.
- Paletas escribibles: titileo de estrellas, pulso del haz tractor, destello de daño.
- Fundido a blanco (`$D825`): muerte del jugador y explosiones del jefe.
- IRQ de línea: degradado de nebulosa en el color de fondo y **multiplexado de
  sprites** (reescribir la OAM a mitad de pantalla para pasar de 48 a ~90 sprites).
- `SCALE2X`: títulos, explosiones grandes, haz tractor.
- Rotación: 16 orientaciones por nave con 5 pregiradas + espejos (arte procedural).
- Multiplicador por hardware para trayectorias.
- Sonido SID de 3 voces: música por etapa y efectos con prioridad.

## 3. Fases (cada una probada en el emulador)

1. ✅ Plan, toolchain, emulador.
2. ✅ Motor: vídeo, arte procedural, estrellas con paralaje, formación en tiles con
   respiración y aleteo, jugador y disparos, HUD.
3. ✅ Enemigos en vuelo: trayectorias por segmentos (`tools/paths.py`), 5 entradas por
   escuadrón, picadas con apuntado por tabla de arcotangente, traspaso tile↔sprite,
   colisiones, explosiones y puntos flotantes.
4. ✅ Disparos enemigos, vidas (hasta 5), muerte con destello blanco + explosión gigante
   (SCALE2X) + esquirlas, reaparición con parpadeo, estados título / etapa / juego /
   resultados / fin. Vida extra a 20.000 y 70.000.
5. ✅ Rayo tractor, captura (nave que sube girando), nave retenida en la formación,
   rescate al abatir al comandante y nave doble (disparo doble). ✅ Etapa de bonus
   cada 4.ª etapa (sin disparos, 100 por acierto, 10.000 si son los 40).
6. ◐ Dificultad: velocidad de disparos, naves a la vez y frecuencia de ataques suben por
   etapa. Falta: bonus de precisión y ajuste fino de curvas.
7. ✅ Sonido SID: efectos con prioridad (voz 0/1) y música (título, etapa, bonus, fin)
   compuesta en `tools/snd.py`. ✅ Música de fondo del juego (arpegios en una sola voz, para
   dejar las otras dos a los efectos).
8. ◐ Efectos: ✅ nebulosa por IRQ de línea, título con ondas y paleta animada, destello
   de muerte. Falta: multiplexado de sprites, ondas de hiperespacio al empezar etapa,
   titileo de estrellas.
9. Prueba en la placa real y ajuste fino.

## 4. Memoria

| Rango | Uso |
|---|---|
| `$0028-$00EF` | página cero |
| `$0800-$67FF` | código y datos (24 KB) |
| `$6800-$7FFF` | variables |

Todo el estado se inicializa en el arranque (la RAM no se borra).

## 5. Banderas de depuración (sólo para pruebas con el emulador)

`make EXTRA="-DSTART_STAGE=3 -DSTART_LIVES=5 -DGODMODE -DFORCE_BEAM"` (borrar `build/*.o`
antes): empezar en otra etapa, más vidas, no morir por golpes (el rayo sí captura) y
forzar que el primer comandante que baja use el rayo tractor. El emulador propio de este
proyecto usa los puertos 8095/4095 y su propia copia de la SD (`tools/emu.py`).

## Progresión (fases de 4 etapas)
- Cápsulas y arma máxima: tablas `cuota_f` y `arma_f` (`power.s`). La barrera gratis, sólo con jefe.
- Enemigos: tablas `f_mxd`, `f_fcd`, `f_azar`, `f_vel`, `f_iv`, `f_balas` (`enemy.s`); la primera etapa
  de cada fase es algo más suave. Rayo tractor y picadas en pareja, desde la fase 2.
- Jefes: tablas `vida`, `cad`, `cad2`, `balas`, `vbala`, `escolta` (`boss.s`). El devorador pide dos
  impactos por punto de vida. Con `AUTOJEFE` (puntería perfecta) duran unos 16, 31, 31, 44, 52 y 61 s.
- Por ajustar jugando en la placa.

## Barrera (escudo)
- Segundo botón (B de la placa, bit 1 de `BOTONES`) = barrera de ~4 s: burbuja de 32x32 en los sprites 4-7,
  absorbe balas y destruye naves que la toquen, y frena el rayo tractor.
- Se gana una carga al empezar cada etapa (máximo 3); el marcador `SHIELD n` está arriba a la derecha.
- No se puede activar con la nave doble ni capturada (comparten sprites). Reemplaza a la estela del motor.
- Prueba en emulador (no tiene botón B): `make EXTRA="-DAUTO_ESC"` pulsa B sola cada 256 frames.

## Variedad (2026-12-22)

Hecho: cápsulas P/S/B/1 (`power.s`), 4 niveles de arma con 7 disparos, segunda flota,
asteroides, ciclo de 8 etapas (`tipos_etapa` en `enemy.s`) y seis jefes (`boss.s`, arte en
`tools/jefes.py`). Las naves en vuelo bajan de 7 a 6. La flota B y los jefes están en
`RAFAGA.GFX` (`sdgfx.s`). Cada jefe tiene 5 poses: sus patrones van al banco 1 del fondo (bit 3 del
atributo) y animar es reescribir 10×7 casillas en el VBLANK. Usa las paletas de fondo 1, 2, 4 y 5.
Con jefe hay hasta 8 balas enemigas (las de más de 4 usan los sprites 40-43 del rayo).
Memoria: código `$0800-$75FF`, variables `$7600-$7EFF`.
La dificultad y el reparto de mejoras están en «Progresión».

## Ambientes de fondo (uno por fase de 4 etapas; desde la 21 se repiten)

| Etapas | Ambiente | Decorado (líneas 152-215) |
|---|---|---|
| 1-4 | Espacio profundo (el original) | ninguno |
| 5-8 | Nebulosa roja | banco de gas que deriva y ondula |
| 9-12 | Órbita planetaria | planeta que gira; estrellas lentas |
| 13-16 | Tormenta de iones | nubes onduladas y relámpagos |
| 17-20 | Núcleo galáctico | gas rojo, cielo que late, estrellas alargadas y rápidas |

- Datos en `tools/ambientes.py` (van en `RAFAGA.GFX`, formato "RFG",4); motor en `amb.s`.
  `tools/fondos.py` genera las maquetas de `docs/fondos_*`.
- Con decorado las estrellas usan las filas 16-23 (periodo 64) y las filas 24-31 son el decorado.
- 80 patrones (176-255 del banco 0), textura repetida cada 128 px, paleta de fondo 6; la
  interrupción de línea cambia esa paleta en la línea 148 (arriba estrellas, abajo decorado).
- `RAFAGA.GFX` no puede pasar de 30720 bytes (se sube a la placa por `$0800-$7FFF`); `gfx.py` lo
  comprueba. Por eso los decorados que se repiten guardan sólo 16 columnas.
- Cambio de ambiente: el decorado baja, las estrellas aceleran, el cielo se funde y el nuevo sube.

## Naves a demanda (`naves.s`, `escuadra.s`)

- `RAFAGA.NAV` ("NAV",1): 8 naves de 768 bytes (640 en vuelo, 128 de formación) y 10 colores de 3.
  Se copia a la PSRAM: nave n en `$100000 + n*$400`, colores en `$102000`.
- En vuelo: patrones 32-127, 6 huecos x 2 copias x 8 patrones; sólo se copia al cambiar de giro.
- Formación: patrones de fondo 0-19, 4 por fila; `form_frame` los reescribe al aletear.
- `escuadra.s`: tabla de 12 escuadras (nave de cada fila; las filas 1-4 comparten dos paletas).
