# Makefile - contador binario na BeagleBone Black (ex1, ex2, ex3)
#
# Uso:
#   make            compila os tres exercicios (.elf e .bin)
#   make ex2        compila so o exercicio 2
#   make clean      apaga os arquivos gerados
#
# Se o seu prefixo for outro, passe na linha de comando:
#   make CROSS=arm-tpse2-linux-musleabihf-

CROSS ?= arm-linux-
AS    = $(CROSS)as
LD    = $(CROSS)ld
OBJCOPY = $(CROSS)objcopy
OBJDUMP = $(CROSS)objdump

ASFLAGS = -march=armv7-a -mcpu=cortex-a8
LDFLAGS = -T linker.ld -nostdlib

PROGS = ex1_contador_sem_wdt ex2_contador_wdt ex3_contador_wdt_botao

all: $(addsuffix .bin,$(PROGS))

ex1: ex1_contador_sem_wdt.bin
ex2: ex2_contador_wdt.bin
ex3: ex3_contador_wdt_botao.bin

%.o: %.s
	$(AS) $(ASFLAGS) $< -o $@

%.elf: %.o linker.ld
	$(LD) $(LDFLAGS) $< -o $@

%.bin: %.elf
	$(OBJCOPY) -O binary $< $@

%.lst: %.elf
	$(OBJDUMP) -D $< > $@

clean:
	rm -f *.o *.elf *.bin *.lst

.PHONY: all ex1 ex2 ex3 clean
