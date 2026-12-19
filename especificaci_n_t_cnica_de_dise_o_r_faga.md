# Especificación Técnica: Ráfaga

## 1. Propósito y enfoque

Este documento define de forma autosuficiente la mecánica, la estructura de estados, las trayectorias, las reglas de colisión, la dirección de arte y la progresión de un videojuego de disparos vertical en arena espacial llamado **Ráfaga**. Está redactado en términos puramente mecánicos, visuales y matemáticos para que pueda implementarse sobre cualquier arquitectura personalizada (motor propio, *game loop* de paso fijo o variable, *ECS*, *state machine*, etc.) sin depender de activos o referencias externas.

## 2. Arquitectura recomendada y ciclo principal (*Game Loop*)

### 2.1. Paso de simulación

* Utilizar un **paso fijo (`FIXED_DT`)** (por ejemplo, `1/60` s o `16.6667` ms) con acumulación de tiempo real (`accumulator`), evitando que la física o las trayectorias dependan del *framerate* de renderizado.

* Separar estrictamente:

  1. **Lectura de entrada** (*Input buffer* / estado de controles).

  2. **Actualización de simulación** (movimiento, trayectorias, *spawns*, disparos, colisiones, puntuación, estados de oleada).

  3. **Renderizado** (lectura de posiciones interpoladas o actuales, partículas, HUD).

### 2.2. Entidades principales

* **Jugador (`Player`)**: nave controlable en el eje horizontal inferior, con capacidad de disparo dual, estado invulnerable temporal al aparecer y mecánica de captura/rescate opcional.

* **Enemigo (`Enemy`)**: entidad hostil clasificada por arquetipos (Escolta, Interceptor, Comandante). Alterna entre **entrada por spline/trayectoria**, **formación** y **ataque en picada/curva**.

* **Proyectil (`Projectile`)**: bala de jugador o proyectil enemigo. Tiene posición, velocidad, daño, facción (`PLAYER` | `ENEMY`) y tiempo de vida máximo.

* **Haz Tractor (`TractorBeam`)**: volumen o zona de efecto proyectada hacia abajo por un enemigo tipo Comandante durante un estado de captura específico.

* **Nave Capturada / Aliada (`CapturedShip` / `TwinShip`)**: estado especial de una nave del jugador capturada por un Comandante, que puede recuperarse destruyendo al captor para activar disparo doble lateral.

* **Efecto Visual / Partícula (`Effect`)**: explosiones, estelas, destellos de impacto y textos flotantes de puntaje.

## 3. Espacio de juego, coordenadas y controles

### 3.1. Sistema de coordenadas

* Definir un espacio lógico virtual fijo (por ejemplo, `224 x 288` o `448 x 576` manteniendo proporción vertical aproximada `7:9`), escalable a la ventana o pantalla destino.

* Origen `(0, 0)` en la esquina superior izquierda; `+X` hacia la derecha y `+Y` hacia abajo.

* Definir márgenes jugables laterales (`MIN_X`, `MAX_X`) y línea base del jugador (`PLAYER_Y`).

### 3.2. Controles del jugador

* **Mover izquierda / derecha**: desplazamiento horizontal continuo a velocidad `PLAYER_SPEED` (ej. `120` px/s en espacio lógico de `224` px).

* **Disparar**: genera proyectil(es) hacia `-Y` (`vy < 0`). Debe respetar un límite de proyectiles activos simultáneos en pantalla (por ejemplo, máximo `2` disparos activos por nave operativa, o `4` si opera en modo dual) y un *cooldown* mínimo de cadencia para premiar la precisión.

## 4. Cantidad de enemigos, lanzamiento y formación

### 4.1. Cantidad de enemigos por oleada

