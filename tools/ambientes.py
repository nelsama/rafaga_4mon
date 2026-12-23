"""Los cinco ambientes de fondo (uno por fase de 4 etapas): colores y decorados.

Los usan gfx.py (los mete en RAFAGA.GFX) y fondos.py (las maquetas). Límites de
la placa: RGB444, cielo con un color cada 8 líneas y, abajo, un decorado de
64 x 8 casillas con un máximo de 80 patrones y una sola paleta de 3 colores.
El ambiente 0 es el original y no tiene decorado.
"""
import math
import random

W = 320
MW = 512                    # ancho del mapa de fondo
ZY, ZH = 152, 64            # zona de decorado: líneas 152-215
PER = 128                   # los decorados se repiten cada PER px
MAXT = 80                   # patrones libres en el banco 0 (176-255)
T_DECO = 176
T_ESTELA = 248              # 8 estrellas alargadas (núcleo)
T_RAYO = 244                # 12 casillas con el relámpago (tormenta)
T_ESTR, T_VACIO = 160, 152


def cielo(a, m, b):
    """30 bandas de 8 líneas entre tres colores RGB444; vecinas casi iguales."""
    out, q = [], None
    for i in range(30):
        t = i / 29
        p, r, u = (a, m, t * 2) if t < .5 else (m, b, t * 2 - 1)
        obj = [int(p[k], 16) + (int(r[k], 16) - int(p[k], 16)) * u for k in range(3)]
        if q is None:
            q = [round(v) for v in obj]
        else:
            err = [obj[k] - q[k] for k in range(3)]
            k = max(range(3), key=lambda j: abs(err[j]))
            if abs(err[k]) > .5:
                q[k] += 1 if err[k] > 0 else -1
        out.append(tuple(v * 17 for v in q))
    return out


# nombre, etapas, cielo, paleta del decorado (y estrellas tenues), paleta viva
AMB = [
    ("ESPACIO PROFUNDO", "1-4", None,
     ["113", "35A", "000"], ["668", "FD9", "FFF"]),
    ("NEBULOSA ROJA", "5-8", cielo("102", "314", "512"),
     ["523", "835", "B47"], ["B68", "FBC", "FFF"]),
    ("ORBITA PLANETARIA", "9-12", cielo("001", "012", "023"),
     ["135", "257", "47A"], ["768", "CDE", "FFF"]),
    ("TORMENTA DE IONES", "13-16", cielo("012", "033", "044"),
     ["145", "277", "4AA"], ["5AB", "CFF", "FFF"]),
    ("NUCLEO GALACTICO", "17-20", cielo("000", "100", "310"),
     ["300", "501", "713"], ["C85", "FD6", "FFC"]),
]

# velocidad de las estrellas (0 mitad, 1 normal, 2 doble), efectos (1 tormenta,
# 2 latido, 4 planeta) y avance del decorado en 1/256 px por cuadro
F_TORMENTA, F_LATIDO, F_PLANETA = 1, 2, 4
MOV = [None, (1, 0, 64), (0, F_PLANETA, 110), (1, F_TORMENTA, 130), (2, F_LATIDO, 100)]


def vacio():
    return [[0] * MW for _ in range(ZH)]


def ruido(semilla, cx, cy):
    r = random.Random(semilla)
    g = [[r.random() for _ in range(cx)] for _ in range(cy)]

    def f(x, y):                    # periódico en x cada PER
        u, v = (x % PER) * cx / PER, y * cy / ZH
        i, j = int(u), int(v)
        a, b = u - i, v - j
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        p = lambda di, dj: g[(j + dj) % cy][(i + di) % cx]
        return (p(0, 0) * (1 - a) + p(1, 0) * a) * (1 - b) + (p(0, 1) * (1 - a) + p(1, 1) * a) * b
    return f


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def nubes(semilla, fuerza):
    px = vacio()
    n1, n2 = ruido(semilla, 3, 4), ruido(semilla + 1, 8, 10)
    for y in range(ZH):
        borde = min(1.0, y / 26) * (.7 + .5 * y / ZH)
        for x in range(MW):
            d = (n1(x, y) * .7 + n2(x, y) * .3 - .18) * 3.6 * borde * fuerza
            d += (BAYER[y & 3][x & 3] / 16 - .5) * .55
            px[y][x] = max(0, min(3, int(d + .35)))
    return px


def planeta():
    px = vacio()
    n = ruido(7, 6, 10)
    for x in range(MW):
        for y in range(ZH):
            # limbo curvo quieto en pantalla (x de 0 a 319)
            top = 6 + ((min(x, W - 1) - 160) / 160) ** 2 * 22
            if x < W and y < top:
                continue
            if x >= W and y < 30:          # fuera de pantalla hasta que la línea gira
                continue
            v = math.sin(y * .34 + 2.2 * n(x, y)) + .7 * math.sin(y * .13 + 1)
            v += (BAYER[y & 3][x & 3] / 16 - .5) * .5
            c = 1 if v < -.35 else 2 if v < .65 else 3
            if x < W and y < top + 2:
                c = 3
            px[y][x] = c
    return px


def nucleo():
    px = vacio()
    n = ruido(11, 10, 12)
    for y in range(ZH):
        for x in range(MW):
            d = min(1.0, y / 30) * (.6 + 2.4 * y / ZH) + (n(x, y) - .5) * 3.0
            d += (BAYER[y & 3][x & 3] / 16 - .5) * .8
            px[y][x] = max(0, min(3, int(d)))
    return px


def celda(px, j, i):
    return tuple(px[j * 8 + y][i * 8 + x] for y in range(8) for x in range(8))


