#!/usr/bin/env python3
"""Arte de los seis jefes (lo usa gfx.py para RAFAGA.GFX), con los límites de la placa:
80x56 píxeles (10x7 patrones) y, en cada bloque de 8x8, una de 4 paletas de 3 colores."""
import math

W, H = 80, 56
M = W / 2


def poli(pts):
    def f(x, y):
        c, j = False, len(pts) - 1
        for i in range(len(pts)):
            xi, yi = pts[i]
            xj, yj = pts[j]
            if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                c = not c
            j = i
        return c
    return f


def elipse(cx, cy, rx, ry):
    return lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


def P(c, pts):
    return [(c, poli(pts))]


def E(c, cx, cy, rx, ry):
    return [(c, elipse(cx, cy, rx, ry))]


def par(c, pts):                                # pieza y su reflejo
    return P(c, pts) + P(c, [(W - x, y) for x, y in pts])


def pare(c, cx, cy, rx, ry):
    return E(c, cx, cy, rx, ry) + E(c, W - cx, cy, rx, ry)


def bola(t, cx, cy, rx, ry):                    # volumen: sombra, medio y brillo
    return (E(t[0], cx, cy, rx, ry) + E(t[1], cx - rx * .12, cy - ry * .16, rx * .80, ry * .76)
            + (E(t[2], cx - rx * .34, cy - ry * .42, rx * .32, ry * .28) if len(t) > 2 else []))


def linea(c, x0, y0, x1, y1, g0, g1=None):      # trazo que se afina
    g1 = g0 if g1 is None else g1
    dx, dy = x1 - x0, y1 - y0
    n = math.hypot(dx, dy) or 1
    px, py = -dy / n, dx / n
    return P(c, [(x0 + px * g0, y0 + py * g0), (x1 + px * g1, y1 + py * g1),
                 (x1 - px * g1, y1 - py * g1), (x0 - px * g0, y0 - py * g0)])