* **Oleada regular estándar**: `40` enemigos distribuidos en una grilla de formación de `10` columnas $\times$ `5` filas (con slots vacíos o distribución por filas como referencia base):

  * **Fila 0 (superior)**: `4` Comandantes (centrados, ej. columnas `3, 4, 5, 6`).

  * **Fila 1**: `8` Escoltas (ej. columnas `1` a `8`).

  * **Fila 2**: `8` Escoltas (ej. columnas `1` a `8`).

  * **Fila 3**: `10` Interceptores (columnas `0` a `9`).

  * **Fila 4 (inferior)**: `10` Interceptores (columnas `0` a `9`).

  * *Nota de diseño*: si se usa la distribución `4 + 8 + 8 + 10 + 10`, el total en grilla es `40` enemigos. Si se completan todas las columnas de filas `1..4` (`4 + 10 + 10 + 10 + 10`), el total llega a `44`. Elegir un tamaño fijo (`40` o `44`) y mantenerlo constante en todas las oleadas regulares.

* **Oleada de desafío (*Challenging Stage*)**: `40` enemigos divididos en `5` grupos coreografiados de `8` enemigos cada uno, sin formación persistente ni disparos enemigos.

### 4.2. Cómo se lanzan los enemigos (secuencia de entrada)

* Cada oleada regular se divide en **5 sub-oleadas / escuadrones de entrada (`8` enemigos por escuadrón)** que entran en orden secuencial:

  1. **Escuadrón 1**: `4` Comandantes + `4` Escoltas (entran en dos mitades simétricas desde izquierda y derecha).

  2. **Escuadrón 2**: `8` Escoltas (trayectoria curva hacia las posiciones centrales/laterales de filas medias).

  3. **Escuadrón 3**: `8` Escoltas/Interceptores (entrada desde flanco inferior-lateral o superior con giro en bucle).

  4. **Escuadrón 4**: `8` Interceptores (entrada en pareja/columna con curvas cerradas).

  5. **Escuadrón 5**: `8` (o restantes hasta completar `40`/`44`) Interceptores.

* **Cadencia dentro de un escuadrón**: los miembros de un escuadrón aparecen escalonados con un intervalo fijo `SPAWN_STAGGER` (por ejemplo, `0.12`–`0.18` s entre cada nave del mismo grupo) siguiendo la misma curva o su variante simétrica espejo en $X$.

* **Disparador de siguiente escuadrón**: lanzar el siguiente escuadrón cuando:

  * El escuadrón actual ha terminado de *spawnear* y ha transcurrido un tiempo mínimo `WAVE_GROUP_DELAY` (ej. `1.8`–`2.5` s), **o**

  * La cantidad de enemigos vivos restantes en pantalla cae por debajo de un umbral (`ACTIVE_ENEMIES_THRESHOLD`, ej. $\le 6$–`8`), evitando tiempos muertos si el jugador limpia rápido.

* **Lanzamiento de ataques (`DIVING`)**:

  * Una vez que los enemigos llegan a `IN_FORMATION`, un planificador de ataque evalúa cada `ATTACK_INTERVAL` segundos (ej. `1.4` s al inicio) si puede lanzar un ataque.

  * Cada ataque selecciona `1` líder (Comandante, Escolta o Interceptor) y opcionalmente `1` o `2` escoltas adyacentes de la grilla (`1` a `3` naves atacando en conjunto).

  * Respetar un tope `MAX_SIMULTANEOUS_DIVERS` (ej. `2` grupos o hasta `4`–`6` naves en picada a la vez) para que el espacio de esquiva siga siendo legible.

## 5. Arquetipos de enemigos y estados

Cada enemigo opera mediante una máquina de estados finita (*FSM*):

`SPAWNING / ENTERING` $\rightarrow$ `IN_FORMATION` $\rightarrow$ `DIVING / ATTACKING` $\rightarrow$ (`CAPTURING` solo Comandante) $\rightarrow$ `RETURNING` o `DESTROYED`

### 5.1. Arquetipos

1. **Interceptor (básico / ligero)**:

   * Resistencia: `1` impacto.

   * Puntaje base en formación: bajo (ej. `50` pts); en ataque: medio (ej. `100` pts).

   * Comportamiento: entra en escuadrones, se ubica en filas inferiores/medias de la formación y realiza picadas rápidas con curvas suaves hacia la parte inferior.

