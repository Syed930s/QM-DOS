; TYPE - display a text file. Loaded at 3000:0000, entered by far call, arg string at 0000:0600.
org 0x0000
use16

jmp type_main

type_main:
    pushad
    push ds
    push es
    push fs
    push gs
    mov ax, cs
    mov ds, ax
    mov es, ax
    cld
    xor ax, ax
    mov fs, ax
    mov si, 0x0600
skip:
    mov al, [fs:si]
    cmp al, ' '
    jne skipped
    inc si
    jmp skip
skipped:
    or al, al
    jz no_file
    mov di, path
copy:
    mov al, [fs:si]
    inc si
    mov [di], al
    inc di
    or al, al
    jnz copy
    mov si, path
    cmp byte [si+1], ':'
    jne nodrive
    add si, 2
nodrive:
    xor cl, cl
    int 0x60
    jc not_found
    mov [fsz], ecx
    push eax
    mov ax, 0x4000
    mov es, ax
    mov gs, ax
    pop eax
    mov cl, 1
    int 0x60
    mov cx, 0xFFFF
    cmp dword [fsz], 0xFFFF
    ja sized
    mov cx, word [fsz]
sized:
    xor si, si
    jcxz done
show:
    mov al, [gs:si]
    inc si
    cmp al, 13
    je next
    cmp al, 10
    jne put
    mov al, 13
    call putc
    mov al, 10
put:
    call putc
next:
    loop show
    mov si, msg_crlf
    call print
    jmp done
no_file:
    mov si, msg_missing
    jmp msg
not_found:
    mov si, msg_nf
msg:
    call print
done:
    pop gs
    pop fs
    pop es
    pop ds
    popad
    retf

putc:
    mov ah, 0x0E
    mov bx, 7
    int 0x10
    ret

print:
    lodsb
    or al, al
    jz print_done
    call putc
    jmp print
print_done:
    ret

msg_crlf db 13, 10, 0
msg_missing db 'Required parameter missing', 13, 10, 0
msg_nf db 'File not found', 13, 10, 0
fsz dd 0
path db 130 dup(0)
