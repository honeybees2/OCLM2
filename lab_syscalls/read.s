.global _start

.section .text

_start:
    @ stdout
    mov r0, #1

    @ endereço da mensagem
    ldr r1, =mensagem

    @ quantidade de bytes
    mov r2, #21

    @ syscall write
    mov r7, #4

    @ chama o kernel
    svc #0

    @ read(stdin, buffer, 100)
    @ r0 = 0 significa entrada padrao (stdin)
    mov r0, #0 
    @ carrega o endereço da memoria onde o texto será salvo
    ldr r1, =buffer
    @ limite maximo de leirura 100 caracteres
    mov r2, #100
    @ syscall 3 -> sys_read
    mov r7, #3
    @ chama o kernel
    svc #0

    @ r0 contém a quantidade de bytes lidos
    mov r2, r0

    @ write(stdout, buffer, quantidade_lida)
    @ stdout - saida padrao
    mov r0, #1 
    @ endereço do que eu digitei
    ldr r1, =buffer
    @ sys_write
    mov r7, #4
    svc #0

    @ exit(0)
    mov r0, #0
    mov r7, #1
    svc #0

.section .data
    mensagem:
    .ascii "Digite sua mensagem:\n"

.section .bss

.lcomm buffer, 100
