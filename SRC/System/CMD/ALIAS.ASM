org 0
use16
jmp main
main:
    call getarg
    jz list
    mov si, arg
f1:
    mov al, [si]
    or al, al
    jz usage
    cmp al, '='
    je f2
    inc si
    jmp f1
f2:
    mov byte [si], 0
    inc si
    mov [tgt], si
    mov si, arg
uc1:
    mov al, [si]
    or al, al
    jz uc2
    cmp al, 'a'
    jb uc3
    cmp al, 'z'
    ja uc3
    sub al, 32
    mov [si], al
uc3:
    inc si
    jmp uc1
uc2:
    mov ax, si
    sub ax, arg
    jz usage
    cmp ax, 11
    ja usage
    mov si, [tgt]
    xor cx, cx
tl:
    lodsb
    or al, al
    jz tld
    inc cx
    jmp tl
tld:
    cmp cx, 19
    ja usage
    xor ax, ax
    mov fs, ax
    mov word [free], 0xFFFF
    xor di, di
srch:
    mov bx, di
    shl bx, 5
    add bx, 0x0800
    mov si, arg
    push bx
cmpl:
    mov al, [si]
    cmp al, [fs:bx]
    jne ne
    inc si
    inc bx
    or al, al
    jnz cmpl
    pop bx
    jmp found
ne:
    pop bx
    cmp byte [fs:bx], 0
    jne nx
    cmp word [free], 0xFFFF
    jne nx
    mov [free], bx
nx:
    inc di
    cmp di, 16
    jb srch
    mov bx, [free]
    cmp bx, 0xFFFF
    je full
    mov si, [tgt]
    cmp byte [si], 0
    je done
found:
    mov si, [tgt]
    cmp byte [si], 0
    jne wr
    mov byte [fs:bx], 0
    retf
wr:
    mov si, arg
    mov di, bx
w1:
    lodsb
    mov [fs:di], al
    inc di
    or al, al
    jnz w1
    lea di, [bx+12]
    mov si, [tgt]
w2:
    lodsb
    mov [fs:di], al
    inc di
    or al, al
    jnz w2
done:
    retf
list:
    xor ax, ax
    mov fs, ax
    mov bx, 0x0800
    mov cx, 16
l1:
    cmp byte [fs:bx], 0
    je l3
    push cx
    push bx
    mov di, tmp
    mov si, bx
l2:
    mov al, [fs:si]
    inc si
    mov [di], al
    inc di
    or al, al
    jnz l2
    mov si, tmp
    call print
    mov al, '='
    call putc
    pop bx
    push bx
    lea si, [bx+12]
    mov di, tmp
l4:
    mov al, [fs:si]
    inc si
    mov [di], al
    inc di
    or al, al
    jnz l4
    mov si, tmp
    call print
    call crlf
    pop bx
    pop cx
l3:
    add bx, 32
    loop l1
    retf
usage:
    mov si, msg_use
    jmp outp
full:
    mov si, msg_full
outp:
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: ALIAS [name=command args]  (name= removes)', 13, 10, 0
msg_full db 'Alias table full', 13, 10, 0
tgt dw 0
free dw 0
tmp db 40 dup(0)
