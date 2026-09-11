.global _start

.section .text

_start:
    @ 20 -> sys get pid
    mov r7, #20
    @ pede o pid ao linux
    svc #0                    

    @ carrega em r1 o endereço final do buffer onde vai armazenar o pid
    @ passa o final pois é de tras pra frente
    ldr r1, =fim_buffer
    @ bl -> branch with link: pula para a função e salva a volta.
    bl int_to_ascii          

    @ salva o endereço do texto convertido (que voltou em r0) no r5 para não perdê-lo
    mov r5, r0
    @ salva o tamanho do texto convertido (que voltou em r2) no r6                 
    mov r6, r2                

    @ carrega o endereco da var saida
    ldr r3, =saida
    @ carrega endereco o prefixo 
    ldr r4, =prefixo
    @ zera o contador que sera usado como indice no loop
    mov r0, #0

copia_prefixo:
    @ 5 é o tamanho do prefixo
    cmp r0, #5
    @ beq -> branch if equal
    beq fim_copia_prefixo
    @ pega uma única letra do prefixo (endereço base r4 + deslocamento r0) e coloca em r2
    ldrb r2, [r4, r0] @ load register byte
    @ pega essa letra que está em r2 e guarda na saida (endereço base r3 + deslocamento r0)
    strb r2, [r3, r0] @ store register byte
    @ soma 1 no contador
    add r0, r0, #1
    b copia_prefixo

fim_copia_prefixo:
    @ zera o contador para o prox loop
    mov r0, #0

copia_numero:
    cmp r0, r6
    @ se copoiou todos os digitos sai do loop
    beq fim_copia_numero
    @ pega um dígito do número convertido (endereço r5 + deslocamento r0) e coloca em r2
    ldrb r2, [r5, r0]
    @ endereço da saída r3 + os 5 espaços já ocupados por "PID: "
    add r4, r3, #5
    strb r2, [r4, r0]
    add r0, r0, #1
    b copia_numero

fim_copia_numero:
    add r4, r3, #5
    add r4, r4, r6
    @ 10 na tabela ascii é quebra de linha
    mov r0, #10
    @ salva o \n no final da frase
    strb r0, [r4]

    @ tamanho total para imprimir
    add r2, r6, #6
    @ std out
    mov r0, #1
    ldr r1, =saida
    @ sys write
    mov r7, #4
    svc #0

    mov r0, #0
    mov r7, #1
    svc #0

int_to_ascii:
    @ salva os registradores na pilha
    push {r4, r5, lr}
    @ zera o contador de quantos digitos o numeor tem
    mov r4, #0

    cmp r0, #0
    bne .loop
    @ se for zero recua uma posicao na memoria do buffer
    sub r1, r1, #1
    @ coloca o caractere 0 em r3
    mov r3, #'0'
    @ salva o 0 na memoria
    strb r3, [r1]
    @ registra que o tamnaho da string é q
    mov r4, #1
    @ cabou
    b .fim

.loop:
    cmp r0, #0
    beq .fim
    @ r2 vai ser o "resultado" da "divisao"
    mov r2, #0
    @ cp o numero a ser dividido pra r5
    mov r5, r0

@ divisao usando subtracao 
.divide:
    cmp r5, #10
    blt .divide_fim
    sub r5, r5, #10
    add r2, r2, #1
    b .divide

.divide_fim:
    @ soma o valor do dígito (r5) com o valor ascii de '0' (48). isso converte um digito numerico solto no CARACTERE de texto correspondente
    add r3, r5, #'0'
    @ recua 1 byte na memoria
    @ recua pq to escrevend da direita pra esquerda
    sub r1, r1, #1
    @ salva esse caractere na memoria
    strb r3, [r1]
    @ incrementa o contador de tamanho
    add r4, r4, #1
    mov r0, r2
    b .loop

.fim:
    mov r0, r1
    mov r2, r4
    pop {r4, r5, lr}
    bx lr


.section .data
prefixo:
    .ascii "PID: "

.section .bss
numero_buf:
    .skip 12
fim_buffer:
saida:
    .skip 20
