/* Exercicio 2: contador binario 0..15 nos LEDs com WDT1 habilitado.
 * O watchdog e configurado (~5 s) e "alimentado" a cada passo do contador. */
.global _start

.section .text

/* Clock */
.equ CM_PER_GPIO1_CLKCTRL, 0x44e000AC

/* Watch Dog Timer (WDT1) */
.equ WDT_BASE, 0x44E35000
.equ WDT_WLDR, 0x2C
.equ WDT_WTGR, 0x30
.equ WDT_WWPS, 0x34
.equ WDT_WSPR, 0x48

/* bits de WWPS (write pending) */
.equ PEND_WLDR, 0x04
.equ PEND_WTGR, 0x08
.equ PEND_WSPR, 0x10

/* Clock 32768 Hz: timeout = (2^32 - WLDR) / 32768
 * 0x28000 = 163840 ciclos => 5 s  =>  WLDR = 0xFFFD8000 */
.equ WDT_LOAD, 0xFFFD8000

/* GPIO */
.equ GPIO1_OE, 0x134
.equ GPIO1_SETDATAOUT, 0x194
.equ GPIO1_CLEARDATAOUT, 0x190

.equ MASK_GPIO1_CLKCTRL, 0x00040002
.equ SOC_CM_PER_REGS,  0x44E00000
.equ CM_PER_GPIO1,     0xAC
.equ ADDR_CM_PER_GPIO1, (SOC_CM_PER_REGS + CM_PER_GPIO1)
.equ SOC_CONTROL_REGS, 0x44E10000

.equ CM_conf_gpmc_a5, SOC_CONTROL_REGS + 0x0854
.equ CM_conf_gpmc_a6, SOC_CONTROL_REGS + 0x0858
.equ CM_conf_gpmc_a7, SOC_CONTROL_REGS + 0x085C
.equ CM_conf_gpmc_a8, SOC_CONTROL_REGS + 0x0860

.equ SOC_GPIO_1_REGS, 0x4804C000

.equ PAD_GPIO, 0x7

.equ LED_SHIFT, 21
.equ LED_MASK,  0x01E00000

.equ DELAY, 0x10000000

/* espera o registro do WDT terminar a escrita (r0 = WDT_BASE) */
.macro wdt_wait bit
1:  ldr r2, [r0, #WDT_WWPS]
    tst r2, #\bit
    bne 1b
.endm

_start:
    /* Clock do GPIO1 */
    ldr r0, =ADDR_CM_PER_GPIO1
    ldr r1, =MASK_GPIO1_CLKCTRL
    ldr r2, [r0]
    orr r2, r2, r1
    str r2, [r0]

    /* --- Configura e habilita o WDT1 --- */
    ldr r0, =WDT_BASE

    /* para o WDT para poder reconfigurar (sequencia AAAA / 5555) */
    ldr r1, =0xAAAA
    str r1, [r0, #WDT_WSPR]
    wdt_wait PEND_WSPR
    ldr r1, =0x5555
    str r1, [r0, #WDT_WSPR]
    wdt_wait PEND_WSPR

    /* novo valor de recarga */
    ldr r1, =WDT_LOAD
    str r1, [r0, #WDT_WLDR]
    wdt_wait PEND_WLDR

    /* dispara recarga do contador com WLDR */
    mov r6, #1
    str r6, [r0, #WDT_WTGR]
    wdt_wait PEND_WTGR

    /* habilita (sequencia BBBB / 4444) */
    ldr r1, =0xBBBB
    str r1, [r0, #WDT_WSPR]
    wdt_wait PEND_WSPR
    ldr r1, =0x4444
    str r1, [r0, #WDT_WSPR]
    wdt_wait PEND_WSPR

    /* Pinmux dos LEDs */
    ldr r1, =PAD_GPIO
    ldr r0, =CM_conf_gpmc_a5
    str r1, [r0]
    ldr r0, =CM_conf_gpmc_a6
    str r1, [r0]
    ldr r0, =CM_conf_gpmc_a7
    str r1, [r0]
    ldr r0, =CM_conf_gpmc_a8
    str r1, [r0]

    /* LEDs como saida */
    ldr r0, =SOC_GPIO_1_REGS
    ldr r5, =LED_MASK
    ldr r1, [r0, #GPIO1_OE]
    bic r1, r1, r5
    str r1, [r0, #GPIO1_OE]

    mov r4, #0

loop:
    str r5, [r0, #GPIO1_CLEARDATAOUT]
    mov r1, r4, lsl #LED_SHIFT
    str r1, [r0, #GPIO1_SETDATAOUT]

    ldr r2, =DELAY
delay:
    subs r2, r2, #1
    bne delay

    /* alimenta o watchdog (WTGR precisa receber valor diferente do anterior) */
    ldr r7, =WDT_BASE
    add r6, r6, #1
    str r6, [r7, #WDT_WTGR]
    /* espera a escrita terminar */
feed_wait:
    ldr r2, [r7, #WDT_WWPS]
    tst r2, #PEND_WTGR
    bne feed_wait

    add r4, r4, #1
    and r4, r4, #0xF
    b loop