2. **Escolta (intermedio)**:

   * Resistencia: `1` impacto.

   * Puntaje base en formación: medio (ej. `80` pts); en ataque: alto (ej. `160` pts).

   * Comportamiento: se ubica en filas intermedias; ejecuta trayectorias curvas más amplias y dispara ráfagas o tiros dirigidos/angulados con mayor frecuencia a medida que avanza la oleada.

3. **Comandante (pesado / táctico)**:

   * Resistencia: `2` impactos (el primer impacto puede cambiar su apariencia/estado visual sin destruirlo; el segundo lo destruye).

   * Puntaje base en formación: alto (ej. `150` pts); en ataque: muy alto (ej. `400`–`800` pts, con bonificación si arrastra escoltas).

   * Comportamiento: se ubica en la fila superior. Puede iniciar ataques escoltado por uno o dos enemigos cercanos que replican o acompañan su trayectoria. En oleadas habilitadas, puede activar un **haz tractor** al acercarse a una franja media-baja sobre el jugador.

### 5.2. Formación y oscilación (*breathing*)

* La formación es una grilla lógica de slots `(col, row)` centrada horizontalmente en la mitad superior de la pantalla.

* Mientras los enemigos están en `IN_FORMATION`, la grilla completa realiza un movimiento rítmico de **expansión/contracción horizontal** (*breathing*) gobernado por una función periódica:

  $$
  \Delta x_{\text{form}}(t) = A \cdot \sin(\omega t)
  $$

  donde $A$ es la amplitud de oscilación y $\omega$ la frecuencia angular.

* La posición mundial de un enemigo en formación es:

  $$
  \mathbf{P}_{\text{slot}}(t) = \mathbf{P}_{\text{base}} + (\Delta x_{\text{form}}(t),\, 0)
  $$

### 5.3. Trayectorias de entrada y ataque

* Representar las rutas de entrada y ataque mediante **curvas paramétricas** (Bézier cúbicas encadenadas, *Catmull-Rom splines* o integración de ángulo/velocidad $\mathbf{v} = v(\cos\theta, \sin\theta)$ con $\dot{\theta} = \omega(t)$).

* **Entrada**: cada enemigo sigue una trayectoria desde fuera de los bordes superiores/laterales hasta su slot asignado en la formación. No debe disparar o ser letal antes de completar su tramo inicial si el diseño busca legibilidad, o bien seguir rutas predecibles y limpias.

* **Ataque**: un planificador de oleada/ataque selecciona periódicamente uno o un grupo de enemigos en `IN_FORMATION` (respetando un máximo de atacantes simultáneos) y los transiciona a `DIVING`.

  * Al salir de la zona inferior (`y > MAX_Y + margen`), el enemigo puede reaparecer en la parte superior (`y = MIN_Y - margen`) en estado `RETURNING` para reincorporarse a su slot de formación.

### 5.4. Mecánica de captura y rescate (Comandante)

* Si un Comandante entra en modo `CAPTURING` (cuando el jugador tiene una sola nave y no hay otra nave ya capturada):

  1. Desciende hasta una altura predefinida por encima de `PLAYER_Y` y detiene su avance vertical.

  2. Despliega un **haz tractor** hacia abajo durante un tiempo acotado (`BEAM_DURATION`).

  3. Si el jugador toca el haz (sin estar en invulnerabilidad):

     * El jugador pierde una vida activa, su nave queda capturada vinculada al Comandante, y si le quedan vidas restantes, reaparece una nueva nave en `PLAYER_Y` con invulnerabilidad temporal.

     * Si el Comandante es destruido mientras lleva una nave capturada, la nave capturada se libera y se acopla al jugador como **nave dual/gemela**, duplicando el ancho de disparo y la capacidad ofensiva hasta que se pierda una de las naves.

## 6. Dirección y especificación de arte

El estilo visual debe priorizar **alto contraste sobre fondo oscuro**, **siluetas nítidas y reconocibles a distancia**, y **lectura inmediata de amenazas** (proyectiles, picadas y zonas de captura). Puede realizarse en *pixel art* nítido (*nearest-neighbor*, sin suavizado borroso) o en geometría/vectores estilizados equivalentes sobre el espacio lógico.

