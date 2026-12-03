/********************************************************
Limpa a seção BSS
/********************************************************/
.clear_bss:
    stmfd sp!,{r0-r2,lr}
    ldr     r0, =__bss_start__
    ldr     r1, =__bss_size__
    add     r1, r0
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
Divisao sem sinal (o Cortex-A8 nao tem UDIV)
// Input  --> Num: R0, Den: R1
// Output --> Quot: R0, Rem: R1   (altera R2, R3, R12)
/********************************************************/
.udivmod:
    mov r2, r0
    mov r0, #0
    mov r3, #0
    mov r12, #32
1:  movs r2, r2, lsl #1         // bit mais alto do numerador vai para o carry
    adc r3, r3, r3              // resto = resto*2 + carry
    cmp r3, r1
    subcs r3, r3, r1            // resto >= denominador: subtrai...
    adc r0, r0, r0              // ...e entra 1 no quociente (carry do cmp)
    subs r12, r12, #1
    bne 1b
    mov r1, r3
    bx lr

/********************************************************
Imprime um numero sem sinal em decimal (0 a 4294967295)
// R0 -> Numero   (preserva todos os registradores)
/********************************************************/
.print_dec:
    stmfd sp!,{r0-r5,r12,lr}
    sub sp, sp, #12             // buffer para os digitos (maximo 10)
    mov r4, r0
    add r5, sp, #12             // escreve de tras para frente
1:  mov r0, r4
    mov r1, #10
    bl .udivmod
    mov r4, r0                  // novo valor = quociente
    add r1, r1, #'0'            // resto -> ASCII
    strb r1, [r5, #-1]!
    cmp r4, #0
    bne 1b
2:  add r0, sp, #12             // fim do buffer
    cmp r5, r0
    bhs 3f
    ldrb r0, [r5], #1
    bl .uart_putc
    b 2b
3:  add sp, sp, #12
    ldmfd sp!,{r0-r5,r12,pc}
/********************************************************/

/********************************************************
Converte HEX para ASCII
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


