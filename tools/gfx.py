#!/usr/bin/env python3
"""Genera build/gfx.inc: patrones de fondo y de sprite y paletas de Ráfaga.

Todo el arte es propio y procedural: las naves son polígonos que se giran y se
rasterizan a 16x16 con sobremuestreo, así que cada orientación sale limpia sin
dibujar a mano 16 poses. Colores: 0 transparente, 1 sombra/contorno, 2 medio,
3 luz. Uso: gfx.py build/gfx.inc  (con --png DIR vuelca hojas de vista previa).
"""
import math
import random
import sys

# ---------------------------------------------------------------- raster ----
N = 16
SS = 4


def dentro(pt, poly):
    x, y = pt
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def gira(poly, phi):
    """Gira de 'mirando abajo' (0,1) hacia la derecha un ángulo phi."""
    s, c = math.sin(phi), math.cos(phi)
    return [(x * c + y * s, -x * s + y * c) for x, y in poly]


def raster(capas, phi=0.0, contorno=True, umbral=0.42):
    """capas: lista de (color, polígono) de atrás a delante. -> 16x16 de 0-3."""
    capas = [(col, gira(p, phi)) for col, p in capas]
    g = [[0] * N for _ in range(N)]
    for j in range(N):
        for i in range(N):
            cnt = [0, 0, 0, 0]
            for sj in range(SS):
                for si in range(SS):
                    px = (i + (si + .5) / SS - N / 2) / (N / 2)
                    py = (j + (sj + .5) / SS - N / 2) / (N / 2)
                    top = 0
                    for col, p in capas:
                        if dentro((px, py), p):
                            top = col
                    cnt[top] += 1
            cub = SS * SS - cnt[0]
            if cub / (SS * SS) >= umbral:
                g[j][i] = max(range(1, 4), key=lambda k: cnt[k])
    if contorno:
        h = [r[:] for r in g]
        for j in range(N):
            for i in range(N):
                if g[j][i] == 0:
                    for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        a, b = j + dj, i + di
                        if 0 <= a < N and 0 <= b < N and g[a][b]:
                            h[j][i] = 1
        g = h
    return g


def espejo(pts):
    return [(-x, y) for x, y in reversed(pts)]


def simetrica(mitad):
    """Polígono simétrico: mitad derecha de arriba abajo + su espejo."""
    return mitad + espejo(mitad)


# ----------------------------------------------------------------- naves ----
def interceptor(flap):
    a = 0.0 if flap == 0 else 0.16
    ala = simetrica([(0.0, 0.92), (0.30, 0.1 + a), (0.88, -0.55 + a), (0.62, -0.78), (0.18, -0.42)])
    cuerpo = simetrica([(0.0, 0.95), (0.2, 0.2), (0.24, -0.5), (0.0, -0.8)])
    luz = simetrica([(0.0, 0.62), (0.09, 0.28), (0.0, 0.0)])
    punta = [(0.0, 0.5), (0.12, -0.18), (0.0, -0.52), (-0.12, -0.18)]
    return [(1, ala), (2, cuerpo), (3, luz), (1, punta)]


def escolta(flap):
    a = 0.0 if flap == 0 else 0.18
    pinza = [(0.30, 0.95), (0.66 + a, 0.45), (0.86, -0.15), (0.56, -0.74), (0.36, -0.3), (0.50, 0.12), (0.34, 0.5)]
    pinza_i = espejo([(-x, y) for x, y in pinza])
    cuerpo = simetrica([(0.0, 0.62), (0.34, 0.1), (0.36, -0.5), (0.0, -0.82)])
    ojo = simetrica([(0.0, 0.34), (0.15, 0.04), (0.0, -0.18)])
    return [(1, pinza), (1, [(-x, y) for x, y in pinza]), (2, cuerpo), (3, ojo)]


