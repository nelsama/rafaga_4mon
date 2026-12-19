# CLAUDE.md — Ráfaga

Leer `PLAN.md` antes de tocar código.

- Todo en **ensamblador ca65**. Comentarios y documentación en español.
- Plataforma (sólo consulta): `D:\Proyectos\fpga-6502-16k`, `D:\Proyectos\monitor_6502_TN-9k_16k`;
  referencia de código: `D:\Proyectos\juegos_6502\DeathCanyon` y `Obsidiana`.
- Emulador: `D:\Proyectos\EmuladorFpga6502`; `python tools/emu.py start|run output/rafaga.bin|shot f.png`.
- Toolchain: `D:\cc65\bin`, `D:\make\bin`; `make` desde Git Bash.
- El arte sale de `tools/gfx.py` (procedural) hacia `build/gfx.inc`.
- FLAGS de sprite: paleta p = `(p&3) | ((p&4)<<1)` (ver `SP_PAL*` en `hardware.s`).
- OAM: se escribe en la sombra `$D900` y se confirma con `OAM_COMMIT`. Tablas de scroll
  por línea y patrones, sólo al empezar el VBLANK.
- Todo el estado se inicializa en el arranque: la RAM no se borra.
