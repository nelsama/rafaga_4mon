#!/usr/bin/env python3
"""Trayectorias de Ráfaga -> build/paths.inc (y vista previa con --png).

Una trayectoria es una lista de segmentos (frames, giro, velocidad) que el motor
ejecuta con enteros. Aquí se dibujan con una "tortuga" que usa EXACTAMENTE la
misma aritmética que el 6502 (tabla de senos, desplazamientos), así que lo que se
ve en la vista previa es lo que hará la nave.

Unidades: ángulo 0-255 (256 = vuelta), 0 = hacia abajo, 64 = hacia la derecha.
Giro: ángulo por frame * 32 (byte con signo; $80 = apuntar al jugador).
Velocidad: píxeles por frame * 32. Posición: 1/64 de píxel.
"""
import math
import sys

SIN = [int(round(127 * math.sin(2 * math.pi * i / 256))) for i in range(256)]


def paso(x64, y64, ang16, turn, spd):
    ang16 = (ang16 + turn * 8) & 0xFFFF
    a = ang16 >> 8
    dx = (spd * SIN[a]) >> 6
    dy = (spd * SIN[(a + 64) & 255]) >> 6
    return (x64 + dx) & 0xFFFF, (y64 + dy) & 0xFFFF, ang16


def cmd(frames, grados, vel):
    """Segmento: 'frames' frames girando 'grados' en total a 'vel' px/frame."""
    por_frame = grados / 360.0 * 256.0 / frames
    turn = max(-127, min(127, int(round(por_frame * 32))))
    return (frames, turn, int(round(vel * 32)))


# Entradas (versión izquierda; la derecha es el espejo). Inicio: (x, y, ang).
ENTRADAS = {
    # 1: comandantes: bajan por la izquierda, giran en U y suben a la fila 0
    "E1": ((36, 0, 0), [cmd(40, 0, 3.2), cmd(50, 180, 3.0), cmd(30, 0, 3.0)]),
    # 2: barrido ancho por el borde, giro amplio, remata a la altura de la fila 1-2
    "E2": ((16, 0, 8), [cmd(34, 0, 3.4), cmd(56, 180, 3.2), cmd(18, 0, 3.2)]),
    # 3: lazo completo antes de girar
    "E3": ((46, 0, 0), [cmd(26, 0, 3.2), cmd(70, -360, 3.0), cmd(12, 0, 3.0),
                        cmd(50, 180, 3.0), cmd(14, 0, 3.0)]),
    # 4: escalón: baja, gira, cruza por debajo y sube
    "E4": ((10, 0, 16), [cmd(30, 0, 3.4), cmd(24, 90, 3.0), cmd(24, 0, 3.0),
                         cmd(24, 90, 3.0), cmd(2, 0, 3.0)]),
    # 5: dos lazos seguidos
    "E5": ((24, 0, 0), [cmd(20, 0, 3.4), cmd(70, 360, 3.0), cmd(16, 0, 3.0),
                        cmd(70, -360, 3.0), cmd(14, 0, 3.0), cmd(46, 180, 3.0)]),
}

# Picadas: empiezan en la casilla con rumbo 0. El giro $80 apunta al jugador.
APUNTA = 0x80


ATAQUES = {
    # A: lazo hacia fuera y picada apuntada
    "A1": [cmd(30, 0, 1.6), cmd(44, 170, 2.6), (46, APUNTA, int(3.0 * 32)), cmd(120, 0, 3.4)],
    # B: baja recto un tramo y se abre en curva, luego apunta
    "A2": [cmd(26, 0, 2.2), cmd(34, -120, 2.8), (50, APUNTA, int(3.0 * 32)), cmd(120, 0, 3.4)],
    # C: zig-zag
    "A3": [cmd(18, 0, 2.6), cmd(24, 80, 3.0), cmd(30, -140, 3.0), (50, APUNTA, int(3.2 * 32)),
           cmd(120, 0, 3.4)],
    # D: picada directa, rápida (interceptor)
    "A4": [cmd(16, 0, 2.4), (60, APUNTA, int(3.6 * 32)), cmd(120, 0, 3.8)],
}