def comandante(flap):
    a = 0.0 if flap == 0 else 0.12
    cuerno = [(0.2, -0.3), (0.74, -0.96 + a), (0.5, -0.1), (0.46, 0.2)]
    ala = simetrica([(0.0, 0.7), (0.5, 0.3), (0.98, -0.2 + a), (0.8, -0.55), (0.4, -0.5)])
    cuerpo = simetrica([(0.0, 0.92), (0.48, 0.28), (0.52, -0.42), (0.0, -0.7)])
    cresta = simetrica([(0.0, 0.5), (0.2, 0.02), (0.0, -0.4)])
    ojos = [(0.1, 0.2), (0.34, 0.06), (0.28, 0.0), (0.06, 0.1)]
    return [(1, cuerno), (1, [(-x, y) for x, y in cuerno]), (1, ala), (2, cuerpo), (3, cresta),
            (3, ojos), (3, [(-x, y) for x, y in ojos])]


def jugador(llama):
    """Mirando ARRIBA (nariz en -y)."""
    ala = simetrica([(0.0, -0.95), (0.22, -0.1), (0.95, 0.72), (0.78, 0.9), (0.3, 0.55)])
    casco = simetrica([(0.0, -0.98), (0.24, -0.2), (0.28, 0.6), (0.0, 0.78)])
    cabina = simetrica([(0.0, -0.62), (0.1, -0.3), (0.0, 0.05)])
    acento = [(0.34, 0.2), (0.88, 0.76), (0.7, 0.86), (0.32, 0.5)]
    capas = [(1, ala), (2, casco), (3, cabina), (2, acento), (2, [(-x, y) for x, y in acento])]
    # la tobera (llama) va aparte, en la parte baja
    f = 0.88 if llama == 0 else 1.0
    capas.append((3, simetrica([(0.0, f), (0.13, 0.76), (0.0, 0.66)])))
    return capas


# ------------------------------------------------- jugador en 3D (con alabeo) ----
# Modelo de caras planas en 3D (x derecha, y abajo, z hacia el espectador). Se gira
# alrededor del eje longitudinal (alabeo), se descartan las caras traseras, se ordenan
# por profundidad y se sombrean con una luz arriba a la izquierda: así cada inclinación
# se ve como un volumen y no como un dibujo plano. Color 1 = sombra, 2 = medio, 3 = luz.
def _mod_jugador():
    def esp(p):                                  # espejo en x (invierte el orden)
        return [(-x, y, z) for x, y, z in reversed(p)]
    caras = []                                   # (polígono 3D, color fijo o 0 = sombreado)
    # morro y fuselaje (arista dorsal elevada)
    N, T, R = (0.0, -1.0, 0.04), (0.0, -0.12, 0.34), (0.0, 0.72, 0.26)
    bl, br = (-0.30, -0.10, 0.0), (0.30, -0.10, 0.0)
    cl, cr = (-0.36, 0.70, 0.0), (0.36, 0.70, 0.0)
    caras += [([N, T, bl], 0), ([N, br, T], 0), ([T, R, cl, bl], 0), ([T, br, cr, R], 0)]
    # alas en flecha con ligero diedro
    ad = [(0.20, -0.02, 0.02), (0.98, 0.78, -0.08), (0.80, 0.94, -0.08), (0.28, 0.58, 0.02)]
    caras += [(ad, 0), (esp(ad), 0)]
    # puntas de ala, color de acento
    pd = [(0.74, 0.50, -0.05), (0.98, 0.78, -0.08), (0.80, 0.94, -0.08), (0.64, 0.74, -0.05)]
    caras += [(pd, 3), (esp(pd), 3)]
    # deriva doble en la cola (planos verticales)
    fd = [(0.38, 0.30, 0.0), (0.38, 0.84, 0.0), (0.41, 0.90, 0.46), (0.41, 0.50, 0.40)]
    caras += [(fd, 0), (esp(fd), 0)]
    # cabina
    cab = [(0.0, -0.64, 0.14), (0.10, -0.28, 0.33), (0.0, 0.06, 0.37), (-0.10, -0.28, 0.33)]
    caras += [(cab, 3)]
    return caras