def render(capas, paletas, contorno):
    g = [[None] * W for _ in range(H)]
    for j in range(H):
        for i in range(W):
            votos = {}
            for sj in range(3):
                for si in range(3):
                    x, y, top = i + (si + .5) / 3, j + (sj + .5) / 3, None
                    for c, f in capas:
                        if f(x, y):
                            top = c
                    votos[top] = votos.get(top, 0) + 1
            if votos.get(None, 0) <= 4:
                g[j][i] = max((k for k in votos if k), key=votos.get)
    b = [r[:] for r in g]
    for j in range(H):
        for i in range(W):
            if b[j][i] and any(not (0 <= i + a < W and 0 <= j + d < H and b[j + d][i + a])
                               for a, d in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                g[j][i] = contorno

    def dif(a, c):
        return sum((int(x, 16) - int(y, 16)) ** 2 for x, y in zip(a, c))
    # límite de la placa: cada bloque de 8x8 usa una sola paleta de 3 colores
    attr = []
    for by in range(0, H, 8):
        for bx in range(0, W, 8):
            px = [(i, j) for j in range(by, by + 8) for i in range(bx, bx + 8) if g[j][i]]
            if not px:
                attr.append(0)
                continue
            # los colores vivos (ojos, fuego) pesan más: que no se pierdan en un bloque apagado
            def peso(c):
                v = [int(x, 16) for x in c]
                return 2.5 if max(v) - min(v) >= 11 and max(v) >= 12 else 1
            pal = min(paletas, key=lambda p: sum(peso(g[j][i]) * min(dif(g[j][i], c) for c in p) for i, j in px))
            attr.append(paletas.index(pal))
            for i, j in px:
                g[j][i] = min(pal, key=lambda c: dif(g[j][i], c))
    return g, attr


# --------------------------------------------------------------- 1 acorazado
def acorazado(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, R, L = "102", "501", "B12", "F54"
    G, H_, Y, O = "567", "BCD", "FE4", "F80"
    c = par(D, [(30, 8), (2, 0), (0, 26), (8, 20), (10, 40), (16, 27), (30, 34)])
    c += par(R, [(29, 11), (6, 5), (5, 17), (11, 15), (13, 27), (29, 29)])
    r = (0, -3, 0, 0, 0)[f]
    c += par(G, [(3, 24), (10, 22), (11, 46 + r), (7, 55 + r), (3, 44 + r)]) + par(H_, [(5, 26), (8, 25), (8, 44 + r), (5, 42 + r)])
    c += par(G, [(18, 30), (25, 30), (24, 48), (21, 53), (19, 46)])
    ll = (1.5, 3.5, 5, 2.5, 1)[f]
    c += pare(O, 7, 52 + r, 2.5, ll) + pare(Y, 7, 52 + r, 1.4, ll * .6)
    c += pare(O, 21.5, 51, 2.5, 6.5 - ll) + pare(Y, 21.5, 51, 1.4, (6.5 - ll) * .6)
    c += P(D, [(40, 56), (29, 40), (24, 14), (32, 3), (40, 0), (48, 3), (56, 14), (51, 40)])
    c += P(R, [(40, 50), (32, 37), (28, 15), (34, 6), (40, 4), (46, 6), (52, 15), (48, 37)])
    c += P(L, [(40, 6), (35, 8), (31, 16), (36, 14), (40, 13)])
    c += par(G, [(24, 9), (19, 0), (30, 6)]) + P(K, [(29, 17), (51, 17), (47, 25), (33, 25)])
    c += par(Y, [(31, 18), (38, 22), (37, 24), (33, 23)])
    c += E(K, 40, 35, 9, 9) + bola((O, Y, "FFF"), 40, 35, 4.5 + s * 1.4, 4.5 + s * 1.4)
    c += par(H_, [(31, 44), (36, 46), (33, 55)])
    return c, [[K, D, R], [K, R, L], [K, G, H_], [K, O, Y]], K


# --------------------------------------------------------------- 2 cangrejo
def cangrejo(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, R, O = "200", "710", "C31", "F82"
    B, W_, Y, V = "B97", "FED", "FE2", "F10"
    c = []
    for x0, y0, x1, y1, x2, y2 in ((24, 34, 12, 36, 6, 52), (26, 38, 17, 43, 14, 55), (30, 40, 25, 48, 25, 55)):
        for lado in (1, -1):
            X = lambda v: v if lado == 1 else W - v
            d = (2.5 if (f + x0 // 2 + (lado < 0)) % 2 else -2.5) if f else 0
            c += linea(D, X(x0), y0, X(x1), y1 + d * .5, 2.6, 2) + linea(R, X(x1), y1 + d * .5, X(x2 + d), y2 - abs(d), 2.2, .2)
    a = (0, 3, 5, 3, -2)[f]
    for lado in (1, -1):
        X = lambda v: v if lado == 1 else W - v
        c += linea(D, X(24), 29, X(12), 27, 4, 4)
        c += P(D, [(X(2), 27), (X(0), 14), (X(max(0, 6 - a)), 3), (X(16 - a), 0), (X(12 - a), 6), (X(10), 13), (X(15), 14),
                   (X(22 + a), 4), (X(25 + a), 13), (X(21), 25), (X(12), 31)])
        c += P(R, [(X(4), 25), (X(3), 15), (X(8 - a), 6), (X(12 - a), 4), (X(8), 14), (X(15), 18), (X(21 + a), 9),
                   (X(22 + a), 14), (X(19), 23), (X(12), 28)])
        c += P(O, [(X(5), 16), (X(8), 9), (X(7), 17), (X(9), 23), (X(6), 22)])
        for tx, ty, dx in ((10, 7, 4), (10, 12, 4), (20, 9, -4)):
            c += P(W_, [(X(tx), ty - 2), (X(tx + dx), ty), (X(tx), ty + 2)])
    c += par(B, [(25, 24), (16, 12), (30, 19)]) + par(B, [(31, 21), (28, 6), (35, 18)])
    c += bola((D, R, O), 40, 32, 20, 15)
    c += P(K, [(25, 28), (37, 33), (43, 33), (55, 28), (52, 36), (28, 36)])
    c += par(Y, [(28, 30), (36, 34), (30, 35)]) + pare(V, 32.5, 33.5, 1.5, 1.5)
    c += P(K, [(29, 39), (51, 39), (46, 47 + s * 2), (34, 47 + s * 2)])
    for x in (31, 37, 43, 49):
        c += P(W_, [(x - 3, 39), (x + 2, 39), (x - .5, 45)])
    for x in (35, 40, 45):
        c += P(B, [(x - 2, 47 + s * 2), (x + 2, 47 + s * 2), (x, 41 + s * 2)])
    return c, [[K, D, R], [K, R, O], [K, B, W_], [K, Y, V]], K


# --------------------------------------------------------------- 3 ojo demonio
def ojo(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, V, L = "103", "416", "83A", "C6E"
    B, W_, R, Y = "C9A", "FEE", "D12", "FB0"
    c = []
    for pts in (((18, 16), (5, 10), (1, 0)), ((14, 28), (3, 30), (0, 45)), ((20, 40), (11, 47), (14, 55)),
                ((30, 44), (27, 52), (33, 55))):
        for lado in (1, -1):
            d = (0, 3, -3, 2, 0)[f] * (1 if (pts[0][1] // 10) % 2 else -1)
            q = [(x if lado == 1 else W - x, y + d * i * .7) for i, (x, y) in enumerate(pts)]
            c += linea(D, *q[0], *q[1], 4, 2.6) + linea(V, *q[1], *q[2], 2.6, .2)
    c += par(B, [(20, 14), (11, 2), (28, 8)]) + P(B, [(36, 7), (40, 0), (44, 7)])
    c += bola((D, V, L), 40, 29, 28, 24)
    c += E(K, 40, 30, 22, 17) + E(B, 40, 30, 20, 15) + E(W_, 39, 29, 17, 12)
    for x0, y0, x1, y1 in ((21, 30, 30, 27), (23, 37, 31, 33), (59, 30, 50, 33), (56, 21, 49, 25), (25, 21, 31, 25)):
        c += linea(R, x0, y0, x1, y1, 1.1, .4)
    px = 40 + (0, -7, 7, 0, 0)[f]
    c += bola((R, "F60", Y), px, 30, 11, 11) + P(K, [(px, 19), (px + 4, 30), (px, 41), (px - 4, 30)]) + E(W_, px - 5, 25, 2, 2)
    c += P(D, [(17, 25), (22, 11), (40, 6), (58, 11), (63, 25), (48, 20), (40, 24), (32, 20)])
    c += P(V, [(20, 20), (26, 11), (40, 8), (54, 11), (60, 20), (47, 16), (40, 19), (33, 16)])
    if f == 3:                                  # entornado
        c += P(D, [(17, 25), (22, 12), (40, 7), (58, 12), (63, 25), (50, 27), (40, 28), (30, 27)])
        c += P(V, [(20, 23), (27, 13), (40, 10), (53, 13), (60, 23), (50, 24), (40, 25), (30, 24)])
        c += linea(K, 18, 27, 40, 30, 1.2) + linea(K, 40, 30, 62, 27, 1.2)
    if f == 4:                                  # cerrado
        c += P(D, [(17, 30), (22, 14), (40, 8), (58, 14), (63, 30), (50, 36), (40, 38), (30, 36)])
        c += P(V, [(20, 27), (27, 14), (40, 11), (53, 14), (60, 27), (50, 33), (40, 35), (30, 33)])
        c += linea(K, 19, 31, 40, 39, 1.4) + linea(K, 40, 39, 61, 31, 1.4)
    return c, [[K, D, V], [K, V, L], [K, B, W_], [K, R, Y]], K


# --------------------------------------------------------------- 4 serpiente
def serpiente(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, G, L = "010", "152", "2A3", "9E3"
    Y, O, R, B, W_ = "FD2", "A60", "E11", "BA8", "FFE"
    c = []
    cuerpo = [(3, 30, 3), (7, 20, 4), (12, 12, 5.5), (21, 8, 6.5), (31, 9, 7), (48, 9, 7), (59, 8, 6.5),
              (68, 13, 6), (73, 23, 5.5), (71, 34, 4.5), (64, 39, 3.5)]
    for i, (x, y, r) in enumerate(cuerpo):
        if f:
            y += 3 * math.sin(f * math.pi / 2 + i * 1.1)
        c += P(Y, [(x - 2.5, y - r + 1), (x + .5, y - r - 5), (x + 2.5, y - r + 1)])
        c += bola((D, G, L), x, y, r, r) + P(Y, [(x - r * .5, y + r * .35), (x, y + r * .8), (x + r * .5, y + r * .35), (x, y + r * .15)])
    c += par(B, [(27, 16), (13, 17), (9, 5), (17, 12), (29, 10)]) + par(B, [(25, 26), (12, 30), (12, 39), (17, 31), (27, 31)])
    c += P(D, [(26, 8), (40, 3), (54, 8), (61, 22), (52, 31), (40, 33), (28, 31), (19, 22)])
    c += P(G, [(28, 10), (40, 6), (52, 10), (57, 21), (50, 28), (40, 30), (30, 28), (23, 21)])
    c += P(L, [(40, 6), (31, 10), (27, 17), (36, 13), (40, 12)]) + P(Y, [(38, 4), (40, 0), (42, 4), (42, 17), (40, 21), (38, 17)])
    c += par(K, [(25, 15), (38, 21), (36, 26), (27, 23)]) + par(R, [(27, 17), (37, 22), (34, 24), (29, 22)])
    c += par(Y, [(31, 20), (33, 20), (33, 23), (31, 23)])
    a = s * 2.5 - 2
    c += P(K, [(27, 30), (53, 30), (50, 45 + a), (40, 52 + a * .6), (30, 45 + a)])
    c += P(R, [(33, 34), (47, 34), (44, 42 + a), (40, 45 + a), (36, 42 + a)])
    c += par(G, [(21, 23), (29, 30), (31, 43 + a), (40, 55), (40, 50 + a * .6), (26, 44 + a), (20, 31)])
    c += par(W_, [(28, 29), (34, 29), (32, 44)]) + par(W_, [(36, 30), (39, 30), (37.5, 36)]) + par(W_, [(31, 45 + a), (35, 49 + a), (35, 40 + a)])
    lx = 40 + (0, -3, 0, 3, 0)[f]
    c += linea(R, 40, 44, lx, 51, 1.6) + linea(R, lx, 50, lx - 5, 55, 1.2, .3) + linea(R, lx, 50, lx + 5, 55, 1.2, .3)
    return c, [[K, D, G], [K, G, L], [K, G, R], [K, R, W_], [K, G, Y]][:4], K


# --------------------------------------------------------------- 5 reina
def reina(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, O, Y = "110", "530", "B70", "FC1"
    V, C, R, W_ = "466", "ACC", "E12", "FFF"
    c = []
    a = (0, 8, 17, 8, 0)[f]
    for lado in (1, -1):
        X = lambda v: v if lado == 1 else W - v
        c += P(V, [(X(32), 18), (X(14), a), (X(0), 3 + a), (X(3), 13 + a), (X(30), 25)])
        c += P(V, [(X(31), 26), (X(6), 22 + a * .7), (X(1), 33 + a * .7), (X(14), 36 + a * .5), (X(32), 31)])
        c += linea(C, X(31), 21, X(5), 5 + a, .8) + linea(C, X(30), 28, X(6), 29 + a * .7, .8)
        c += linea(D, X(33), 30, X(20), 40, 2, 1.6) + linea(O, X(20), 40, X(17), 55, 1.6, .2)
        c += linea(D, X(35), 33, X(28), 45, 2, 1.6) + linea(O, X(28), 45, X(30), 55, 1.6, .2)
        c += linea(D, X(34), 6, X(24), 0, 1.4, .8)
    c += bola((D, O, Y), 40, 25, 10, 9)
    c += bola((D, O, Y), 40, 40, 12 + s, 13 + s * .6)
    for y in (37, 43, 49):
        c += P(K, [(28, y - 2), (40, y + 1), (52, y - 2), (52, y + 1), (40, y + 4), (28, y + 1)])
    c += P(W_, [(38, 52), (40, 54 + s * 2), (42, 52)])
    c += P(D, [(28, 8), (40, 3), (52, 8), (50, 20), (40, 25), (30, 20)]) + P(O, [(31, 9), (40, 6), (49, 9), (47, 18), (40, 21), (33, 18)])
    c += par(R, [(29, 9), (38, 15), (35, 19), (30, 15)]) + pare(W_, 33, 13, 1, 1)
    c += par(C, [(33, 20), (27, 26), (37, 33), (32, 26), (37, 22)])
    c += P(Y, [(35, 6), (36, 1), (38, 5), (40, 0), (42, 5), (44, 1), (45, 6)])
    return c, [[K, D, O], [K, O, Y], [K, V, C], [K, O, R]], K


# --------------------------------------------------------------- 6 devorador
def devorador(f=0):
    s = (0, 1, 2, 1, 3)[f]       # apertura o pulso; la pose 4 es la de ataque
    K, D, G, B = "101", "433", "988", "DCB"
    W_, R, O, Y = "FFF", "C02", "F60", "FD2"
    c = []
    for lado in (1, -1):
        X = lambda v: v if lado == 1 else W - v
        c += P(D, [(X(26), 14), (X(12), 14), (X(5), 0), (X(0), 15), (X(3), 30), (X(14), 34), (X(9), 24), (X(12), 22), (X(26), 24)])
        c += P(G, [(X(25), 16), (X(11), 17), (X(5), 6), (X(3), 16), (X(5), 27), (X(10), 30), (X(7), 22), (X(13), 19), (X(25), 21)])
        for y in (38 - s * 2, 46 + s):
            c += P(O, [(X(3 + y // 6), y), (X(14 + y // 8), y - 7), (X(12 + y // 8), y + 1), (X(16 + y // 8), y + 8)])
    c += P(G, [(20, 18), (25, 5), (40, 0), (55, 5), (60, 18), (58, 30), (50, 32), (48, 40), (32, 40), (30, 32), (22, 30)])
    c += P(B, [(24, 17), (29, 7), (40, 3), (44, 5), (33, 10), (28, 18)])
    c += linea(D, 40, 1, 37, 9, .9) + linea(D, 37, 9, 42, 14, .9) + linea(D, 42, 14, 40, 20, .9)
    c += par(B, [(28, 5), (22, 0), (33, 3)])
    c += par(K, [(24, 17), (38, 22), (36, 31), (26, 29)])
    c += par(R, [(26 - s, 20 - s * 1.5), (36, 24), (34, 28), (28, 27)]) + par(Y, [(30 - s, 23 - s), (34, 25), (32, 27 + s * .5), (30 - s * .5, 26)])
    c += P(K, [(40, 26), (36, 35), (39, 34), (40, 36), (41, 34), (44, 35)])
    a = (0, 3, 6, 3, 8)[f]
    c += P(K, [(26, 35), (54, 35), (51, 45 + a), (29, 45 + a)])
    c += bola((R, O, Y), 40, 40 + a * .5, 7 + s, 4 + a * .7)
    for x in (29, 35, 45, 51):
        c += P(B, [(x - 3, 34), (x + 3, 34), (x, 43)])
    c += par(G, [(22, 30), (29, 35), (30, 43 + a), (40, 46 + a), (40, 50 + a), (28, 49 + a), (22, 39 + a)])
    for x in (32, 40, 48):
        c += P(W_, [(x - 3, 46 + a), (x + 3, 46 + a), (x, 38 + a)])
    return c, [[K, D, G], [K, G, B], [K, G, R], [K, R, Y]], K


JEFES = [
    ("1  ACORAZADO", acorazado, "Canones, abanico y escoltas"),
    ("2  CANGREJO DE GUERRA", cangrejo, "Pinzazos; caen las pinzas primero"),
    ("3  OJO ABISAL", ojo, "Solo recibe dano abierto"),
    ("4  SERPIENTE", serpiente, "Ondula, baja y muerde"),
    ("5  REINA AVISPA", reina, "Enjambres y aguijon"),
    ("6  DEVORADOR (final)", devorador, "Rayo, fuego y embestida"),
]


BGPAL = (1, 2, 4, 5)        # paletas de fondo que quedan libres con un jefe en pantalla


CUADROS = 5


def datos(n):
    """(patrones distintos de las 5 poses como bloques 8x8 de 0-3,
        por pose: 70 índices de patrón y 70 paletas, 4 paletas x 3 colores en lo/hi)."""
    patrones, indice, mapas = [], {}, []
    for f in range(CUADROS):
        capas, paletas, contorno = JEFES[n][1](f)
        g, attr = render(capas, paletas, contorno)
        idx = []
        for by in range(0, H, 8):
            for bx in range(0, W, 8):
                pal = paletas[attr[(by // 8) * 10 + bx // 8]]
                t = tuple(tuple(pal.index(c) + 1 if c else 0 for c in g[by + y][bx:bx + 8]) for y in range(8))
                if t not in indice:
                    indice[t] = len(patrones)
                    patrones.append(t)
                idx.append(indice[t])
        mapas.append((idx, [BGPAL[a] for a in attr]))
    cols = []
    for pal in paletas:
        for c in pal:
            v = int(c, 16)
            cols += [v & 255, v >> 8]
    return patrones, mapas, cols


def vista(png):
    """Lámina con los seis, para revisarlos sin la placa."""
    from PIL import Image, ImageDraw, ImageFont
    E_, PW, PH = 7, 90, 74
    img = Image.new("RGB", (PW * E_ * 2, PH * E_ * 3), (7, 7, 24))
    d = ImageDraw.Draw(img)
    f1 = ImageFont.truetype("consolab.ttf", 36)
    f2 = ImageFont.truetype("consola.ttf", 27)
    for n, (nom, fn, txt) in enumerate(JEFES):
        g = render(*fn())[0]
        ox, oy = (n % 2) * PW * E_, (n // 2) * PH * E_
        d.rectangle([ox + 4, oy + 4, ox + PW * E_ - 5, oy + PH * E_ - 5], outline=(50, 50, 100), width=2)
        for j in range(H):
            for i in range(W):
                if g[j][i]:
                    x, y = ox + (i + 5) * E_, oy + (j + 3) * E_
                    d.rectangle([x, y, x + E_ - 1, y + E_ - 1], fill=tuple(int(c, 16) * 17 for c in g[j][i]))
        d.text((ox + PW * E_ // 2, oy + 63 * E_), nom, font=f1, fill=(255, 160, 40), anchor="mm")
        d.text((ox + PW * E_ // 2, oy + 69 * E_), txt, font=f2, fill=(220, 220, 240), anchor="mm")
    img.save(png)


def animacion(gif):
    """Las cuatro poses de cada jefe, en movimiento."""
    from PIL import Image, ImageDraw, ImageFont
    E_, PW, PH = 4, 92, 70
    f1 = ImageFont.truetype("consolab.ttf", 22)
    cuadros = []
    for f in range(4):
        img = Image.new("RGB", (PW * E_ * 2, PH * E_ * 3), (7, 7, 24))
        d = ImageDraw.Draw(img)
        for n, (nom, fn, txt) in enumerate(JEFES):
            g = render(*fn(f))[0]
            ox, oy = (n % 2) * PW * E_, (n // 2) * PH * E_
            d.rectangle([ox + 3, oy + 3, ox + PW * E_ - 4, oy + PH * E_ - 4], outline=(50, 50, 100))
            for j in range(H):
                for i in range(W):
                    if g[j][i]:
                        x, y = ox + (i + 6) * E_, oy + (j + 3) * E_
                        d.rectangle([x, y, x + E_ - 1, y + E_ - 1], fill=tuple(int(c, 16) * 17 for c in g[j][i]))
            d.text((ox + PW * E_ // 2, oy + 64 * E_), nom, font=f1, fill=(255, 160, 40), anchor="mm")
        cuadros.append(img)
    cuadros[0].save(gif, save_all=True, append_images=cuadros[1:], duration=170, loop=0)
    hoja = Image.new("RGB", (cuadros[0].width * 4, cuadros[0].height), (255, 255, 255))
    for k, im in enumerate(cuadros):
        hoja.paste(im, (k * cuadros[0].width, 0))
    return hoja


if __name__ == "__main__":
    import sys
    if "anim" in sys.argv:
        animacion("docs/jefes_animados.gif").resize((1472, 420)).save("build/poses.png")
    else:
        vista("docs/jefes_propuestas.png")
