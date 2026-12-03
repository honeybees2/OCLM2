/* my_printf em assembly ARM 32 bits, bare-metal, BeagleBone Black (UART0).
 *
 * Suporta: %c %s %d %u %x %X %p e %%.
 * Saida pela UART0 (console serial, 115200 8N1), ja inicializada pelo U-Boot.
 * '\n' e enviado como "\r\n".
 *
 * Chamada (AAPCS): r0 = formato, r1-r3 = primeiros argumentos,
 * demais argumentos na pilha (ordem normal do C).
 *
 * Carregue pelo U-Boot em 0x82000000 (mesmo linker.ld dos outros exercicios). */
.global _start

.equ UART0_BASE,   0x44E09000
.equ UART_THR,     0x00
.equ UART_LSR,     0x14
.equ LSR_TX_EMPTY, 0x20

.equ STACK_TOP,    0x83000000

.section .rodata
fmt1:      .asciz "Ola, %s! %c %%\n"
fmt2:      .asciz "d=%d u=%u x=%x X=%X p=%p c=%c s=%s\n"
str_nome:  .asciz "BeagleBone"
str_ola:   .asciz "ola"
str_null:  .asciz "(null)"

.section .text

/* ---------------- programa de teste ---------------- */
_start:
    ldr sp, =STACK_TOP

    /* my_printf("Ola, %s! %c %%\n", "BeagleBone", 'Z') */
    ldr r0, =fmt1
    ldr r1, =str_nome
    mov r2, #'Z'
    bl my_printf

    /* 7 argumentos: 3 em registradores e 4 na pilha */
    ldr r4, =0xCAFE
    ldr r5, =fmt1              /* so um endereco qualquer para o %p */
    mov r6, #'A'
    ldr r7, =str_ola
    push {r4-r7}               /* r4 no menor endereco = 4o argumento */
    ldr r0, =fmt2
    mvn r1, #122               /* -123 */
    mvn r2, #0                 /* 0xFFFFFFFF = 4294967295 sem sinal */
    ldr r3, =0xDEADBEEF
    bl my_printf
    add sp, sp, #16

hang:
    b hang

/* ---------------- putc_raw: r0 = caractere (altera r1, r2) ---------------- */
putc_raw:
    ldr r1, =UART0_BASE
1:  ldr r2, [r1, #UART_LSR]
    tst r2, #LSR_TX_EMPTY
    beq 1b
    strb r0, [r1, #UART_THR]
    bx lr

/* ---------------- putc: converte '\n' em "\r\n" (altera r0-r2) ---------------- */
putc:
    push {lr}
    cmp r0, #10
    bne 1f
    mov r0, #13
    bl putc_raw
    mov r0, #10
1:  bl putc_raw
    pop {pc}

/* ---------------- udivmod: r0 = n, r1 = d  ->  r0 = quociente, r1 = resto ----------------
 * Divisao por deslocamento e subtracao (o Cortex-A8 nao tem UDIV).
 * Altera r2, r3, r12. */
udivmod:
    mov r2, r0
    mov r0, #0
    mov r3, #0
    mov r12, #32
1:  movs r2, r2, lsl #1        /* bit mais alto de n vai para o carry */
    adc r3, r3, r3             /* resto = resto*2 + carry */
    cmp r3, r1
    subcs r3, r3, r1           /* se resto >= d, subtrai... */
    adc r0, r0, r0             /* ...e entra 1 no quociente (carry do cmp) */
    subs r12, r12, #1
    bne 1b
    mov r1, r3
    bx lr

/* ---------------- print_str: r0 = ponteiro da string ---------------- */
print_str:
    push {r4, lr}
    cmp r0, #0
    ldreq r0, =str_null
    mov r4, r0
1:  ldrb r0, [r4], #1
    cmp r0, #0
    beq 2f
    bl putc
    b 1b
2:  pop {r4, pc}

/* ---------------- print_uint: r0 = valor, r1 = base, r2 = offset das letras ----------------
 * r2 = 55 ('A'-10) para maiusculas, 87 ('a'-10) para minusculas. */
print_uint:
    push {r4-r7, lr}
    sub sp, sp, #40            /* buffer para os digitos */
    mov r4, r0
    mov r5, r1
    mov r6, r2
    add r7, sp, #40            /* escreve de tras para frente */
1:  mov r0, r4
    mov r1, r5
    bl udivmod
    mov r4, r0                 /* novo valor = quociente */
    cmp r1, #10
    addlo r1, r1, #'0'
    addhs r1, r1, r6
    strb r1, [r7, #-1]!
    cmp r4, #0
    bne 1b
    add r5, sp, #40            /* fim do buffer */
2:  cmp r7, r5
    bhs 3f
    ldrb r0, [r7], #1
    bl putc
    b 2b
3:  add sp, sp, #40
    pop {r4-r7, pc}

/* ---------------- print_int: r0 = valor com sinal ---------------- */
print_int:
    push {lr}
    cmp r0, #0
    bge 1f
    push {r0}
    mov r0, #'-'
    bl putc
    pop {r0}
    rsb r0, r0, #0
1:  mov r1, #10
    mov r2, #55
    bl print_uint
    pop {pc}

/* ---------------- my_printf(const char *fmt, ...) ---------------- */
my_printf:
    push {r1-r3}               /* argumentos de registrador ficam colados aos da pilha */
    push {r4-r7, lr}
    mov r4, r0                 /* r4 = ponteiro do formato */
    add r5, sp, #20            /* r5 = ponteiro para o proximo argumento */

pf_loop:
    ldrb r0, [r4], #1
    cmp r0, #0
    beq pf_done
    cmp r0, #'%'
    beq pf_spec
    bl putc
    b pf_loop

pf_spec:
    ldrb r0, [r4], #1
    cmp r0, #0
    beq pf_done
    cmp r0, #'%'
    beq pf_pct
    cmp r0, #'c'
    beq pf_c
    cmp r0, #'s'
    beq pf_s
    cmp r0, #'d'
    beq pf_d
    cmp r0, #'u'
    beq pf_u
    cmp r0, #'x'
    beq pf_x
    cmp r0, #'X'
    beq pf_X
    cmp r0, #'p'
    beq pf_p
    /* formato desconhecido: imprime como veio */
    mov r6, r0
    mov r0, #'%'
    bl putc
    mov r0, r6
    bl putc
    b pf_loop

pf_pct:
    mov r0, #'%'
    bl putc
    b pf_loop

pf_c:
    ldr r0, [r5], #4
    bl putc
    b pf_loop

pf_s:
    ldr r0, [r5], #4
    bl print_str
    b pf_loop

pf_d:
    ldr r0, [r5], #4
    bl print_int
    b pf_loop

pf_u:
    ldr r0, [r5], #4
    mov r1, #10
    mov r2, #55
    bl print_uint
    b pf_loop

pf_x:
    ldr r0, [r5], #4
    mov r1, #16
    mov r2, #87                /* letras minusculas */
    bl print_uint
    b pf_loop

pf_X:
    ldr r0, [r5], #4
    mov r1, #16
    mov r2, #55                /* letras maiusculas */
    bl print_uint
    b pf_loop

pf_p:
    mov r0, #'0'
    bl putc
    mov r0, #'x'
    bl putc
    ldr r0, [r5], #4
    mov r1, #16
    mov r2, #87
    bl print_uint
    b pf_loop

pf_done:
    pop {r4-r7, lr}
    add sp, sp, #12            /* descarta r1-r3 salvos */
    bx lr