def jugador3d(roll, llama):
    """roll en radianes (+ = alabeo a la derecha). Devuelve capas para raster()."""
    s, c = math.sin(roll), math.cos(roll)
    luz = (-0.45, -0.35, 0.82)
    ln = math.sqrt(sum(v * v for v in luz))
    luz = tuple(v / ln for v in luz)
    lista = []
    for pol, fijo in _mod_jugador():
        r = [(x * c + z * s, y, -x * s + z * c) for x, y, z in pol]
        # normal por el producto vectorial de dos aristas
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = r[0], r[1], r[2]
        ux, uy, uz = bx - ax, by - ay, bz - az
        vx, vy, vz = cx - ax, cy - ay, cz - az
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        nn = math.sqrt(nx * nx + ny * ny + nz * nz) or 1
        nx, ny, nz = nx / nn, ny / nn, nz / nn
        if nz < 0:
            nx, ny, nz = -nx, -ny, -nz            # la cara visible siempre mira al espectador
            if fijo == 0 and abs(nz) < 0.05:
                continue
        if nz < 0.04:
            continue                              # de canto: no aporta
        d = nx * luz[0] + ny * luz[1] + nz * luz[2]
        col = fijo or (3 if d > 0.90 else 2 if d > 0.50 else 1)
        prof = sum(p[2] for p in r) / len(r)
        lista.append((prof, col, [(p[0] * 0.92, p[1] * 0.80 - 0.07) for p in r]))
    lista.sort(key=lambda t: t[0])
    f = 0.92 if llama == 0 else 1.04
    capas = [(3, [(-0.14, 0.62), (0.0, f + 0.04), (0.14, 0.62)])]   # llama, detrás del casco
    capas += [(c, p) for _, c, p in lista]
    return capas



# ------------------------------------------------------------- utilidades ----
def planos(g8):
    """Rejilla 8x8 de 0-3 -> 16 bytes intercalados (plano0, plano1 por fila)."""
    out = []
    for r in g8:
        p0 = sum(((r[k] >> 0) & 1) << (7 - k) for k in range(8))
        p1 = sum(((r[k] >> 1) & 1) << (7 - k) for k in range(8))
        out += [p0, p1]
    return out


def cuadrantes(g):
    """16x16 -> [TL, TR, BL, BR] de 8x8."""
    q = []
    for oj in (0, 8):
        for oi in (0, 8):
            q.append([[g[oj + j][oi + i] for i in range(8)] for j in range(8)])
    return q


def parse8(txt):
    filas = [f for f in txt.strip().split("\n")]
    return [[0 if c == "." else int(c) for c in f.strip()] for f in filas]


spr = {}   # índice -> 16 bytes
bg = {}    # índice(0-511) -> 16 bytes
consts = []


def const(n, v):
    consts.append("%s = %d" % (n, v))


# --- sprites -------------------------------------------------------------
# 0-3 y 4-7: jugador (llama A y B); 8 bala jugador; 9-11 balas enemigas
for fr in range(2):
    g = raster(jugador3d(0.0, fr), 0.0)
    for q, c in enumerate(cuadrantes(g)):
        spr[fr * 4 + q] = planos(c)
const("S_JUG", 0)
const("S_JUG_B", 4)
# alabeo: izquierda fuerte, izquierda suave, derecha suave, derecha fuerte (x 2 llamas)
ROLLS = (-0.95, -0.5, 0.5, 0.95)
for k, rr in enumerate(ROLLS):
    for fr in range(2):
        for q, c in enumerate(cuadrantes(raster(jugador3d(rr, fr), 0.0))):
            spr[214 + k * 8 + fr * 4 + q] = planos(c)
const("S_ALAB", 214)

