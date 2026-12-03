/* Clock */
.equ CM_PER_GPIO1_CLKCTRL, 0x44e000AC
.equ CM_RTC_RTC_CLKCTRL, 0x44E00800
.equ CM_RTC_CLKSTCTRL,  0x44E00804

/* Watch Dog Timer */
.equ WDT_BASE, 0x44E35000

/* GPIO */
.equ GPIO1_OE, 0x4804C134
.equ GPIO1_SETDATAOUT, 0x4804C194
.equ GPIO1_CLEARDATAOUT, 0x4804C190

/* RTC */
.equ RTC_BASE, 0x44E3E000

/* UART */
.equ UART0_BASE, 0x44E09000

/* CPSR */
.equ CPSR_I,   0x80
.equ CPSR_F,   0x40
.equ CPSR_IRQ, 0x12
.equ CPSR_USR, 0x10
.equ CPSR_FIQ, 0x11
.equ CPSR_SVC, 0x13
.equ CPSR_ABT, 0x17
.equ CPSR_UND, 0x1B
.equ CPSR_SYS, 0x1F

/* INT */
.equ INTC_BASE, 0x48200000
.equ INTC_ILR,  0x48200100
.equ INTC_MIR_CLEAR2, 0xC8       /* IRQs 64..95: bit = IRQ - 64 */
.equ INTC_MIR_SET2,   0xCC

/* DMTimer2 (interrupcao de overflow a cada 1 s) */
.equ CM_PER_TIMER2_CLKCTRL, 0x44E00080
.equ CLKSEL_TIMER2_CLK,     0x44E00508   /* 0=TCLKIN, 1=24 MHz, 2=32,768 kHz */
.equ TIMER2_BASE,           0x48040000
.equ TIMER_IRQSTATUS,       0x28
.equ TIMER_IRQENABLE_SET,   0x2C
.equ TIMER_IRQENABLE_CLR,   0x30
.equ TIMER_TCLR,            0x38
.equ TIMER_TCRR,            0x3C
.equ TIMER_TLDR,            0x40
.equ TIMER_TWPS,            0x48
.equ TIMER2_IRQ,            68           /* TRM tabela 6-1 */

/* 32768 Hz: o contador conta de TIMER_RELOAD ate 0xFFFFFFFF (2^32 - 0xFFFF8000 = 32768 ciclos = 1 s) */
.equ TIMER_RELOAD,          0xFFFF8000

//.equ VECTOR_BASE, 0x4030CE20
.equ VECTOR_BASE, 0x4030CE00
//.equ VECTOR_BASE, 0x4030FC00


/*******************************
Stack
/*******************************/
.set StackModeSize,  0x100

.equ StackUSR, (_stack_end - 0*StackModeSize)
.equ StackFIQ, (_stack_end - 1*StackModeSize)
.equ StackIRQ, (_stack_end - 2*StackModeSize)
.equ StackSVC, (_stack_end - 3*StackModeSize)
.equ StackABT, (_stack_end - 4*StackModeSize)
.equ StackUND, (_stack_end - 5*StackModeSize)
.equ StackSYS, (_stack_end - 6*StackModeSize)


.section .text,"ax"
         .code 32
         .align 4

/* Vector table */
.global _vector_table

_vector_table:
    ldr   pc, _reset     /* reset - _start           */
    ldr   pc, _undf      /* undefined - _undf        */
    ldr   pc, _swi       /* SWI - _swi               */
    ldr   pc, _pabt      /* program abort - _pabt    */
    ldr   pc, _dabt      /* data abort - _dabt       */
    nop                  /* reserved                 */
    ldr   pc, _irq       /* IRQ - read the VIC       */
    ldr   pc, _fiq       /* FIQ - _fiq               */

_reset: .word _start
_undf:  .word 0x4030CE24 /* undefined               */
_swi:   .word 0x4030CE28 /* SWI                     */
_pabt:  .word 0x4030CE2C /* program abort           */
_dabt:  .word 0x4030CE30 /* data abort              */
         nop
_irq:   .word 0x4030CE38  /* IRQ                     */
_fiq:   .word 0x4030CE3C  /* FIQ                     */