def reducir(px, maximo):
    """Deja como mucho `maximo` casillas distintas, cambiando cada una por la más parecida."""
    cel = [(j, i) for j in range(ZH // 8) for i in range(MW // 8)]
    usos = {}
    for c in cel:
        t = celda(px, *c)
        if any(t):
            usos[t] = usos.get(t, 0) + 1
    if len(usos) <= maximo:
        return
    dist = lambda a, b: sum(abs(p - q) + 3 * ((p == 0) != (q == 0)) for p, q in zip(a, b))
    tipos = list(usos)
    elegidas = [max(tipos, key=usos.get)]
    lejos = {t: dist(t, elegidas[0]) for t in tipos}
    while len(elegidas) < maximo:
        n = max(tipos, key=lambda t: lejos[t] * (1 + usos[t]) ** .5)
        elegidas.append(n)
        for t in tipos:
            lejos[t] = min(lejos[t], dist(t, n))
    cambio = {t: min(elegidas, key=lambda e: dist(t, e)) for t in tipos}
    for j, i in cel:
        t = celda(px, j, i)
        if any(t):
            for k, v in enumerate(cambio[t]):
                px[j * 8 + k // 8][i * 8 + k % 8] = v


_hechos = {}


def decorado(k):
    """Píxeles (64 x 512) del decorado del ambiente k (1-4), ya reducido."""
    if k not in _hechos:
        px = (lambda: nubes(3, 1.0), planeta, lambda: nubes(21, .8), nucleo)[k - 1]()
        reducir(px, {3: T_RAYO - T_DECO, 4: T_ESTELA - T_DECO}.get(k, MAXT))
        _hechos[k] = px
    return _hechos[k]


RAYO_COL = 5                # columna (0-15) del relámpago dentro del periodo


def rayo_casillas(px):
    """Las 12 casillas (6 filas x 2) del decorado con un relámpago encima."""
    r = random.Random(9)
    pts = [(9, 0)]
    while pts[-1][1] < 47:
        pts.append((max(2, min(13, pts[-1][0] + r.randint(-5, 5))), min(47, pts[-1][1] + r.randint(5, 9))))
    g = [[px[y][RAYO_COL * 8 + x] for x in range(16)] for y in range(48)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for y in range(y0, y1 + 1):
            x = round(x0 + (x1 - x0) * (y - y0) / max(1, y1 - y0))
            g[y][x] = 3
            if y < 24:
                g[y][x + 1] = 3
    return [[[g[j * 8 + y][i * 8 + x] for x in range(8)] for y in range(8)]
            for j in range(6) for i in range(2)]


def estelas():
    """8 casillas con estrellas alargadas (color 1 la cola, 2 la punta)."""
    r = random.Random(77)
    out = []
    for k in range(8):
        g = [[0] * 8 for _ in range(8)]
        x, largo = r.randrange(8), r.randint(4, 7)
        y = r.randrange(8 - largo + 1)
        for i in range(largo):
            g[y + i][x] = 2 if i >= largo - 2 else 1
        out.append(g)
    return out


def datos(k, planos):
    """Bloque del ambiente k (1-4) para RAFAGA.GFX: cielo (30 GB + 30 R), colores,
    parámetros (18), 80 patrones y mapa de 8 filas (64 columnas el planeta; los demás
    repiten 16 columnas)."""
    _, _, sky, deco, viva = AMB[k]
    vel, efectos, avance = MOV[k]
    px = decorado(k)
    d = bytearray()
    d += bytes(((c[1] // 17) << 4) | (c[2] // 17) for c in sky)
    d += bytes(c[0] // 17 for c in sky)
    for h in deco[:2] + viva + deco:        # tenue 1-2, viva 1-3, decorado 1-3
        v = int(h, 16)
        d += bytes([v & 255, v >> 8])

    tiles, mapa = {}, []
    for j in range(ZH // 8):
        for i in range(MW // 8):
            t = celda(px, j, i)
            if not any(t):
                mapa.append(T_VACIO)
                continue
            if t not in tiles:
                tiles[t] = T_DECO + len(tiles)
            mapa.append(tiles[t])
    pats = [[[0] * 8 for _ in range(8)] for _ in range(MAXT)]
    for t, n in tiles.items():
        pats[n - T_DECO] = [list(t[y * 8:y * 8 + 8]) for y in range(8)]

    rayo_col, orig, tbase, tmask = 255, [T_VACIO] * 12, T_ESTR, 15
    if efectos & F_TORMENTA:
        assert len(tiles) <= T_RAYO - T_DECO
        rayo_col = RAYO_COL
        for n, c in enumerate(rayo_casillas(px)):
            pats[T_RAYO - T_DECO + n] = c
            orig[n] = mapa[(n // 2) * 64 + RAYO_COL + (n & 1)]
    if efectos & F_LATIDO:
        assert len(tiles) <= T_ESTELA - T_DECO
        pats[T_ESTELA - T_DECO:] = estelas()
        tbase, tmask = T_ESTELA, 7

    d += bytes([rayo_col, vel, tbase, tmask, efectos, avance] + orig)
    for p in pats:
        d += bytes(planos(p))
    if not efectos & F_PLANETA:             # se repite cada 16 columnas: se guarda una vez
        filas = [mapa[j * 64:j * 64 + 64] for j in range(8)]
        assert all(f == f[:16] * 4 for f in filas)
        mapa = [c for f in filas for c in f[:16]]
    d += bytes(mapa)
    assert len(d) == 60 + 16 + 18 + MAXT * 16 + (512 if efectos & F_PLANETA else 128)
    return bytes(d)
