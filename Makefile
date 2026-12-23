CC65_HOME ?= D:/cc65
CA65 = $(CC65_HOME)/bin/ca65.exe
LD65 = $(CC65_HOME)/bin/ld65.exe
OBJS = $(addprefix build/,main.o video.o input.o stars.o form.o player.o enemy.o hud.o tables.o sound.o fx.o nebula.o record.o power.o escuadra.o boss.o sdgfx.o amb.o naves.o)
BIN  = output/rafaga.bin

all: $(BIN)
	@ls -l $(BIN)

build/gfx.inc: tools/gfx.py tools/jefes.py tools/ambientes.py
	@mkdir -p build output
	python tools/gfx.py $@

build/paths.inc: tools/paths.py
	python tools/paths.py $@

build/snd.inc: tools/snd.py
	python tools/snd.py $@

build/%.o: src/%.s src/hardware.s build/gfx.inc build/paths.inc build/snd.inc
	@mkdir -p build output
	$(CA65) -t none --cpu 6502 -I src -I build -g $(EXTRA) -o $@ $<

# main.o va primero: el monitor entra por $0800.
$(BIN): $(OBJS) config/rafaga.cfg
	$(LD65) -C config/rafaga.cfg -m output/rafaga.map --dbgfile output/rafaga.dbg -o $@ $(OBJS)

clean:
	rm -rf build output
.PHONY: all clean