/* Startup Code */
_start:

    /* Configure CP15 */
    bl .cp15_configure
    

      
    /* init */
    mrs r0, cpsr
    bic r0, r0, #0x1F            // clear mode bits
    orr r0, r0, #CPSR_SVC        // set SVC mode
    orr r0, r0, #(CPSR_F | CPSR_I)        // disable FIQ and IRQ
    msr cpsr, r0


   /* Stack setup */
   mov r0, #(CPSR_I | CPSR_F) | CPSR_SVC
   msr cpsr_c, r0
   ldr sp,=StackSVC
  
   mov r0, #(CPSR_I | CPSR_F) | CPSR_IRQ
   msr cpsr_c, r0
   ldr sp,=StackIRQ

   mov r0, #(CPSR_I | CPSR_F) | CPSR_FIQ
   msr cpsr_c, r0
   ldr sp,=StackFIQ

   mov r0, #(CPSR_I | CPSR_F) | CPSR_UND
   msr cpsr_c, r0
   ldr sp,=StackUND

   mov r0, #(CPSR_I | CPSR_F) | CPSR_ABT
   msr cpsr_c, r0
   ldr sp,=StackABT

   mov r0, #(CPSR_I | CPSR_F) | CPSR_SYS
   msr cpsr_c, r0
   ldr sp,=StackSYS

//   mov r0, #(CPSR_I | CPSR_F) | CPSR_USR
   mov r0, # CPSR_USR
   msr cpsr_c, r0
   ldr sp,=StackUSR

         
    /* Exceptions */
    ldr r0, _swi
    ldr r1, =.swi_handler
    str r1, [r0]
    

    ldr r0, =_irq
    ldr r1, =.irq_handler
    str r1, [r0]
   
   
       
    /* Hardware setup */
    bl .gpio_setup
    bl .disable_wdt
    bl .rtc_setup

    /* flag de "passou 1 s" (a .bss nao e zerada), depois o timer de 1 s */
    ldr r0, =tick_flag
    mov r1, #0
    str r1, [r0]
    bl .timer_setup


    /* Enable global irq */
    mrs r0, cpsr
    and r0, r0, #~(CPSR_I)
    msr cpsr, r0
    
       /* Print Hello World */
    ldr r0, =hello
    bl .print_string
    bl .print_time
    
 

    

/* Main Loop */
.main_loop:
    
       
    /* logical 1 turns on the led, TRM 25.3.4.2.2.2 */
    ldr r0, =GPIO1_CLEARDATAOUT
    ldr r1, =(1<<21)
    str r1, [r0]
    bl .delay_1s

    ldr r0, =GPIO1_SETDATAOUT
    ldr r1, =(1<<21)
    str r1, [r0]
    bl .delay_1s

    b .main_loop    



/********************************************************
CP15 CONFIGURE
********************************************************/
.cp15_configure:
    stmfd sp!,{r0-r2,lr}

    // 2016: Brian Fraser's Fix for UBoot Messing with Interrupts
    // Disable the MMU, instruction and data caches.
    // Without this, the ISRs seem not to work with the latest UBoot code (2016)
    //SUB r0, r0, r0
    //MCR p15, 0, r0, c1, c0, 0

    /* Set V=0 in CP15 SCTRL register - for VBAR to point to vector */
    mrc    p15, 0, r0, c1, c0, 0    // Read CP15 SCTRL Register
    bic    r0, #(1 << 13)           // V = 0
    mcr    p15, 0, r0, c1, c0, 0    // Write CP15 SCTRL Register

    /* Set vector address in CP15 VBAR register */
    ldr     r0, =_vector_table
    mcr     p15, 0, r0, c12, c0, 0  //Set VBAR */


    ldmfd sp!,{r0-r2,pc}

/********************************************************
GPIO SETUP
********************************************************/
.gpio_setup:
    /* set clock for GPIO1, TRM 8.1.12.1.31 */
    ldr r0, =CM_PER_GPIO1_CLKCTRL
    ldr r1, =0x40002
    str r1, [r0]

    /* set pin 21 for output, led USR0, TRM 25.3.4.3 */
    ldr r0, =GPIO1_OE
    ldr r1, [r0]
    bic r1, r1, #(0xf<<21)
    str r1, [r0]
    bx lr
/********************************************************/

/********************************************************
Imprime uma string até o '\0'
// R0 -> Endereço da string
/********************************************************/
.print_string:
    stmfd sp!,{r0-r2,lr}
    mov r1, r0
.print:
    ldrb r0,[r1],#1
    and r0, r0, #0xff
    cmp r0, #0
    beq .end_print
    bl .uart_putc
    b .print
    
.end_print:
    ldmfd sp!,{r0-r2,pc}
/********************************************************/

/********************************************************
DELAY
********************************************************/
.delay:
    ldr r1, =0xfffffff
.wait:
    sub r1, r1, #0x1
    cmp r1, #0
    bne .wait
    bx lr