### 6.1. Fondo y profundidad espacial

* **Fondo base**: negro profundo (`#05060C` o `#000000`) para maximizar el contraste de naves y disparos.

* **Campo de estrellas en paralaje**: `2` a `3` capas de puntos/estrellas de `1`–`2` px (en *pixel art*) o pequeños destellos desplazándose hacia `+Y`:

  * Capa lejana: velocidad baja (ej. `12`–`20` px/s), tonos apagados/azulados o grises.

  * Capa media/cercana: velocidad media/alta (ej. `35`–`75` px/s), tonos blancos cálidos, ámbar o cian suave.

  * Variación sutil de parpadeo (*twinkle*) sin distraer de los proyectiles.

### 6.2. Paleta cromática por función

* **Jugador**: casco blanco/marfil (`#F4F7FF`) con acentos rojo carmesí (`#E62E3D`) o azul cobalto (`#2D7FF9`) y tobera/propulsor ámbar/naranja (`#FF9F1C`).

* **Disparos del jugador**: trazos verticales brillantes de alta visibilidad (ej. blanco con núcleo amarillo/cian, `2`–`3` px de ancho $\times$ `6`–`10` px de alto) para diferenciarlos claramente de las balas enemigas.

* **Enemigos**:

  * **Interceptor**: silueta ágil de alas en flecha; paleta cálida/naranja-rojo o magenta-rosa con detalles contrastados.

  * **Escolta**: silueta de alas barridas o pinzas; paleta cian/azul eléctrico o verde-azulado con núcleo contrastado.

  * **Comandante**: silueta más ancha, imponente y simétrica (cuernos/mandíbulas superiores); estado intacto (`2` HP) en tono esmeralda/verde-azulado o dorado-púrpura, y estado dañado (`1` HP) en tono variante (ej. púrpura/magenta o rojo-ámbar) para comunicar visualmente que requiere un golpe más.

* **Proyectiles enemigos**: esferas, rombos o núcleos luminosos de `3`–`5` px con halo sutil en rojo/naranja/fucsia, distintos en forma y color al disparo vertical del jugador.

### 6.3. Proporciones, pivotes y orientación de sprites

* **Pivote central**: cada sprite debe tener su origen/pivote en el centro geométrico o centro de masa (`(width/2, height/2)`), salvo proyectiles si se prefiere base/centro.

* **Tamaños de referencia (en espacio lógico `224 x 288`)**:

  * Nave del jugador: ~`16 x 16` px.

  * Enemigos (Interceptor, Escolta, Comandante): ~`16 x 16` px (el Comandante puede tener `16 x 16` o `18 x 16` con mayor masa visual).

  * Separación de grilla de formación: ~`16`–`18` px en $X$ y `14`–`16` px en $Y$ entre centros de slots, dejando aire suficiente entre naves.

* **Rotación durante trayectorias y ataques**:

  * Durante `IN_FORMATION`: orientados hacia el frente (`+Y` hacia abajo, mirando hacia el jugador) con animación cíclica de aleteo/propulsión (`2` *frames* alternados, ej. cada `0.25`–`0.4` s).

  * Durante `ENTERING`, `DIVING` y `RETURNING`: rotar el sprite según el vector de velocidad/dirección de avance para que la nariz de la nave apunte hacia la trayectoria real (con rotación discreta por pasos de ángulo en *pixel art* o rotación suave en vectores).

### 6.4. Haz tractor y nave capturada

* **Haz tractor (`TractorBeam`)**: cono o franja translúcida que se abre desde la parte inferior del Comandante hacia abajo; renderizado con líneas/franjas horizontales o patrón de rejilla animado que avanza hacia `+Y` y pulsa en color (cian/magenta/blanco) mientras está activo.

* **Nave capturada**: se muestra suspendida o escoltada debajo del Comandante captor (`CAPTURING` / escolta de captura) y, al ser rescatada y acoplada al jugador, se renderiza como una segunda nave idéntica al lado izquierdo o derecho (`±16` px en $X$) en la misma línea `PLAYER_Y`.