def simula(inicio, segs, espejo=False, jugador_x=160, jugador_y=204):
    x, y, a0 = inicio
    if espejo:
        x = 304 - x
        a0 = -a0
    x64, y64 = int(x * 64), int(y * 64)
    ang16 = (a0 & 255) << 8
    pts = []
    for f, t, v in segs:
        for _ in range(f):
            if t == APUNTA:
                # (la vista previa usa la dirección hacia un punto fijo)
                dx, dy = jugador_x - x64 / 64, jugador_y - y64 / 64
                obj = int(math.degrees(math.atan2(dx, dy)) / 360 * 256) & 255
                d = ((obj - (ang16 >> 8) + 128) & 255) - 128
                d = max(-3 << 8, min(3 << 8, d << 8))
                ang16 = (ang16 + d) & 0xFFFF
                tt = 0
            else:
                tt = -t if espejo else t
            x64, y64, ang16 = paso(x64, y64, ang16, tt, v)
            if t == APUNTA:
                pass
            pts.append((x64 / 64, y64 / 64, ang16 >> 8))
    return pts


def emite():
    out = []
    nombres = list(ENTRADAS) + list(ATAQUES)
    for n in ENTRADAS:
        (x, y, a), segs = ENTRADAS[n]
        out.append("path_%s:" % n)
        out.append("  .byte %d,%d,%d" % (x // 2, y, a & 255))
        for f, t, v in segs:
            out.append("  .byte %d,%d,%d" % (f, t & 255, v))
        out.append("  .byte 0")
    for n in ATAQUES:
        out.append("path_%s:" % n)
        for f, t, v in ATAQUES[n]:
            out.append("  .byte %d,%d,%d" % (f, t & 255, v))
        out.append("  .byte 0")
    out.append("path_entradas: .word " + ",".join("path_%s" % n for n in ENTRADAS))
    out.append("path_ataques:  .word " + ",".join("path_%s" % n for n in ATAQUES))
    return "\n".join(out) + "\n"


def vista(png):
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (640, 480), (5, 6, 20))
    d = ImageDraw.Draw(im)
    for r in range(5):
        for c in range(10):
            x, y = 80 + 16 * c, 48 + 16 * r
            d.rectangle([x * 2, y * 2, x * 2 + 30, y * 2 + 30], outline=(60, 60, 100))
    cols = [(255, 90, 60), (90, 200, 255), (120, 255, 120), (255, 220, 80), (220, 120, 255)]
    for i, n in enumerate(ENTRADAS):
        for esp in (False, True):
            pts = simula(ENTRADAS[n][0], ENTRADAS[n][1], esp)
            for x, y, a in pts[::2]:
                if 0 <= x < 320 and 0 <= y < 240:
                    d.rectangle([x * 2 + 14, y * 2 + 14, x * 2 + 16, y * 2 + 16], fill=cols[i])
            x, y, a = pts[-1]
            print(n, "espejo" if esp else "izq", "fin x=%.0f y=%.0f ang=%d" % (x if x < 400 else x - 1024, y if y < 400 else y - 1024, a))
    im.save(png)
    im = Image.new("RGB", (640, 480), (5, 6, 20))
    d = ImageDraw.Draw(im)
    for i, n in enumerate(ATAQUES):
        for esp in (False, True):
            pts = simula((152, 112, 0), ATAQUES[n], esp)
            for x, y, a in pts[::2]:
                if 0 <= x < 320 and 0 <= y < 240:
                    d.rectangle([x * 2 + 14, y * 2 + 14, x * 2 + 16, y * 2 + 16], fill=cols[i])
    im.save(png.replace(".png", "_atq.png"))


if __name__ == "__main__":
    open(sys.argv[1], "w").write(emite())
    if "--png" in sys.argv:
        vista(sys.argv[sys.argv.index("--png") + 1])
