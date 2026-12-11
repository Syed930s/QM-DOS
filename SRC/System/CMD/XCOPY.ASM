org 0
use16
jmp main
SLOT = 128
MAXD = 4
main:
    call getarg
    jz usage
    call split2
    mov si, [a2]
    cmp byte [si], 0
    je usage
    mov si, [a1]
    mov di, sbuf
    call strcpy
    mov si, [a2]
    mov di, dbuf
    call strcpy
    mov word [depth], 0
    mov dword [nfiles], 0
    mov si, sbuf
    mov cl, 0
    int 0x60
    jc nosrc
    test dl, 0x10
    jz nosrc
    call xdir
    mov eax, [nfiles]
    call printdec
    mov si, msg_ok
    call print
    retf
usage:
    mov si, msg_use
    jmp outp
nosrc:
    mov si, msg_nosrc
outp:
    call print
    retf

ptrs:
    mov ax, [depth]
    shl ax, 7
    mov si, ax
    add si, sbuf
    mov di, ax
    add di, dbuf
    ret

mkchild:
    call strcpy
    dec di
    mov byte [di], 92
    inc di
    mov si, rec
    call strcpy
    ret

child:
    mov ax, [depth]
    shl ax, 7
    mov bx, ax
    mov si, bx
    add si, sbuf
    mov di, bx
    add di, SLOT
    add di, sbuf
    push bx
    call mkchild
    pop bx
    mov si, bx
    add si, dbuf
    mov di, bx
    add di, SLOT
    add di, dbuf
    call mkchild
    ret

xdir:
    call ptrs
    mov cl, 0
    int 0x60
    jc xd_ret
    mov bx, [depth]
    shl bx, 2
    mov [cl_tab+bx], eax
    mov dword [ix_tab+bx], 0
    call ptrs
    mov si, di
    mov cl, 0
    int 0x60
    jnc xd_loop
    call ptrs
    mov si, di
    xor edx, edx
    mov al, 0x10
    mov cl, 13
    int 0x60
    jc xd_ret
xd_loop:
    mov bx, [depth]
    shl bx, 2
    mov eax, [cl_tab+bx]
    mov edx, [ix_tab+bx]
    inc dword [ix_tab+bx]
    mov di, rec
    mov cl, 12
    int 0x60
    jc xd_ret
    cmp word [depth], MAXD-1
    jae xd_loop
    call child
    test byte [rec+16], 0x10
    jz xd_file
    inc word [depth]
    call xdir
    dec word [depth]
    jmp xd_loop
xd_file:
    mov ax, [depth]
    inc ax
    shl ax, 7
    mov si, ax
    add si, sbuf
    mov di, ax
    add di, dbuf
    call copy1
    jc xd_loop
    inc dword [nfiles]
    jmp xd_loop
xd_ret:
    ret
include 'LIB.INC'
msg_use db 'Usage: XCOPY srcdir dstdir', 13, 10, 0
msg_nosrc db 'Source directory not found', 13, 10, 0
msg_ok db ' file(s) copied', 13, 10, 0
depth dw 0
nfiles dd 0
rec db 32 dup(0)
cl_tab dd 8 dup(0)
ix_tab dd 8 dup(0)
sbuf db 640 dup(0)
dbuf db 640 dup(0)
