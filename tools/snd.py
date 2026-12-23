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



# --- música de juego: una sola voz (las otras dos quedan para los efectos) --------
# Cada tema son compases de 8 semicorcheas (5 frames cada una): fundamental + patrón.
# En los patrones: semitonos sobre la fundamental; t = tercera del acorde, u = t+12; . = silencio.
PATRONES = {
    "arp":   "0 7 12 7 t 7 12 7",      "remate": "0 7 12 7 u 19 u 12",
    "galope": "0 . 0 12 0 . 7 10",     "trote":  "0 . 0 t 7 . 7 12",
    "canto":  "12 . u 19 . u 12 7",    "canto2": "19 . u 12 . 7 t 7",
    "salto":  "12 . 12 7 . 10 . 7",    "salto2": "0 . 12 . 10 7 . t",
    "eco":    "19 19 . 12 u u . 7",    "sube":   "0 t 7 12 u 19 24 .",
    "corre":  "0 2 4 7 9 7 4 2",       "brilla": "12 . u 12 19 . u 12",
    "rueda":  "0 7 4 12 7 16 12 19",   "alarma": "0 1 0 . 0 1 3 1",
    "sirena": "12 13 12 13 7 . 7 .",   "hondo":  "0 . 12 0 . 0 13 12",
    "acecho": "0 12 0 11 0 10 0 9",    "golpe":  "0 . 0 . 6 5 . 1",
    "furia":  "12 0 13 0 15 0 13 0",   "caida":  "24 19 18 12 13 7 6 0",
    "brinco": "12 . u . 19 . u .",     "premio": "0 4 7 12 16 19 24 .",
}
# fundamental (semitonos desde A1) y tercera
ACORDE = {"Am": (24, 3), "A": (24, 4), "Bb": (25, 4), "Bm": (26, 3), "C": (27, 4), "Dm": (29, 3), "D": (29, 4),
          "Em": (19, 3), "E": (19, 4), "F": (20, 4), "G": (22, 4)}


def compases(txt):
    return [tuple(c.split("/")) for c in txt.split()]


# forma A A' B C: 32 compases (unos 21 s) antes de repetir. (compases, onda, octava)
TEMAS = [
    # 1 «Escuadrón», en La menor: el de siempre
    (" ".join("%s/%s" % (c, "remate" if i % 4 == 3 else "arp") for i, c in enumerate(
        "Am Am F F G G E E  Am Am F F Dm Dm E E  C C G G F F E E  Am F G E Am F E E".split())), 0x40, 0),
    # 2 «Galope», en Re menor
    ("Dm/galope Dm/galope Bb/galope C/trote Dm/galope Dm/galope Bb/galope A/sube "
     "Dm/galope F/trote Bb/galope C/trote Dm/galope F/trote A/trote A/sube "
     "Dm/canto Dm/canto2 Bb/canto Bb/canto2 F/canto C/canto2 A/canto A/sube "
     "Bb/trote C/trote Dm/galope Dm/galope Bb/trote C/trote A/sube A/remate", 0x40, -12),
    # 3 «Órbita», en Mi menor, sincopado y con diente de sierra
    ("Em/salto Em/salto C/salto D/salto2 Em/salto Em/salto C/salto Bm/salto2 "
     "Em/salto G/salto2 C/salto D/salto2 Em/salto G/salto2 Bm/salto2 Bm/sube "
     "C/eco C/eco D/eco D/eco Em/eco Em/eco Bm/eco Bm/sube "
     "Em/salto2 Em/salto D/salto2 D/salto C/salto2 C/salto Bm/eco Bm/remate", 0x20, 0),
    # 4 «Cometa», en Do mayor, luminoso
    ("C/rueda C/brilla F/rueda G/corre C/rueda Am/brilla F/rueda G/corre "
     "C/brilla E/brilla Am/brilla G/brilla F/brilla C/brilla Dm/corre G/sube "
     "Am/corre Am/corre F/corre F/corre Dm/corre Dm/corre G/corre G/sube "
     "C/rueda G/brilla Am/rueda Em/brilla F/rueda C/brilla F/corre G/remate", 0x40, -12),
    # 5 «Alarma», modo frigio en Mi
    ("Em/alarma Em/alarma F/alarma Em/alarma Em/alarma Em/alarma F/alarma G/sirena "
     "Em/hondo Em/hondo F/hondo F/hondo Em/hondo Em/hondo G/hondo F/sirena "
     "Am/sirena Am/sirena G/sirena G/sirena F/sirena F/sirena E/sirena E/sube "
     "Em/alarma F/alarma Em/hondo F/hondo Em/alarma F/alarma E/sube E/caida", 0x20, 0),
    # 6 jefe: bajo que acecha
    ("Am/acecho Am/acecho Am/acecho Bb/golpe Am/acecho Am/acecho Am/acecho E/golpe "
     "Am/golpe Bb/golpe Am/golpe Bb/golpe C/golpe Bb/golpe Am/golpe E/caida "
     "Am/furia Am/furia Bb/furia Bb/furia C/furia C/furia E/furia E/caida "
     "Am/acecho Bb/acecho Am/acecho Bb/acecho Am/furia Bb/furia E/furia E/caida", 0x20, -12),
    # 7 etapa de bonus: saltarín
    ("C/brinco C/brinco F/brinco G/brinco C/brinco Am/brinco F/brinco G/premio "
     "F/brinco G/brinco Em/brinco Am/brinco Dm/brinco G/brinco C/premio C/brinco", 0x40, 0),
]


