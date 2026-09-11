.global _start

.section .text

_start:
    @ 1 -> stdout (saida padrao)
    mov r0, #1 
    ldr r1, =mensagem
    @ tamanho em numero de carcateres
    mov r2, #32
    @ 4 -> write 
    mov r7, #4
    @ supervisor call 
    svc #0
    @ terminar
    mov r0, #0
    mov r7, #1
    svc #0

.section .data

mensagem:
    .ascii "Hello BeagleBone, it's Beatriz!\n"
