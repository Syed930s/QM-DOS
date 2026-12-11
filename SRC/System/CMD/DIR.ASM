org 0
use16
jmp main
main:
    call getarg
    mov cl, 0
    int 0x60
    jc nodir
    test dl, 0x10
    jz nodir
    mov [dcl], eax
    mov si, hdr
    call print
    mov si, arg
    cmp byte [si], 0
    jne hd
    mov si, root
    call print
    mov di, cwdb
    mov cl, 11
    int 0x60
    mov si, cwdb
hd:
    call print
    call crlf
dloop:
    mov eax, [dcl]
    mov edx, [didx]
    mov di, rec
    mov cl, 12
    int 0x60
    jc fin
    inc dword [didx]
    mov si, rec
    xor bx, bx
nm:
    lodsb
    or al, al
    jz nmd
    call putc
    inc bx
    jmp nm
nmd:
    mov cx, 18
    sub cx, bx
    jbe nsp
spc:
    mov al, ' '
    call putc
    loop spc
nsp:
    test byte [rec+16], 0x10
    jz isf
    mov si, msg_dir
    call print
    inc dword [ndirs]
    jmp nl
isf:
    mov eax, dword [rec+18]
    add [tbytes], eax
    call printdec
    inc dword [nfiles]
nl:
    call crlf
    jmp dloop
fin:
    mov eax, [nfiles]
    call printdec
    mov si, msg_f
    call print
    mov eax, [tbytes]
    call printdec
    mov si, msg_b
    call print
    mov eax, [ndirs]
    call printdec
    mov si, msg_d
    call print
    retf
nodir:
    mov si, msg_nodir
    call print
    retf
include 'LIB.INC'
hdr db 'Directory of ', 0
root db 'C:', 92, 0
msg_dir db '<DIR>', 0
msg_f db ' file(s), ', 0
msg_b db ' bytes', 13, 10, 0
msg_d db ' dir(s)', 13, 10, 0
msg_nodir db 'Directory not found', 13, 10, 0
dcl dd 0
didx dd 0
nfiles dd 0
ndirs dd 0
tbytes dd 0
rec db 32 dup(0)
cwdb db 64 dup(0)
