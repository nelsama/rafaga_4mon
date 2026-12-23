# Ráfaga

Shooter vertical de pasos fijos al estilo Galaga, escrito **íntegramente en ensamblador 6502 (ca65)**
para un computador retro sobre FPGA (Sipeed Tang Nano 9K): CPU 6502 a 3,375 MHz, vídeo de tiles y
sprites a 320×240 / 60 Hz y chip de sonido SID 6581. Todo el arte, la música y los efectos son
propios y se generan con herramientas en Python: no hay recursos externos.

Por NELSOFT.

## Qué tiene

- **Formación de 40 enemigos** (10×5) que «respira», con tres tipos: interceptor, escolta y comandante.
- **Mejoras que se recogen**: cápsulas **P** (arma: simple, doble, triple y triple rápida), **S**
  (barrera), **B** (bomba) y **1** (vida). Llegan por fases de cuatro etapas:

  | Etapas | Arma máxima | Cápsulas por etapa | Además de P |
  |---|---|---|---|
  | 1-4 | doble | 1 | barrera |
  | 5-8 | triple | 2 | barrera |
  | 9-12 | triple | 2 | barrera, bomba |
  | 13 en adelante | triple rápida | 2 | barrera, bomba, vida (rara) |

  Al perder la nave se baja un nivel de arma y la siguiente cápsula permite recuperarlo. En las
  etapas de desafío no caen cápsulas; acertar a los 40 da una al empezar la etapa siguiente.
- **Ocho naves** que van apareciendo y mezclándose, hasta cinco distintas a la vez. El **Aguijón**
  pica más rápido y en zigzag; la **Coraza** aguanta dos golpes y dispara en abanico.

  | Etapas | Naves | Disparan |
  |---|---|---|
  | 1-4 | flota 1 | en picada |
  | 5-8 | flota 2 (doble disparo) | en picada |
  | 9-12 | debuta el Aguijón | también al entrar |
  | 13-16 | debuta la Coraza | también desde la formación |
  | 17-20 | mezcla de tres | igual |
  | 21 en adelante | hasta cinco a la vez | igual, más seguido |

  Desde la etapa 2 los enemigos a veces pican en pareja. En las etapas de desafío nadie dispara.
- **Siete temas de juego** al mismo ritmo: cinco que van rotando de etapa en etapa, uno para los jefes
  y otro para las etapas de desafío (`tools/snd.py`).
- **Seis jefes** de 80×56 y hasta 8 colores, con barra de vida, en las etapas 3, 7, 11, 15, 19 y 23
  (después se repiten con la mitad más de vida). Entran asomando desde arriba, se animan, avisan
  antes de disparar, echan chispas con media vida y se deshacen al morir:
  | Etapa | Jefe | Cómo pelea |
  |---|---|---|
  | 3 | Acorazado | Abanico y cañonazos; es el más suave |
  | 7 | Cangrejo | Dispara con las pinzas, que hay que romper primero; embiste |
  | 11 | Ojo abisal | Sólo recibe daño abierto; al abrirse lanza un anillo de balas |
  | 15 | Serpiente | Ondula, escupe ráfagas, baja y saca algún escolta |
  | 19 | Reina avispa | Enjambres y aguijonazos |
  | 23 | Devorador | Tres fases según la vida que le quede |
- **Campo de asteroides** (etapa 6). El ciclo de 8 etapas es: formación, formación, jefe, desafío,
  formación, asteroides, jefe y desafío.
- **Escuadrones de entrada** con trayectorias en curva, picadas con persecución y regreso a la formación.
- **Rayo tractor** del comandante: captura la nave, y si se rescata se obtiene la **nave doble**.
- **Etapas de desafío** (cada cuatro etapas): enemigos que cruzan sin disparar y puntaje por aciertos.
- **Dificultad progresiva**: más enemigos en vuelo, balas más rápidas y mayor cadencia de disparo.
- **Nave del jugador en 3D** (modelo de caras con luz), con **alabeo** al moverse a un lado u otro.
- **Cinco ambientes de fondo**, uno cada 4 etapas: espacio profundo, nebulosa roja, órbita
  planetaria, tormenta de iones y núcleo galáctico, con un salto animado entre ellos.
