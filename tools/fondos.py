#!/usr/bin/env python3
"""Propuestas de fondo por fase: docs/fondos_propuestas.png y docs/fondos_animados.gif.

Maqueta con los límites de la placa: colores RGB444, cielo con un color cada 8
líneas, decorados en casillas de 8x8 con dos paletas de 3 colores (las de las
estrellas) y movimiento por líneas. Las naves salen del arte de gfx.py.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

# gfx.py escribe archivos al final: se ejecuta sin la llamada a main()
G = {"__name__": "gfx", "__file__": os.path.join(AQUI, "gfx.py")}
_src = open(G["__file__"], encoding="utf-8").read().rstrip()
assert _src.endswith("main()")
exec(compile(_src[:-len("main()")], "gfx.py", "exec"), G)

from ambientes import AMB, MW, PER, ZY, ZH, cielo, decorado

W, H = 320, 240


def c444(h):
    return tuple(int(x, 16) * 17 for x in h)


DECO = [None] + [decorado(k) for k in range(1, 5)]


# ---------------------------------------------------------------- escena ----
def estrellas(semilla, n):
    r = random.Random(semilla)
    return [(r.randrange(W), r.randrange(128), r.randrange(4), r.randrange(2), r.choice((1, 1, 2, 3)))
            for _ in range(n)]


EST = [estrellas(31 + i, n) for i, n in enumerate((190, 240, 130, 170, 130))]
FUENTE = ImageFont.load_default()


def sprite(pix, g, x, y, cols):
    for j in range(16):
        for i in range(16):
            if g[j][i] and 0 <= x + i < W and 0 <= y + j < H:
                pix[x + i, y + j] = c444(cols[g[j][i]])


def rayo(d, x, y, semilla, cols):
    r = random.Random(semilla)
    pts = [(x, y)]
    while pts[-1][1] < 206:
        pts.append((pts[-1][0] + r.randint(-9, 9), pts[-1][1] + r.randint(5, 9)))
    d.line(pts, fill=c444(cols[1]), width=1)
    d.line([pts[3], (pts[3][0] + 14, pts[3][1] + 10), (pts[3][0] + 16, pts[3][1] + 20)], fill=c444(cols[0]))


def escena(k, f):
    """Ambiente k (0-4), cuadro f (a 20 cuadros por segundo, bucle de 60)."""
    nombre, etapas, sky, tenue, viva = AMB[k]
    if sky is None:
        sky = [c444("%X%X%X" % (hi, lo >> 4, lo & 15)) for _, lo, hi in G["CIELO"]]
    flash = k == 3 and f % 30 in (4, 5, 8)
    pulso = k == 4 and (f // 10) % 2
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        c = sky[min(29, max(0, (y - 4) // 8))]
        if flash:
            c = tuple(min(255, v + 17) for v in c)
        if pulso and y > 60:
            c = (min(255, c[0] + 17), c[1], c[2])
        d.line([(0, y), (W, y)], fill=c)
    pix = img.load()

    # estrellas: cuatro franjas con distinta velocidad, período 128
    franjas = [(32, 48, .5), (48, 128, 1), (128, 160, 2), (160, 192, 3), (192, 216, 4)]
    if k == 4:
        franjas = [(a, b, v * 3) for a, b, v in franjas]
    if k == 2:
        franjas = [(a, b, v * .5) for a, b, v in franjas]
    if DECO[k]:
        franjas = [(a, min(b, ZY), v) for a, b, v in franjas if a < ZY]
    paso = 128 / 60
    for x, y0, _, p, c in EST[k]:
        cols = viva if p else tenue
        for a, b, v in franjas:
            vueltas = max(1, round(v))              # el bucle del GIF cierra solo
            y = a + (y0 + f * paso * vueltas - a) % 128
            if y >= b:
                continue
            ox = round(2.5 * math.sin(y / 11 + f * math.pi / 15)) if k == 3 else 0
            largo = (5 if p else 3) if k == 4 else 1
            for t in range(largo):
                if y - t >= a:
                    pix[(x + ox) % W, int(y - t)] = c444(cols[c - 1 if not t else max(0, c - 1 - t // 2)])

    if DECO[k]:
        px = DECO[k]
        for y in range(ZH):
            sy = ZY + y
            if k == 2:
                ox = 0 if y < 30 else f * PER // 60         # sólo giran las líneas llenas
            else:
                ox = f * PER // 60 + round(3 * math.sin(y / 7 + f * math.pi / 30 * (3 if k == 3 else 1)))
            cols = tenue
            for x in range(W):
                c = px[y][(x + ox) % MW]
                if c:
                    pix[x, sy] = c444(cols[c - 1])

    if k == 3 and f % 30 in range(3, 11):
        rayo(d, 46 if f < 30 else 268, ZY, 5 if f < 30 else 9, viva)

    # formación, jugador y balas
    bal = round(3 * math.sin(f * math.pi / 30))
    for fila, t in enumerate((2, 1, 1, 0, 0)):
        for col in range(10):
            if fila == 0 and not 3 <= col <= 6:
                continue
            pal = G["PAL_BG"][{2: 4, 1: 2, 0: 1}[t]]
            sprite(pix, G["hojas"][(t, (f // 8) & 1, 0)], 80 + col * 16 + bal, 48 + fila * 16, pal)
    sprite(pix, G["raster"](G["jugador3d"](0.0, (f // 3) & 1), 0.0), 152, 196, G["PAL_SP"][0])
    for i in range(3):
        y = 190 - (f * 8 + i * 40) % 120
        d.rectangle([159, y, 160, y + 5], fill=c444("FD9"))
    for x, y0 in ((96, 130), (214, 150), (130, 170)):
        y = 128 + (y0 - 128 + f * 4) % 88
        d.rectangle([x, y, x + 2, y + 3], fill=c444("F63"))
        pix[x + 1, y + 1] = c444("FDA")

    d.text((8, 6), "1UP 024300", font=FUENTE, fill=c444("FFF"))
    d.text((132, 6), "TOP 050000", font=FUENTE, fill=c444("4CF"))
    d.text((270, 6), "SHIELD 1", font=FUENTE, fill=c444("F92"))
    d.text((8, 224), "VIDAS 3", font=FUENTE, fill=c444("88C"))
    d.text((254, 224), "STAGE %d" % (k * 4 + 2), font=FUENTE, fill=c444("88C"))
    return img


def hoja(cuadros, escala):
    """Rejilla de 2 x 3 con el nombre de cada ambiente."""
    cw, ch = W * escala, H * escala
    out = Image.new("RGB", (cw * 2 + 30, (ch + 28) * 3 + 10), (40, 40, 48))
    d = ImageDraw.Draw(out)
    try:
        font = ImageFont.truetype("arialbd.ttf", 16)
    except OSError:
        font = FUENTE
    for k, img in enumerate(cuadros):
        x, y = 10 + (k % 2) * (cw + 10), 10 + (k // 2) * (ch + 28)
        d.text((x, y), "%d. %s   (etapas %s)" % (k + 1, AMB[k][0], AMB[k][1]), font=font, fill=(255, 255, 255))
        out.paste(img.resize((cw, ch), Image.NEAREST), (x, y + 20))
    return out


def main():
    docs = os.path.join(AQUI, "..", "docs")
    hoja([escena(k, 6 if k == 3 else 12) for k in range(5)], 2).save(os.path.join(docs, "fondos_propuestas.png"))
    anim = [hoja([escena(k, f) for k in range(5)], 1) for f in range(60)]
    base = anim[6].quantize(colors=255, dither=Image.Dither.NONE)
    anim = [a.quantize(palette=base, dither=Image.Dither.NONE) for a in anim]
    anim[0].save(os.path.join(docs, "fondos_animados.gif"), save_all=True, append_images=anim[1:],
                 duration=80, loop=0, optimize=False)


if __name__ == "__main__":
    main()