/********************************************************/
/* Espera 1 s: limpa a flag e fica ate a ISR do timer (a cada 1 s) marcar de novo */
.delay_1s:
    stmfd sp!,{r0-r2,lr}
    ldr  r0,=tick_flag
    mov  r1, #setenv ipaddr 10.4.1.2; setenv serverip 10.4.1.1; tftp 0x80000000 relogio.bin; go 0x800000000
    str  r1, [r0]
.wait_tick:
    ldr  r2, [r0]
    cmp  r2, #0
    beq  .wait_tick
    ldmfd sp!,{r0-r2,pc}
/********************************************************
Division
//Input  --> Num: R0, Den: R1 
//Output --> Quot: R0, Rem: R2
********************************************************/
div:
    mov r2, r0
    mov r3, r1
    mov r0, #0
div_loop:
    cmp r2,r3
    blt fim_div 
    sub r2, r2, r3
    add r0, r0, #1
    b div_loop
fim_div:
    bx lr  
/********************************************************/

/********************************************************
Limpa memória
R0-> Endereço
R1-> Tamanho
/********************************************************/
.memory_clear:
    stmfd sp!,{r0-r2,lr}
    add     r1, r1, r0
    mov     r2, #0
0:
    cmp     r0, r1
    strlt   r2, [r0], #4
    blt     0b
    ldmfd sp!,{r0-r2,pc}

/********************************************************
Imprime n caracteres de uma string
// R0 -> Endereço da string R1-> Número de caracteres
/********************************************************/
.print_nstring:
    stmfd sp!,{r0-r2,lr}
    mov r2, r0
.print_n:
    ldrb r0,[r2],#1
    bl .uart_putc
    subs r1, r1, #1
    beq .end_print
    b .print_n
    
.end_print_n:
    ldmfd sp!,{r0-r2,pc}
    
/********************************************************/


/********************************************************
Converte HEX para ASCCI
********************************************************/
.hex_to_ascii:
    stmfd sp!,{r0-r3,lr}
    mov r1, r0

    mov r0, #0
    mov r3, #28
    ldr r2, =ascii

ascii_loop:
    mov r0, r1, LSR r3
    and r0, r0, #0x0f 
    ldrb r0, [r2, r0]
    bl .uart_putc
    subs r3, r3, #4
    bne ascii_loop
    mov r0, r1
    and r0, r0, #0x0f 
    ldrb r0, [r2, r0]
    bl .uart_putc

    ldmfd sp!,{r0-r3,pc}
/********************************************************/

/********************************************************
Converte int (de de 0 a 99) to ascii
********************************************************/
.int_to_ascii:
    stmfd sp!,{r0-r2,lr}
    mov r1, #10
    bl div
    add r0, r0, #0x30
    bl .uart_putc
    add r0, r2, #0x30
    bl .uart_putc
    ldmfd sp!, {r0-r2, pc}
