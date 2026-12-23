#!/usr/bin/env python3
"""Propuestas de las naves nuevas: docs/naves_nuevas.gif.

Usa el mismo rasterizador que el juego (16x16, 3 colores, 2 poses de aleteo y
16 orientaciones), así que lo que se ve es lo que saldría en la placa.
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
G = {"__name__": "gfx", "__file__": os.path.join(AQUI, "gfx.py")}
import sys
sys.path.insert(0, AQUI)
_src = open(G["__file__"], encoding="utf-8").read().rstrip()
exec(compile(_src[:-len("main()")], "gfx.py", "exec"), G)   # sin main(): no escribe nada
raster, simetrica = G["raster"], G["simetrica"]


aguijon, coraza = G["aguijon"], G["coraza"]


NAVES = [("AGUIJON", aguijon, ["000", "810", "FB0", "FFF"]),
         ("CORAZA", coraza, ["000", "456", "BCD", "F33"])]
# las de hoy, para comparar el estilo
HOY = [(G["interceptor"], G["PAL_SP"][1]), (G["escolta"], G["PAL_SP"][2]),
       (G["zangano"], ["000", "315", "93E", "EBF"]), (G["manta"], ["000", "231", "8C2", "EF8"])]


def pinta(img, fn, pal, flap, ang, x, y, z):
    g = raster(fn(flap), math.radians(ang))
    d = ImageDraw.Draw(img)
    for j in range(16):
        for i in range(16):
            if g[j][i]:
                c = tuple(int(v, 16) * 17 for v in pal[g[j][i]])
                d.rectangle([x + i * z, y + j * z, x + i * z + z - 1, y + j * z + z - 1], fill=c)


def cuadro(f):
    img = Image.new("RGB", (640, 470), (8, 8, 30))
    d = ImageDraw.Draw(img)
    try:
        fuente = ImageFont.truetype("arialbd.ttf", 18)
    except OSError:
        fuente = ImageFont.load_default()
    flap = (f // 3) & 1
    for k, (nombre, fn, pal) in enumerate(NAVES):
        x0 = 10 + k * 320
        d.text((x0, 8), nombre, font=fuente, fill=(255, 255, 255))
        pinta(img, fn, pal, flap, 0, x0 + 8, 36, 8)                       # grande
        pinta(img, fn, pal, flap, 22.5 * (f % 16), x0 + 170, 60, 5)       # girando
        for i in range(4):                                                # en formación
            pinta(img, fn, pal, flap, 0, x0 + 30 + i * 60, 185, 3)
    d.text((10, 250), "Las de hoy", font=fuente, fill=(200, 200, 200))
    for k, (fn, pal) in enumerate(HOY):
        pinta(img, fn, pal, flap, 0, 30 + k * 150, 282, 5)
    d.text((10, 375), "Tamano real x2", font=fuente, fill=(200, 200, 200))
    todas = [(n[1], n[2]) for n in NAVES] + HOY
    for k, (fn, pal) in enumerate(todas):
        pinta(img, fn, pal, flap, 0, 40 + k * 70, 410, 2)
    return img


if __name__ == "__main__":
    cuadros = [cuadro(f) for f in range(48)]
    cuadros[0].save(os.path.join(AQUI, "..", "docs", "naves_nuevas.gif"), save_all=True,
                    append_images=cuadros[1:], duration=110, loop=0)
    cuadros[0].save(os.path.join(AQUI, "..", "build", "naves_nuevas.png"))
