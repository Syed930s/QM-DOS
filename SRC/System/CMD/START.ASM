org 0
use16
jmp main
main:
    call getarg
    jz usage
    call split2
    mov si, [a1]
    mov cl, 0
    int 0x60
    jc nf
    test dl, 0x10
    jnz nf
    push eax
    mov ax, 0x5000
    mov es, ax
    pop eax
    mov cl, 1
    int 0x60
    xor ax, ax
    mov es, ax
    mov si, [a2]
    mov di, 0x0600
cp:
    lodsb
    stosb
    or al, al
    jnz cp
    mov ax, 0x5000
    mov ds, ax
    mov es, ax
    call 0x5000:0x0000
    mov ax, cs
    mov ds, ax
    mov es, ax
    retf
usage:
    mov si, msg_use
    jmp outp
nf:
    mov si, msg_nf
outp:
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: START program [args]', 13, 10, 0
msg_nf db 'Program not found', 13, 10, 0