- **Barrera**: burbuja que dura unos 4 s y absorbe balas y naves. Se gana una carga antes de cada jefe y con las cápsulas S (máx. 3).
- **Explosiones**: bola de fuego gigante con esquirlas, destellos de pantalla y marcadores de puntos flotantes.
- **Fondo**: nebulosa con degradado por interrupción de línea y campo de estrellas con paralaje.
- **Sonido SID**: efectos con filtro y envolventes, y música de título, de etapa y de juego.
- **Tabla de los 5 mejores puntajes** con iniciales, guardada en la tarjeta SD (`RAFAGA.TOP`).
- **Modo atracción**: logo, demo con piloto automático y tabla de puntajes, en ciclo.

## Controles

| Control | Acción |
|---|---|
| Joystick izquierda / derecha | Mover la nave |
| Fuego | Disparar (en el título, confirma la opción del menú) |
| Botón 2 del joystick (o pulsador B de la placa) | Activar la barrera |
| Arriba / abajo en la pantalla de iniciales | Cambiar la letra |

El título tiene un menú **JUGAR / SALIR** (se elige con arriba y abajo, y cualquier botón confirma).
**SALIR** devuelve la placa al monitor con autoarranque: ejecuta lo que indique `BOOT.INI` de la SD.
Durante la demo, cualquier botón empieza la partida.

## Compilar

Se necesitan el toolchain **cc65** y **make**. Desde Git Bash:

```bash
export PATH="/d/cc65/bin:/d/make/bin:$PATH"
make
```

La salida es `output/rafaga.bin` (se carga en `$0800`) junto con `output/rafaga.dbg` y `output/rafaga.map`.
Los archivos `build/gfx.inc`, `build/paths.inc` y `build/snd.inc` se generan solos con los scripts de `tools/`.

### Opciones de depuración

Se pasan con `EXTRA` (borrar antes `build/*.o`):

```bash
make EXTRA="-DSTART_STAGE=3 -DSTART_LIVES=5 -DGODMODE -DFORCE_BEAM"
```

| Opción | Efecto |
|---|---|
| `START_STAGE=n` | Empieza en la etapa `n` |
| `START_ARMA=n` | Empieza con el arma en el nivel `n` (0-3) |
| `START_LIVES=n` | Empieza con `n` vidas |
| `GODMODE` | El jugador no recibe daño |
| `AUTOJEFE` | La nave se coloca sola bajo el jefe y dispara (para medir las peleas) |
| `FORCE_BEAM` | Los comandantes usan siempre el rayo tractor |
| `AUTO_ESC` | Pulsa sola el botón 2 cada 256 fotogramas (el emulador no lo tiene) |
| `SC_TEST` | Pone un puntaje de prueba al terminar, para probar la tabla de puntajes |

## Probar en el emulador

`tools/emu.py` maneja una instancia propia del emulador (puertos 8091 y 4091, tarjeta SD en `build/`):

```bash
python tools/emu.py start
python tools/emu.py run output/rafaga.bin
python tools/emu.py shot pantalla.png
```

El emulador es muy útil, pero no es idéntico a la placa. Un caso conocido: el carácter `_` sale vacío
en el emulador y como un patrón rayado en la FPGA (su fuente de texto es la del C64 y no lo trae igual).

## Subirlo a la placa

El monitor de la placa recibe el programa por UART con XMODEM. `tools/subir.py` lo hace todo:
manda una `q` (el juego reacciona y vuelve al monitor), transfiere y ejecuta.

```bash
python tools/subir.py COM5 output/rafaga.bin
```