bala = """
...33...
..2332..
..2332..
..2332..
..2332..
..2332..
...22...
........
"""
spr[8] = planos(parse8(bala))
const("S_BALA", 8)
spr[9] = planos(parse8("""
........
...22...
..2332..
.233332.
.233332.
..2332..
...22...
........
"""))
spr[10] = planos(parse8("""
........
...33...
..3223..
.322223.
.322223.
..3223..
...33...
........
"""))
spr[11] = planos(parse8("""
........
........
...22...
..2332..
..2332..
...22...
........
........
"""))
const("S_EBALA", 9)
const("S_EBALB", 10)
const("S_EBALC", 11)

# estrellas (12-19): píxeles sueltos de distintas luces, para sprites
rnd = random.Random(7)
for k in range(8):
    g8 = [[0] * 8 for _ in range(8)]
    for _ in range(2 + k % 3):
        g8[rnd.randrange(8)][rnd.randrange(8)] = 1 + (k + _) % 3
    spr[12 + k] = planos(g8)
const("S_ESTR", 12)

# barrera (20-27): halo de 32x32 (4 sprites con SCALE2X). En vez de un anillo duro es un
# resplandor: la intensidad cae suave a ambos lados del borde y se pasa a los 3 tonos con
# tramado ordenado 2x2, así el pixel grueso se funde. Dos variantes con el brillo girado.
BAYER = ((0.0, 0.5), (0.75, 0.25))


def halo(var):
    a0 = math.radians(215 + 160 * var)
    ss = 6
    g = [[0] * 16 for _ in range(16)]
    for j in range(16):
        for i in range(16):
            acc = 0.0
            for sj in range(ss):
                for si in range(ss):
                    x = (i + (si + .5) / ss - 8) / 8
                    y = (j + (sj + .5) / ss - 8) / 8
                    r = math.hypot(x, y)
                    d = r - 0.84
                    sg = 0.10 if d > 0 else 0.20
                    v = math.exp(-(d / sg) ** 2)
                    th = math.atan2(y, x)
                    v *= 0.55 + 0.75 * max(0.0, math.cos(th - a0)) ** 3 \
                        + 0.35 * max(0.0, math.cos(th - a0 - math.pi)) ** 6
                    acc += v
            v = acc / (ss * ss) + (BAYER[j & 1][i & 1] - 0.4) * 0.16
            g[j][i] = 3 if v > 0.78 else 2 if v > 0.42 else 1 if v > 0.17 else 0
    return g


for var in range(2):
    for q, c in enumerate(cuadrantes(halo(var))):
        spr[20 + var * 4 + q] = planos(c)
const("S_ESC", 20)

# naves enemigas: base 32, ((tipo*2+anim)*5 + k)*4 + cuadrante
BASE_NAVE = 32
tipos = [interceptor, escolta, comandante]
hojas = {}
for t, fn in enumerate(tipos):
    for an in range(2):
        for k in range(5):
            g = raster(fn(an), math.radians(22.5 * k))
            hojas[(t, an, k)] = g
            base = BASE_NAVE + ((t * 2 + an) * 5 + k) * 4
            for q, c in enumerate(cuadrantes(g)):
                spr[base + q] = planos(c)
const("S_NAVE", BASE_NAVE)

# explosiones (6 cuadros x 4): 152-175
BASE_EXP = 152


def explosion(f):
    r = random.Random(100 + f)
    g = [[0] * N for _ in range(N)]
    rad = 1.5 + f * 1.45
    for j in range(N):
        for i in range(N):
            d = math.hypot(i - 7.5, j - 7.5)
            v = 0
            if f < 5:
                if d < rad * 0.55:
                    v = 3
                elif d < rad:
                    v = 2 if (i + j + f) % 3 else 3
            # esquirlas
            if rad * 0.6 < d < rad * 1.25 + 1 and r.random() < 0.28 - f * 0.03:
                v = max(v, 1 + r.randrange(2))
            if f == 5 and d > 5 and r.random() < 0.09:
                v = 1
            g[j][i] = v
    return g