def patron(nombre, t):
    v = {"t": t, "u": t + 12, ".": 0x80}
    return tuple(v[x] if x in v else int(x) for x in PATRONES[nombre].split())


def emite_temas(L):
    usados, datos = [], []
    for txt, onda, trans in TEMAS:
        d = []
        for c, p in compases(txt):
            r, t = ACORDE[c]
            pt = patron(p, t)
            if pt not in usados:
                usados.append(pt)
            r += trans
            assert 0 <= r and r + max([x for x in pt if x != 0x80]) < 70, (c, p)
            d += [r, usados.index(pt)]
        datos.append(d + [0xFF])
    assert len(usados) <= 32
    L.append("patrones:")
    L += ["  .byte " + ",".join(map(str, p)) for p in usados]
    L.append("juego_lista: .word " + ",".join("sj_%d" % i for i in range(len(TEMAS))))
    L.append("juego_onda: .byte " + ",".join(str(t[1]) for t in TEMAS))
    for i, d in enumerate(datos):
        L.append("sj_%d: .byte %s" % (i, ",".join(map(str, d))))
    L.append("vacio: .byte 254")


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
}


def freq(i):
    return int(round(957 * 2 ** (i / 12.0)))


def emite():
    L = ["; generado por tools/snd.py - no editar"]
    f = [freq(i) for i in range(70)]
    L.append("nota_l: .byte " + ",".join(str(v & 255) for v in f))
    L.append("nota_h: .byte " + ",".join(str(v >> 8) for v in f))
    nombres = list(CANCIONES)
    L.append("song_lead: .word " + ",".join("sl_" + n for n in nombres))
    L.append("song_bajo: .word " + ",".join("sb_" + n for n in nombres))
    L.append("song_perc: .word " + ",".join("sd_" + n for n in nombres))
    for n in nombres:
        m, b, d, bucle, tr = CANCIONES[n]
        L.append("sl_%s: .byte %s" % (n, ",".join(map(str, pista(m, bucle, tr)))))
        L.append("sb_%s: .byte %s" % (n, ",".join(map(str, pista(b, bucle)))))
        L.append("sd_%s: .byte %s" % (n, ",".join(map(str, pista(d, bucle, 0, True)))))
    emite_temas(L)
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    open(sys.argv[1], "w").write(emite())
