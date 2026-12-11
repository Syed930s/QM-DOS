org 0
use16
jmp main
main:
    call getarg
    jz usage
    call split2
    mov si, [a2]
    cmp byte [si], 0
    je usage
    mov cl, 0
    int 0x60
    jc plain
    test dl, 0x10
    jz plain
    mov si, [a1]
    mov bx, si
bn:
    lodsb
    or al, al
    jz bn_d
    cmp al, 92
    je bn_s
    cmp al, ':'
    jne bn
bn_s:
    mov bx, si
    jmp bn
bn_d:
    mov si, [a2]
    mov di, dpath
    call strcpy
    dec di
    mov al, 92
    stosb
    mov si, bx
    call strcpy
    mov di, dpath
    jmp doit
plain:
    mov di, [a2]
doit:
    mov si, [a1]
    call copy1
    jc bad
    mov si, msg_ok
    call print
    retf
usage:
    mov si, msg_use
    jmp outp
bad:
    mov si, msg_bad
outp:
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: COPY src dst', 13, 10, 0
msg_bad db 'Copy failed (missing source, too large, read-only or no space)', 13, 10, 0
msg_ok db '1 file(s) copied', 13, 10, 0
dpath db 130 dup(0)
