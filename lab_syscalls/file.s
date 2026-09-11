.global _start

.section .text

_start:
    @ open("teste.txt", O_WRONLY | O_CREAT, 0644)
    @ endereco do nome do arquivo
    ldr r0, =arquivo 

    @ O_WRONLY | O_CREAT
    @ 1 (somente escrita) + 64 (criar arquivo) -> flags
    mov r1, #65

    @ permissões 0644
    mov r2, #420

    @ syscall open
    mov r7, #5
    svc #0

    @ guardar file descriptor
    mov r4, r0

    @ write(fd, mensagem, 14)
    @ em vez de passar 1, passa o numero do arquivo
    mov r0, r4
    @ texto a ser escrito
    ldr r1, =mensagem
    @ qtd de caracteres
    mov r2, #15
    @ sys write
    mov r7, #4
    svc #0

    @ close(fd)
    @ diz ao linux qual arquivo fechar
    mov r0, r4
    @ sys close
    mov r7, #6
    svc #0

    @ exit(0)
    mov r0, #0
    mov r7, #1
    svc #0

.section .data

arquivo:
    @ asciz é a maneira de salvar nome de arquivo. coloca o \0 automaticamente no final
    .asciz "teste.txt"

mensagem:
    .ascii "Hello arquivo!\n"
