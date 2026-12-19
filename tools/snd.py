#!/usr/bin/env python3
"""Música de Ráfaga -> build/snd.inc. Composiciones originales.
Notación: 'A3:2' = nota y duración en corcheas (10 frames cada una); 'r:2' = silencio.
Cada pista es un flujo de pares (nota, duración en frames); nota $80 = silencio, $FF = fin/bucle."""
import sys

CORCHEA = 10
NOM = {"C": 3, "D": 5, "E": 7, "F": 8, "G": 10, "A": 12, "B": 14}   # A1 = 0 -> A=12? ver abajo


def nota(s):
    if s[0] == "N":
        return int(s[1:])
    """Índice de semitonos desde A1 (0). Ejemplo A2 = 12, C3 = 15."""
    if s == "r":
        return 0x80
    n = {"C": 3, "D": 5, "E": 7, "F": 8, "G": 10, "A": 0, "B": 2}[s[0]]
    resto = s[1:]
    alt = 0
    if resto.startswith("#"):
        alt, resto = 1, resto[1:]
    elif resto.startswith("b"):
        alt, resto = -1, resto[1:]
    octava = int(resto)
    # La octava de la nota C sube un semitono antes que la A
    base = n + alt + 12 * (octava - 1)
    if s[0] in "CDEFG":
        base -= 12
    return base


PERC = {"K": 0, "S": 1, "H": 2, "r": 0x80}


def pista(txt, bucle, trans=0, perc=False):
    out = []
    if not txt.strip():
        return [0xFE]
    for tok in txt.split():
        n, d = tok.split(":")
        if perc:
            v = PERC[n]
        else:
            v = nota(n)
            if v != 0x80:
                v += trans
        out += [v, int(round(float(d) * CORCHEA))]
    out += [0xFF] if bucle else [0xFE]
    return out



def arpegios():
    """Música de juego: arpegios en una sola voz (deja libres las otras dos a los efectos).
    Progresión de 32 compases en La menor; cada compás son 8 semicorcheas."""
    ac = {"Am": (24, 3), "F": (20, 4), "G": (22, 4), "E": (19, 4), "Dm": (29, 3), "C": (27, 4)}
    prog = ("Am Am F F G G E E  Am Am F F Dm Dm E E  C C G G F F E E  Am F G E Am F E E").split()
    toks = []
    for i, c in enumerate(prog):
        r, t = ac[c]
        if i >= 16 and i < 24:
            r += 12 if c in ("C", "G", "F") and False else 0
        pat = [0, 7, 12, 7, t, 7, 12, 7]
        if i % 4 == 3:
            pat = [0, 7, 12, 7, t + 12, 12 + 7, 12 + t, 12]
        for p in pat:
            toks.append(("N%d" % (r + p), 0.5))
    return toks


CANCIONES = {
    "titulo": (
        "A4:2 r:1 E5:1 A5:2 G5:1 E5:1  F5:2 r:1 C5:1 F5:2 E5:2  D5:2 r:1 F5:1 A5:2 B5:1 C6:1  "
        "B5:2 G5:2 E5:4 "
        "A4:2 r:1 E5:1 A5:2 G5:1 E5:1  F5:2 r:1 C5:1 F5:2 G5:2  A5:2 G5:1 F5:1 E5:2 D5:2  "
        "E5:6 r:2 "
        "C5:2 E5:2 G5:2 C6:2  B5:2 G5:2 D5:2 G5:2  A5:2 C6:2 E6:2 C6:2  B5:4 E5:4 "
        "F5:2 A5:2 C6:2 A5:2  G5:2 B5:2 D6:2 B5:2  C6:2 B5:1 A5:1 G5:2 E5:2  A5:8",
        "A2:1 A3:1 A2:1 A3:1 A2:1 A3:1 A2:1 A3:1  F2:1 F3:1 F2:1 F3:1 F2:1 F3:1 F2:1 F3:1  "
        "D2:1 D3:1 D2:1 D3:1 D2:1 D3:1 D2:1 D3:1  E2:1 E3:1 E2:1 E3:1 E2:1 E3:1 E2:1 E3:1  "
        "A2:1 A3:1 A2:1 A3:1 A2:1 A3:1 A2:1 A3:1  F2:1 F3:1 F2:1 F3:1 F2:1 F3:1 F2:1 F3:1  "
        "D2:1 D3:1 D2:1 D3:1 E2:1 E3:1 E2:1 E3:1  A2:8 "
        "C3:1 C4:1 C3:1 C4:1 C3:1 C4:1 C3:1 C4:1  G2:1 G3:1 G2:1 G3:1 G2:1 G3:1 G2:1 G3:1  "
        "A2:1 A3:1 A2:1 A3:1 A2:1 A3:1 A2:1 A3:1  E2:1 E3:1 E2:1 E3:1 E2:1 E3:1 E2:1 E3:1  "
        "F2:1 F3:1 F2:1 F3:1 F2:1 F3:1 F2:1 F3:1  G2:1 G3:1 G2:1 G3:1 G2:1 G3:1 G2:1 G3:1  "
        "A2:1 A3:1 A2:1 A3:1 E2:1 E3:1 E2:1 E3:1  A2:8",
        # batería: bombo, caja y charles, 16 compases de 8 corcheas
        " ".join(["K:1 H:1 S:1 H:1 K:1 K:1 S:1 H:1"] * 16),
        True, -12),
    "etapa": (
        "E5:1 A5:1 C6:1 E6:2 D6:1 E6:4",
        "A2:2 E3:2 A3:2 C4:4",
        "K:1 K:1 S:1 K:1 S:1 S:1 S:1 S:1",
        False, 0),
    "limpia": (
        "C5:1 E5:1 G5:1 C6:1 E6:1 G6:1 C7:4",
        "C3:2 G3:2 C4:2 E4:4",
        "K:1 S:1 K:1 S:1 K:1 S:1 S:1 S:1",
        False, 0),
    "fin": (
        "E5:3 C5:3 A4:3 E4:3 F4:2 E4:2 D4:2 C4:2 A3:8",
        "A2:6 F2:6 D2:6 A1:8",
        "K:6 K:6 K:6 K:8",
        False, -12),
    "juego": (
        " ".join("%s:%s" % (n, d) for n, d in arpegios()),
        "",
        "",
        True, 0),
}


def freq(i):
    return int(round(957 * 2 ** (i / 12.0)))


def emite():
    L = ["; generado por tools/snd.py - no editar"]
    f = [freq(i) for i in range(70)]
    L.append("nota_l: .byte " + ",".join(str(v & 255) for v in f))
    L.append("nota_h: .byte " + ",".join(str(v >> 8) for v in f))
    nombres = list(CANCIONES)
    for i, n in enumerate(nombres):
        pass
    L.append("song_lead: .word " + ",".join("sl_" + n for n in nombres))
    L.append("song_bajo: .word " + ",".join("sb_" + n for n in nombres))
    L.append("song_perc: .word " + ",".join("sd_" + n for n in nombres))
    for n in nombres:
        m, b, d, bucle, tr = CANCIONES[n]
        L.append("sl_%s: .byte %s" % (n, ",".join(map(str, pista(m, bucle, tr)))))
        L.append("sb_%s: .byte %s" % (n, ",".join(map(str, pista(b, bucle)))))
        L.append("sd_%s: .byte %s" % (n, ",".join(map(str, pista(d, bucle, 0, True)))))
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    open(sys.argv[1], "w").write(emite())
