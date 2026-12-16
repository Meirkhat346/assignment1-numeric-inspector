bits 64
default rel

section .data
    byte_value    db 0x2A
    word_value    dw 0x1234
    dword_value   dd 0x12345678
    qword_value   dq 0x1122334455667788
    first_number  dq 125
    second_number dq 8
    signed_number dq -37
    MULTIPLIER equ 3

section .bss
    byte_copy     resq 1
    word_copy     resq 1
    dword_copy    resq 1
    qword_copy    resq 1
    first_copy    resq 1
    second_copy   resq 1
    signed_copy   resq 1

    sum           resq 1
    difference    resq 1
    product       resq 1
    quotient      resq 1
    remainder     resq 1
    signed_sum    resq 1

section .text
global main
main:
    movzx r8, byte [byte_value]
    movzx r9, word [word_value]
    mov r10d, [dword_value]     ; Writing R10D clears the upper half of R10.
    mov r11, [qword_value]
    mov rcx, [first_number]
    mov rdx, [second_number]
    mov rax, [signed_number]

    mov [byte_copy], r8
    mov [word_copy], r9
    mov [dword_copy], r10
    mov [qword_copy], r11
    mov [first_copy], rcx
    mov [second_copy], rdx
    mov [signed_copy], rax

    add rax, rdx                ; -37 and 8 use the same ADD as positive inputs.
    mov [signed_sum], rax

    mov rax, rcx
    add rax, rdx
    mov [sum], rax
    mov rax, rcx
    sub rax, rdx
    mov [difference], rax
    mov rax, rcx
    imul rax, rdx
    mov [product], rax

    mov rax, rcx
    mov rcx, rdx                ; Keep the divisor before clearing RDX.
    xor edx, edx                ; Unsigned dividend is RDX:RAX.
    div rcx
    mov [quotient], rax
    mov [remainder], rdx

    xor eax, eax                ; Break here before clearing the quotient.
    ret