### 6.5. Animaciones, partículas y retroalimentación visual (*juice*)

* **Explosiones**: secuencia de `4` a `6` *frames* de expansión radial o estallido fragmentado (chispas/esquirlas que se dispersan y desvanecen) acompañada de un breve *hit-stop* opcional (`0.02`–`0.04` s) o *micro-shake* de cámara (`1`–`2` px durante `0.08` s) solo en destrucción del jugador o eventos clave.

* **Parpadeo de invulnerabilidad**: al reaparecer el jugador, alternar visibilidad del sprite (ej. cada `0.05`–`0.08` s) durante `INVULN_DURATION` (ej. `2.0`–`3.0` s).

* **Indicadores flotantes de puntaje**: al destruir enemigos en picada, bonificaciones de captura o premios de etapa de desafío, mostrar brevemente el valor numérico (ej. `150`, `400`, `1000`) ascendiendo suavemente (`-12` a `-20` px/s) durante `0.6`–`0.9` s y desapareciendo.

* **Tipografía y HUD**: fuente *bitmap* o monoespaciada de estilo arcade, alineación estricta a píxel entero (`Math.round(x)`, `Math.round(y)`) al dibujar para evitar artefactos o texto borroso.

## 7. Disparos, colisiones y puntuación

### 7.1. Proyectiles

* **Jugador**: movimiento vertical rápido hacia arriba (`vy < 0`). Al impactar un objetivo válido o salir de pantalla (`y < MIN_Y`), se destruye.

* **Enemigos**: disparan proyectiles hacia abajo o en ángulo hacia la posición aproximada del jugador (`vx, vy`), con velocidad menor que el disparo del jugador para permitir esquiva. Limitar el número total de proyectiles enemigos en pantalla según la dificultad/oleada.

### 7.2. Detección de colisiones

* Usar **AABBs** (*Axis-Aligned Bounding Boxes*) ligeramente más pequeños que el tamaño visual del sprite (*hitbox* permisiva para el jugador, justa para enemigos) para evitar impactos percibidos como injustos.

* Evaluar pares relevantes por frame:

  * `ProyectilJugador` vs `Enemigo` (y vs `NaveCapturada` si está activa como escudo/objetivo).

  * `ProyectilEnemigo` vs `Jugador`.

  * `CuerpoEnemigo` (en `DIVING`/`CAPTURING`/`RETURNING`) vs `Jugador`.

  * `HazTractor` vs `Jugador`.

### 7.3. Sistema de puntuación y bonificaciones

* Sumar puntos al destruir enemigos según su arquetipo y estado (`IN_FORMATION` vs `DIVING`).

* **Bonificación de precisión**: al finalizar cada oleada (o grupo de oleadas), calcular:

  $$
  \text{Precisión} = \frac{\text{Impactos acertados}}{\max(1,\, \text{Disparos realizados})}
  $$

  y otorgar puntos extra si se alcanzan umbrales (por ejemplo, $\ge 50\%$ o $100\%$).

* **Vidas extra**: otorgar una vida adicional al superar umbrales de puntaje configurables (ej. a los `20,000` pts y luego cada `70,000` pts).

## 8. Fases, etapas y aumento de dificultad

### 8.1. Estructura de fases y etapas (*Stages*)

* Organizar el juego en **Etapas/Oleadas (`Stage 1, 2, 3, ...`)**, agrupadas en **Ciclos/Fases** (por ejemplo, cada `4` etapas forma una fase o ciclo de progresión):

  * **Etapas regulares** (ej. `Stage 1, 2, 3`, `5, 6, 7`, etc.): oleadas de combate estándar con formación y ataques.

  * **Etapa de desafío (*Challenging Stage*)** (ej. `Stage 4`, `8`, `12`, ...): oleada especial con `5` grupos de `8` naves sin disparos enemigos ni formación fija, bonificación por grupo (`100` pts $\times$ naves eliminadas en el grupo) y bono de limpieza total (`10,000` pts si se eliminan las `40` naves).

  * **Ciclo / Fase superior**: tras completar una etapa de desafío, inicia el siguiente ciclo (`Ciclo 2`, `Ciclo 3`, ...) con parámetros de dificultad escalados, manteniendo la misma estructura de etapas de forma indefinida hasta `GAME_OVER`.