Necesita `pyserial` y `xmodem` (`pip install pyserial xmodem`). Con `--no-run` sólo carga el programa.

## Estructura

| Ruta | Contenido |
|---|---|
| `src/main.s` | Arranque, estados (título, etapa, juego, fin, resultados, nombre, demo) y bucle principal |
| `src/enemy.s` | Entradas, picadas, rayo tractor, balas enemigas, colisiones, explosiones, piloto de la demo |
| `src/player.s` | Nave del jugador, alabeo, disparos y barrera |
| `src/power.s`, `src/boss.s`, `src/sdgfx.s` | Cápsulas de mejora, jefes y lectura de los archivos de la SD |
| `src/naves.s`, `src/escuadra.s` | Dibujo de las naves desde la PSRAM y qué naves trae cada etapa |
| `src/amb.s`, `tools/ambientes.py` | Ambientes de fondo por fase (maquetas: `python tools/fondos.py`) |
| `tools/jefes.py` | Dibujo de los jefes (`python tools/jefes.py` genera la lámina de `docs/`) |
| `src/form.s` | La formación como tiles del fondo y su «respiración» |
| `src/stars.s`, `src/nebula.s` | Estrellas con paralaje y degradado del fondo |
| `src/fx.s` | Título animado, explosiones y destellos |
| `src/sound.s` | Motor de sonido: efectos, música y filtro del SID |
| `src/hud.s`, `src/record.s` | Marcador y tabla de puntajes en la SD |
| `src/video.s`, `src/input.s`, `src/hardware.s`, `src/tables.s` | Vídeo, entrada, registros de la placa y tablas |
| `tools/gfx.py` | Genera todo el arte (naves, explosiones, letras, paletas) |
| `tools/paths.py` | Genera las trayectorias de entrada y de picada |
| `tools/snd.py` | Genera las canciones y la tabla de notas |
| `tools/emu.py`, `tools/subir.py` | Emulador y subida a la placa |
| `PLAN.md` | Plan de trabajo y estado |

## Cómo está hecho

- **Render híbrido**: los enemigos en formación son tiles del fondo (cada nave son 2×2 tiles), así que
  los 40 no gastan sprites; las naves que vuelan son sprites de 16×16 formados por cuatro sprites.
  Los 48 sprites del hardware se reparten entre jugador, balas, naves en vuelo, rayo y efectos.
- **Orientaciones por rotación**: las naves son polígonos que se giran y se rasterizan con
  sobremuestreo, así que cada orientación sale limpia sin dibujar poses a mano.
- **Tablas de scroll por línea**: dan el paralaje de estrellas, la respiración de la formación y el
  recorte de las bandas de pantalla. Sólo se escriben al empezar el VBLANK.
- **Sonido**: tres voces. Con música de juego, ésta ocupa una y los efectos usan las otras dos, con
  prioridades para que el disparo no lo tapen las explosiones.
- **Persistencia**: la tabla de puntajes usa la ROM API del monitor (MicroFS) y un archivo de 40 bytes
  con suma de comprobación.

## Memoria

El código va de `$0800` a `$75FF` y las variables de `$7600` a `$7EFF`.

**Tres archivos:** junto a `RAFAGA.BIN` hay que copiar en la misma carpeta de la SD
`output/RAFAGA.NAV` (las naves; sin él el juego avisa y vuelve al monitor) y `output/RAFAGA.GFX`
(jefes y fondos; sin él se juega sin jefes ni cambios de fondo). Las naves se guardan en la PSRAM de
la placa y se copian al vídeo según hacen falta, así que requiere un core con PSRAM (fase 25).
La página cero del juego es
`$28`-`$EF`. La RAM no se borra al arrancar: todo el estado se inicializa en el código.

## Estado

Probado en el emulador y cargado en la placa. Pendientes: bonus de precisión al final de cada etapa,
ondas de entrada al empezar etapa, parpadeo de estrellas y ajuste fino de dificultad jugando en la placa.