/********************************************************/
/********************************************************
RTC SETUP 
********************************************************/
.rtc_setup:

    /* Save context */	
    stmfd sp!,{r0-r1,lr}

    /*  Clock enable for RTC TRM 8.1.12.6.1 */
    ldr r0, =CM_RTC_CLKSTCTRL
    ldr r1, =0x2
    str r1, [r0]
    ldr r0, =CM_RTC_RTC_CLKCTRL
    str r1, [r0]

    /* Disable write protection TRM 20.3.5.23 e 20.3.5.24 */
    ldr r0, =RTC_BASE
    ldr r1, =0x83E70B13
    str r1, [r0, #0x6c]
    ldr r1, =0x95A4F1E0
    str r1, [r0, #0x70]
    
    /* Select external clock*/
    ldr r1, =0x48
    str r1, [r0, #0x54]



    /* O RTC nao gera mais interrupcao: so mantem a hora.
       (INTERRUPTS_REG = 0 desliga a interrupcao periodica de 1 s) */
    ldr r1, =0x00
    str r1, [r0, #0x48]

    /* Enable RTC */
    ldr r0, =RTC_BASE
    ldr r1, =(1<<0)
    str r1, [r0, #0x40]  

.wait_rtc_update:
    ldr r1, [r0, #0x44]
    and r1, r1, #1
    cmp r1, #0
    bne .wait_rtc_update

    /* Mascara a interrupcao do RTC (IRQ 75 = bit 11 do MIR2) no INTC */
    ldr r0, =INTC_BASE
    ldr r1, =(1<<11)
    str r1, [r0, #INTC_MIR_SET2]

    /* Load context */
    ldmfd sp!,{r0-r1,pc}

/********************************************************/
/********************************************************
TIMER SETUP (DMTimer2, estouro a cada 1 s, interrupcao IRQ 68)
Clock de 32,768 kHz: com recarga automatica em TIMER_RELOAD
o contador estoura a cada 32768 ciclos = 1 s.
********************************************************/
.timer_setup:
    stmfd sp!,{r0-r2,lr}

    /* Clock do modulo Timer2 (CM_PER_TIMER2_CLKCTRL: MODULEMODE = enable) */
    ldr r0, =CM_PER_TIMER2_CLKCTRL
    ldr r1, =0x2
    str r1, [r0]
.wait_timer_clk:
    ldr r1, [r0]
    and r1, r1, #(3<<16)         /* IDLEST = 0: modulo funcional */
    cmp r1, #0
    bne .wait_timer_clk

    /* Fonte do clock do Timer2: 32,768 kHz */
    ldr r0, =CLKSEL_TIMER2_CLK
    ldr r1, =0x2
    str r1, [r0]
.wait_timer_sel:
    ldr r1, [r0]
    cmp r1, #0x2
    bne .wait_timer_sel

    ldr r0, =TIMER2_BASE

    /* Para o timer (o U-Boot usa o Timer2) e limpa interrupcoes pendentes */
    bl .timer_wait_write
    mov r1, #0
    str r1, [r0, #TIMER_TCLR]
    mov r1, #7
    str r1, [r0, #TIMER_IRQENABLE_CLR]
    str r1, [r0, #TIMER_IRQSTATUS]

    /* Valor de recarga e valor inicial do contador */
    bl .timer_wait_write
    ldr r1, =TIMER_RELOAD
    str r1, [r0, #TIMER_TLDR]
    bl .timer_wait_write
    str r1, [r0, #TIMER_TCRR]

    /* Habilita a interrupcao de overflow (bit 1) */
    mov r1, #2
    str r1, [r0, #TIMER_IRQENABLE_SET]

    /* Timer2 (IRQ 68) no INTC: prioridade 0, IRQ (nao FIQ), desmascarada */
    ldr r0, =INTC_ILR
    mov r1, #0
    str r1, [r0, #(4*TIMER2_IRQ)]
    ldr r0, =INTC_BASE
    mov r1, #(1<<(TIMER2_IRQ-64))
    str r1, [r0, #INTC_MIR_CLEAR2]

    /* Liga o timer: ST = 1 (start), AR = 1 (recarga automatica) */
    ldr r0, =TIMER2_BASE
    bl .timer_wait_write
    mov r1, #3
    str r1, [r0, #TIMER_TCLR]

    ldmfd sp!,{r0-r2,pc}

/* Espera as escritas pendentes do timer (TWPS = 0). r0 = TIMER2_BASE */
.timer_wait_write:
    ldr r2, [r0, #TIMER_TWPS]
    cmp r2, #0
    bne .timer_wait_write
    bx lr
/********************************************************/
/********************************************************
UART0 PUTC (Default configuration)  
********************************************************/
.uart_putc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_tx_fifo_empty:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<5)
    cmp r2, #0
    beq .wait_tx_fifo_empty

    strb    r0, [r1]
    ldmfd sp!,{r1-r2,pc}

/********************************************************
UART0 GETC (Default configuration)  
********************************************************/
.uart_getc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_rx_fifo:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<0)
    cmp r2, #0
    beq .wait_rx_fifo

    ldrb    r0, [r1]
    ldmfd sp!,{r1-r2,pc}
/********************************************************/
/********************************************************
  WDT disable sequence (see TRM 20.4.3.8):
    1- Write XXXX AAAAh in WDT_WSPR.
    2- Poll for posted write to complete using WDT_WWPS.W_PEND_WSPR. (bit 4)
    3- Write XXXX 5555h in WDT_WSPR.
    4- Poll for posted write to complete using WDT_WWPS.W_PEND_WSPR. (bit 4)
    
  Registers (see TRM 20.4.4.1):
    WDT_BASE -> 0x44E35000
    WDT_WSPR -> 0x44E35048
    WDT_WWPS -> 0x44E35034
********************************************************/
.disable_wdt:
    /* TRM 20.4.3.8 */
    stmfd sp!,{r0-r1,lr}
    ldr r0, =WDT_BASE
    
    ldr r1, =0xAAAA
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldr r1, =0x5555
    str r1, [r0, #0x48]
    bl .poll_wdt_write

    ldmfd sp!,{r0-r1,pc}

.poll_wdt_write:
    ldr r1, [r0, #0x34]
    and r1, r1, #(1<<4)
    cmp r1, #0
    bne .poll_wdt_write
    bx lr
/********************************************************/

.dec_digit_to_ascii:
	add r0,r0,#0x30
	bx lr

.hex_digit_to_ascii:
       stmfd sp!,{r0-r2,lr} 
       ldr r1, =ascii
       ldrb r0, [r1, r0]
       
       ldmfd sp!, {r0-r2, pc}
/********************************************************
Imprime hora do RTC
(see TRM 20.3.5.1 - 20.3.5.3)
********************************************************/
.rtc_to_ascii:
    stmfd sp!,{r0-r2,lr} 
    mov r2, r0
    
    and r0, r2, #0x70
    
    mov r0, r0, LSR #4
    bl .dec_digit_to_ascii
    bl .uart_putc

    and r0, r2, #0x0f
    add r0,r0,#0x30 
    bl .uart_putc

    ldmfd sp!, {r0-r2, pc}

.print_time:
    stmfd sp!,{r0-r2,lr}
    ldr r1,=RTC_BASE
    ldr r0, [r1, #8] //hours
    bl .rtc_to_ascii

    ldr r0,=':'
    bl .uart_putc

    ldr r0, [r1, #4] //minutes
    bl .rtc_to_ascii

    ldr r0,=':'
    bl .uart_putc

    ldr r0, [r1, #0] //seconds
    bl .rtc_to_ascii

    ldr r0,='\r'
    bl .uart_putc
    ldmfd sp!, {r0-r2, pc}
/********************************************************/

/********************************************************
TIMER ISR (DMTimer2, a cada 1 s)
********************************************************/
.timer_isr:
    stmfd sp!, {r0-r2, lr}

    /* limpa a interrupcao de overflow no timer (IRQSTATUS bit 1) */
    ldr r0, =TIMER2_BASE
    mov r1, #2
    str r1, [r0, #TIMER_IRQSTATUS]

    /* avisa o laco principal que passou 1 s */
    ldr r0, =tick_flag
    mov r1, #1
    str r1, [r0]

    /*print time*/
    bl .print_time

    ldmfd sp!, {r0-r2, pc}
    


/********************************************************
IRQ Handler
********************************************************/
.irq_handler:
        sub lr, lr, #4          /* retorno de IRQ: volta para a instrucao interrompida */
        stmfd sp!, {r0-r3, r11, lr}
        mrs r11, spsr

 	/* Interrupt Source */
	ldr r0,=INTC_BASE
	ldr r1, [r0, #0x40]

	/* if timer2 interrupt */
	and r1,r1, #0x7f
	cmp r1, #TIMER2_IRQ  /* TRM 6.3 Table 6-1*/

	bleq .timer_isr


        /* new IRQ */
        ldr r0, =INTC_BASE 
        ldr r1, =0x1
        str r1, [r0, #0x48]

        /*Data Sync Barrier */
	dsb
        msr spsr, r11
        ldmfd sp!, {r0-r3, r11, pc}^



/********************************************************/

/********************************************************/
.fiq_handler:
   b .      // infinite loop
/********************************************************/
.undefined_handler:
   b .     
/********************************************************/
.swi_handler:
   b .
/********************************************************/
.prefetch_abort_handler:
   b .      
/********************************************************/
.data_abort_handler:
   b .      
/********************************************************/




.section .rodata


hello:                   .asciz "Hello world!!!\n\r"
irq_mode_msg:            .asciz "IRQ Mode!\n\r"
fiq_mode_msg:            .asciz "FIQ Mode!\n\r"
prefetch_abort_msg:      .asciz "Prefetch Abort!\n\r"
data_abort_msg:          .asciz "Data Abort!\n\r"
undefined_exception_msg: .asciz "Undefined Exception!\n\r"
swi_msg:                 .asciz "Software Interrupt!\n\r"
ascii:                   .asciz "0123456789ABCDEF"
dash:                    .asciz "-------------------------\n\r"
hex_prefix:              .asciz "0x"
CRLF:                    .asciz "\n\r"
dump_separator:          .asciz "  :  "



.section .data
.align 4

.section .bss
.align 4

_buffer: .fill 0x10

/* ficou 1 s? a ISR do timer escreve 1 (zerada no _start) */
tick_flag: .fill 4

/*
.section .stack
.align 256
_stack_start: .fill 0x800
_stack_end: .fill 0
*/