for f in range(6):
    for q, c in enumerate(cuadrantes(explosion(f))):
        spr[BASE_EXP + f * 4 + q] = planos(c)
const("S_EXP", BASE_EXP)

# dígitos para puntuaciones flotantes (176-185): tipografía 5x7 propia
DIG = ["01110 10001 10011 10101 11001 10001 01110", "00100 01100 00100 00100 00100 00100 01110",
       "01110 10001 00001 00110 01000 10000 11111", "11110 00001 00001 01110 00001 00001 11110",
       "00010 00110 01010 10010 11111 00010 00010", "11111 10000 11110 00001 00001 10001 01110",
       "00110 01000 10000 11110 10001 10001 01110", "11111 00001 00010 00100 01000 01000 01000",
       "01110 10001 10001 01110 10001 10001 01110", "01110 10001 10001 01111 00001 00010 01100"]
for d, s in enumerate(DIG):
    g8 = [[0] * 8 for _ in range(8)]
    for j, fila in enumerate(s.split()):
        for i, ch in enumerate(fila):
            if ch == "1":
                g8[j][i + 1] = 3
    spr[176 + d] = planos(g8)
const("S_DIG", 176)

# letras grandes del título (190-205): R A F G, 16x16 cada una (se dibujan al doble)
LET = {
    "R": "11110 10001 10001 11110 10100 10010 10001",
    "A": "01110 10001 10001 11111 10001 10001 10001",
    "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01111 10000 10000 10011 10001 10001 01111",
}
for li, ch in enumerate("RAFG"):
    filas = LET[ch].split()
    g = [[0] * 16 for _ in range(16)]
    for j in range(14):
        for i in range(15):
            if filas[j // 2][i // 3] == "1":
                g[j + 1][i] = 3 if j < 7 else 2
    # contorno
    base = [r[:] for r in g]
    for j in range(16):
        for i in range(16):
            if base[j][i] == 0:
                for dj in (-1, 0, 1):
                    for di in (-1, 0, 1):
                        y, x = j + dj, i + di
                        if 0 <= y < 16 and 0 <= x < 16 and base[y][x] in (2, 3):
                            g[j][i] = 1
    for q, c in enumerate(cuadrantes(g)):
        spr[190 + li * 4 + q] = planos(c)
const("S_LETRA", 190)

# rayo tractor (206-213): trapecio de 16x16 (se dibuja al doble = 32x32), 2 cuadros
for fr in range(2):
    g = [[0] * 16 for _ in range(16)]
    for j in range(16):
        hw = 3.5 + j * 0.30
        for i in range(16):
            d = abs(i - 7.5)
            if d <= hw:
                if d > hw - 1.0:
                    g[j][i] = 1
                else:
                    g[j][i] = 3 if ((j + fr * 2) // 2) % 2 == 0 else 2
    for q, c in enumerate(cuadrantes(g)):
        spr[206 + fr * 4 + q] = planos(c)
const("S_RAYO", 206)

# --- fondo ----------------------------------------------------------------
# 128-139: formación en pantalla (tipo*4+q), se refrescan con FORM_A/FORM_B
FORM_SRC = [[], []]
for an in range(2):
    for t in range(3):
        for q, c in enumerate(cuadrantes(hojas[(t, an, 0)])):
            FORM_SRC[an] += planos(c)
            if an == 0:
                bg[128 + t * 4 + q] = planos(c)
const("T_FORM", 128)
# 140-143: icono de vida (nave del jugador)
for q, c in enumerate(cuadrantes(raster(jugador(0), 0.0))):
    bg[140 + q] = planos(c)
const("T_VIDA", 140)
bg[152] = planos([[0] * 8 for _ in range(8)])
const("T_VACIO", 152)
for f in range(6):
    for q, c in enumerate(cuadrantes(explosion(f))):
        bg[176 + f * 4 + q] = planos(c)
const("T_EXP", 176)
r2 = random.Random(31)
for k in range(16):
    g8 = [[0] * 8 for _ in range(8)]
    n = (0, 1, 1, 1, 2, 2, 3, 0, 1, 2, 1, 0, 1, 2, 1, 1)[k]
    for _ in range(n):
        g8[r2.randrange(8)][r2.randrange(8)] = (1, 1, 2, 2, 3)[r2.randrange(5)]
    bg[160 + k] = planos(g8)
const("T_ESTR", 160)
# 200-207: estrella de un píxel a cada una de las 8 alturas (para las que caen en la banda de la formación)
for yo in range(8):
    g8 = [[0] * 8 for _ in range(8)]
    g8[yo][3] = 2
    bg[200 + yo] = planos(g8)
const("T_CAE", 200)

# --- paletas (RGB444) -----------------------------------------------------
def rgb(h):
    return int(h, 16)


PAL_BG = {
    0: ["000", "88C", "4CF", "FFF"],        # texto blanco/cian
    1: ["000", "611", "E52", "FC4"],        # interceptor
    2: ["000", "136", "3BF", "CFF"],        # escolta
    3: ["000", "113", "35A", "000"],        # estrellas tenues (c3 = fondo)
    4: ["000", "142", "3D6", "FE6"],        # comandante intacto
    5: ["000", "513", "C3B", "FAF"],        # comandante dañado
    6: ["000", "668", "FD9", "FFF"],        # estrellas vivas
    7: ["000", "A12", "EEF", "F92"],        # iconos del jugador y texto ámbar
}
PAL_SP = {
    0: ["000", "814", "F93", "FFD"],        # jugador: sombra granate, naranja, luz crema
    1: ["000", "611", "E52", "FC4"],        # interceptor
    2: ["000", "136", "3BF", "CFF"],        # escolta
    3: ["000", "142", "3D6", "FE6"],        # comandante
    4: ["000", "513", "C3B", "FAF"],        # comandante dañado
    5: ["000", "A12", "F63", "FDA"],        # balas enemigas
    6: ["000", "668", "FD9", "FFF"],        # balas del jugador y estrellas
    7: ["000", "811", "F82", "FF9"],        # explosiones
}
# sombras de jugador: color 1 ámbar-oscuro, 2 marfil, 3 acento; ver arriba
pal = []
for p, cols in PAL_BG.items():
    base = p * 4 if p < 4 else 32 + (p - 4) * 4
    for c, h in enumerate(cols):
        pal.append((base + c, rgb(h)))
for p, cols in PAL_SP.items():
    base = 16 + p * 4 if p < 4 else 48 + (p - 4) * 4
    for c, h in enumerate(cols):
        pal.append((base + c, rgb(h)))
pal.append((15, 0x002))         # BG_COLOR: negro azulado


def vista(dirpng):
    from PIL import Image
    esc = 6
    P = {0: [(0, 0, 0), (170, 17, 34), (238, 238, 255), (255, 153, 34)],
         1: [(0, 0, 0), (102, 17, 17), (238, 85, 34), (255, 204, 68)],
         2: [(0, 0, 0), (17, 51, 102), (51, 187, 255), (204, 255, 255)],
         3: [(0, 0, 0), (17, 68, 34), (51, 221, 102), (255, 238, 102)],
         7: [(0, 0, 0), (130, 20, 20), (255, 136, 34), (255, 255, 153)]}
    img = Image.new("RGB", (16 * esc * 10, 16 * esc * 5), (10, 12, 24))
    pix = img.load()

    def pon(g, cx, cy, pal):
        for j in range(16):
            for i in range(16):
                for a in range(esc):
                    for b in range(esc):
                        pix[cx * 16 * esc + i * esc + a, cy * 16 * esc + j * esc + b] = P[pal][g[j][i]]
    for t in range(3):
        for an in range(2):
            for k in range(5):
                pon(hojas[(t, an, k)], an * 5 + k, t, t + 1)
    for f in range(6):
        pon(explosion(f), f, 3, 7)
    pon(raster(jugador(0), 0.0), 0, 4, 0)
    pon(raster(jugador(1), 0.0), 1, 4, 0)
    img.save(dirpng + "/naves.png")


SIN = [int(round(127 * math.sin(2 * math.pi * i / 256))) & 255 for i in range(256)]


ATAN = [int(round(math.atan(i / 64.0) * 256 / (2 * math.pi))) for i in range(65)]


# degradado de cielo (nebulosa) por interrupción de línea: color de fondo cada 8 líneas.
# Cada banda difiere de la anterior en un solo canal y un solo nivel (la mínima diferencia
# posible con 4 bits por canal): azul noche arriba, violeta a media altura, azul verdoso abajo.
NCIELO = 30
CIELO = []
_q = None
for i in range(NCIELO):
    t = i / (NCIELO - 1)
    obj = (1.3 * math.sin(math.pi * t),             # rojo: un toque a media altura
           2.6 * t,                                 # verde: sube hacia abajo
           2.0 + 3.0 * t)                           # azul: de noche a algo más claro
    if _q is None:
        _q = [int(round(v)) for v in obj]
    else:
        err = [obj[k] - _q[k] for k in range(3)]
        k = max(range(3), key=lambda j: abs(err[j]))
        if abs(err[k]) > 0.5:
            _q[k] += 1 if err[k] > 0 else -1
    CIELO.append((4 + i * 8, (_q[1] << 4) | _q[2], _q[0]))


def main():
    out = list(consts)
    out.append("N_CIELO = %d" % NCIELO)
    out.append(".macro GFX_CIELO_L")
    out.append("  .byte " + ",".join(str(c[0]) for c in CIELO))
    out.append(".endmacro")
    out.append(".macro GFX_CIELO_LO")
    out.append("  .byte " + ",".join(str(c[1]) for c in CIELO))
    out.append(".endmacro")
    out.append(".macro GFX_CIELO_HI")
    out.append("  .byte " + ",".join(str(c[2]) for c in CIELO))
    out.append(".endmacro")
    out.append(".macro GFX_ATAN")
    out.append("  .byte " + ",".join(map(str, ATAN[:33])))
    out.append("  .byte " + ",".join(map(str, ATAN[33:])))
    out.append(".endmacro")
    out.append(".macro GFX_SIN")
    for i in range(0, 256, 16):
        out.append("  .byte " + ",".join(map(str, SIN[i:i + 16])))
    out.append(".endmacro")
    for an in range(2):
        out.append(".macro GFX_FORM_%s" % "AB"[an])
        for i in range(0, 192, 16):
            out.append("  .byte " + ",".join(map(str, FORM_SRC[an][i:i + 16])))
        out.append(".endmacro")
    out.append(".macro GFX_PAL")
    for e, v in pal:
        out.append("  .byte %d,$%02X,$%02X" % (e, v & 0xFF, v >> 8))
    out.append("  .byte $FF")
    out.append(".endmacro")
    out.append(".macro GFX_BG")
    for i in sorted(bg):
        out.append("  .byte %d,%d,%s" % (i >> 8, i & 255, ",".join(map(str, bg[i]))))
    out.append("  .byte $FF")
    out.append(".endmacro")
    out.append(".macro GFX_SPR")
    for i in sorted(spr):
        out.append("  .byte 0,%d,%s" % (i, ",".join(map(str, spr[i]))))
    out.append("  .byte $FF")
    out.append(".endmacro")
    open(sys.argv[1], "w").write("\n".join(out) + "\n")
    if "--png" in sys.argv:
        vista(sys.argv[sys.argv.index("--png") + 1])


main()
