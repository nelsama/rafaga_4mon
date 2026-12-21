#!/usr/bin/env python3
"""Sube un binario a la placa por UART (XMODEM al monitor) y lo ejecuta.
Uso: subir.py [COMx] [archivo.bin]   (por defecto COM5 y output/rafaga.bin)"""
import sys, time, serial
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
from xmodem import XMODEM

puerto = sys.argv[1] if len(sys.argv) > 1 else "COM5"
archivo = sys.argv[2] if len(sys.argv) > 2 else "output/rafaga.bin"
s = serial.Serial(puerto, 115200, timeout=2)


def leer(t=1.0):
    time.sleep(t)
    return s.read(s.in_waiting or 1).decode("latin1", "replace")




def teclear(cmd):
    """El monitor no tiene cola de recepción: los comandos van carácter a carácter."""
    for c in cmd + b"\r":
        s.write(bytes([c]))
        time.sleep(0.01)


s.reset_input_buffer()
s.write(b"q")                       # el juego (o el lanzador) vuelve al monitor al recibir 'q'
txt = ""
t0 = time.time()
while time.time() - t0 < 12 and "FAT32 montado" not in txt:
    txt += leer(0.5)
print(txt[-200:])
s.write(b"\r"); print(leer(0.6)[-120:])
teclear(b"XRECV 0800")
print(leer(1.0)[-200:])
s.timeout = 3
m = XMODEM(lambda n, t=1: s.read(n) or None, lambda d, t=1: s.write(d))
with open(archivo, "rb") as f:
    ok = m.send(f, retry=20)
print("XMODEM:", "OK" if ok else "FALLO")
print(leer(1.0)[-300:])
if ok and "--no-run" not in sys.argv:
    teclear(b"R 0800")
    print(leer(1.0)[-200:])
s.close()
sys.exit(0 if ok else 1)