### 8.2. Cómo aumenta la dificultad

Definir un índice de escalado $d = \max(0,\, \text{Stage} - 1)$ (o basado en el ciclo actual) con topes máximos (*caps*) para mantener el juego jugable y justo:

1. **Cadencia de ataques**: el intervalo entre ataques disminuye progresivamente hasta un piso:

   $$
   \text{ATTACK\_INTERVAL}(d) = \max\bigl(0.45,\; 1.50 - 0.08 \cdot d\bigr)\text{ s}
   $$

2. **Atacantes simultáneos**: el máximo de naves atacando a la vez sube gradualmente hasta un tope (ej. de `2` hasta `6`–`8` según el ciclo).

3. **Velocidad y cantidad de proyectiles enemigos**:

   * Velocidad de proyectil enemigo: aumenta ligeramente con $d$ hasta un límite (ej. de `75` px/s a `135` px/s en espacio lógico de `224` px), siempre por debajo de la velocidad del disparo del jugador.

   * Máximo de proyectiles enemigos simultáneos en pantalla: escala de forma acotada (ej. de `3` en etapas iniciales hasta `8`–`10` en etapas avanzadas).

4. **Agresividad de disparo en picada**: aumenta la probabilidad de que un enemigo dispare durante `DIVING` y el porcentaje de tiros dirigidos hacia la posición actual/predicha del jugador frente a disparos rectos hacia abajo.

5. **Invariantes de control**: la velocidad horizontal del jugador (`PLAYER_SPEED`) y el *cooldown* base de disparo del jugador se mantienen constantes para conservar la memoria muscular.

## 9. Estados globales del juego y HUD

### 9.1. Máquina de estados global

* `TITLE / ATTRACT`: pantalla inicial con título **RÁFAGA**, tabla de puntajes/valores de enemigos, demostración o espera de inicio.

* `STAGE_INTRO`: anuncio breve del número de oleada (`STAGE N`) mientras se prepara la entrada.

* `PLAYING`: simulación activa.

* `STAGE_CLEAR`: resumen de precisión y bonificación de oleada antes de pasar a `STAGE N + 1`.

* `GAME_OVER`: sin vidas restantes; registro de puntaje máximo (*High Score*) y opción de reinicio rápido.

### 9.2. Elementos mínimos de HUD

* **Puntaje actual** (`SCORE`) y **Puntaje máximo** (`HIGH SCORE`).

* **Vidas restantes** representadas como mini-íconos de la nave del jugador.

* **Indicador de oleada** (íconos o número de etapa actual).

## 10. Criterios de aceptación para el agente

1. El bucle principal corre a paso fijo y no rompe trayectorias ni colisiones al cambiar el tamaño de ventana o el *FPS* del monitor.

2. La cantidad de enemigos por oleada (`40` o `44`), la secuencia de `5` escuadrones y los tres arquetipos cumplen con sus estados (`ENTERING`, `IN_FORMATION`, `DIVING`, `RETURNING`) y la formación oscila de forma continua sin desalinear los slots.

3. El jugador puede moverse dentro de `[MIN_X, MAX_X]`, disparar con límite de proyectiles activos y recibir daño/invulnerabilidad de forma consistente.

4. El renderizado respeta proporciones, pivotes, orientación en trayectorias, haz tractor, animaciones y redondeo/nitidez visual sin que la estética interfiera con la legibilidad de disparos y colisiones.

5. La progresión de etapas/fases, el escalado acotado de dificultad, el cálculo de precisión y el ciclo `TITLE -> STAGE_INTRO -> PLAYING -> STAGE_CLEAR -> GAME_OVER` funcionan sin *soft-locks* (por ejemplo, si un enemigo sale de pantalla o es destruido, el contador de enemigos restantes de la oleada siempre llega a `0`).