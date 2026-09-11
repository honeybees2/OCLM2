.global _start

.section .text

_start:
main_loop:
    @ imprime o menu
    mov r0, #1
    ldr r1, =menu
    ldr r2, =menu_len
    ldr r2, [r2]
    mov r7, #4
    svc #0

    @ le a opc escolhida
    mov r0, #0
    ldr r1, =opcao_buf
    mov r2, #4
    mov r7, #3
    svc #0

    ldrb r0, [r1] @ pega o primeiro caractere digitado

    @ switch case na tora
    cmp r0, #'1'
    beq opcao1
    cmp r0, #'2'
    beq opcao2
    cmp r0, #'3'
    beq opcao3
    cmp r0, #'4'
    beq opcao4
    cmp r0, #'5'
    beq opcao5
    cmp r0, #'6'
    beq opcao6

    b main_loop

opcao1: @ mostrar mensagem 
    mov r0, #1
    ldr r1, =msg_hello
    mov r2, #17
    mov r7, #4
    svc #0
    b main_loop

opcao2: @ ler nome
    mov r0, #1
    ldr r1, =msg_pedir_nome
    mov r2, #20
    mov r7, #4
    svc #0

    mov r0, #0
    ldr r1, =nome_buf
    mov r2, #63
    mov r7, #3
    svc #0                    

    ldr r1, =nome_len
    str r0, [r1]

    b main_loop

opcao3: @ mostrar pid
    mov r7, #20
    svc #0                    @ getpid -> r0

    ldr r1, =fim_pid_buf
    bl int_to_ascii           @ r0 = início da string, r2 = tamanho

    @ monta "PID: " + número + "\n" em saida_pid
    ldr r3, =saida_pid
    ldr r4, =prefixo_pid
    mov r5, #0
copia_prefixo:
    cmp r5, #5
    beq fim_copia_prefixo
    ldrb r6, [r4, r5]
    strb r6, [r3, r5]
    add r5, r5, #1
    b copia_prefixo
fim_copia_prefixo:
    add r3, r3, #5
    mov r5, #0
copia_num:
    cmp r5, r2
    beq fim_copia_num
    ldrb r6, [r0, r5]
    strb r6, [r3, r5]
    add r5, r5, #1
    b copia_num
fim_copia_num:
    add r3, r3, r2
    mov r6, #10
    strb r6, [r3]

    add r2, r2, #6            @ 5 (prefixo) + digitos + 1 ('\n')
    mov r0, #1
    ldr r1, =saida_pid
    mov r7, #4
    svc #0

    b main_loop

opcao4: @ salvar nome em arquivo
    ldr r1, =nome_len
    ldr r1, [r1]
    cmp r1, #0
    beq main_loop

    ldr r0, =arquivo_nome
    mov r1, #65
    mov r2, #420
    mov r7, #5
    svc #0
    mov r4, r0

    mov r0, r4
    ldr r1, =nome_buf
    ldr r2, =nome_len
    ldr r2, [r2]
    mov r7, #4
    svc #0

    mov r0, r4
    mov r7, #6
    svc #0

    b main_loop

opcao5: @ mostrar nome
    ldr r1, =nome_len
    ldr r1, [r1]
    cmp r1, #0
    bne mostrar_nome

    mov r0, #1
    ldr r1, =msg_sem_nome
    ldr r2, =msg_sem_nome_len
    ldr r2, [r2]
    mov r7, #4
    svc #0
    b main_loop

mostrar_nome:
    mov r0, #1
    ldr r1, =nome_buf
    ldr r2, =nome_len
    ldr r2, [r2]
    mov r7, #4
    svc #0
    b main_loop


opcao6: @ sair
    mov r0, #0
    mov r7, #1
    svc #0

int_to_ascii:
    push {r4, r5, lr}
    mov r4, #0

    cmp r0, #0
    bne .loop
    sub r1, r1, #1
    mov r3, #'0'
    strb r3, [r1]
    mov r4, #1
    b .fim

.loop:
    cmp r0, #0
    beq .fim
    mov r2, #0
    mov r5, r0
.divide:
    cmp r5, #10
    blt .divide_fim
    sub r5, r5, #10
    add r2, r2, #1
    b .divide
.divide_fim:
    add r3, r5, #'0'
    sub r1, r1, #1
    strb r3, [r1]
    add r4, r4, #1
    mov r0, r2
    b .loop

.fim:
    mov r0, r1
    mov r2, r4
    pop {r4, r5, lr}
    bx lr

.section .data
menu:
    .ascii "=========================\n"
    .ascii "MENU\n"
    .ascii "=========================\n"
    .ascii "1 - Mostrar mensagem\n"
    .ascii "2 - Ler nome\n"
    .ascii "3 - Mostrar PID\n"
    .ascii "4 - Salvar nome em arquivo\n"
    .ascii "5 - Mostrar nome\n"
    .ascii "6 - Sair\n"
    .ascii "Opcao: "
menu_fim:
menu_len:
    .word menu_fim - menu

msg_hello:
    .ascii "Hello BeagleBone!\n"
msg_hello_fim:
msg_hello_len:
    .word msg_hello_fim - msg_hello

msg_pedir_nome:
    .ascii "Digite seu nome: "
msg_pedir_nome_fim:
msg_pedir_nome_len:
    .word msg_pedir_nome_fim - msg_pedir_nome

msg_sem_nome:
    .ascii "Nenhum nome a ser exibido!\n"
msg_sem_nome_fim:
msg_sem_nome_len:
    .word msg_sem_nome_fim - msg_sem_nome

prefixo_pid:
    .ascii "PID: "

arquivo_nome:
    .asciz "nome.txt"

.section .bss
opcao_buf:
    .skip 4
nome_buf:
    .skip 64
nome_len:
    .skip 4
pid_buf:
    .skip 12
fim_pid_buf:
saida_pid:
    .skip 20
