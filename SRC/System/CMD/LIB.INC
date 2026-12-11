; Helpers for external commands. Entered with DS=ES=CS; arguments at 0000:0600.
; All file I/O goes through SYSTEMIO (INT 60h).
putc:
    mov ah, 0x0E
    mov bx, 7
    int 0x10
    ret

print:
    lodsb
    or al, al
    jz print_ret
    call putc
    jmp print
print_ret:
    ret

crlf:
    mov al, 13
    call putc
    mov al, 10
    jmp putc

printdec:
    mov ebx, 10
    xor cx, cx
pd1:
    xor edx, edx
    div ebx
    push dx
    inc cx
    test eax, eax
    jnz pd1
pd2:
    pop ax
    add al, '0'
    call putc
    loop pd2
    ret

; copy args to arg[], skip leading spaces; ZF=1 if empty; SI=arg
getarg:
    push fs
    xor ax, ax
    mov fs, ax
    mov si, 0x0600
ga1:
    mov al, [fs:si]
    cmp al, ' '
    jne ga2
    inc si
    jmp ga1
ga2:
    mov di, arg
ga3:
    mov al, [fs:si]
    inc si
    mov [di], al
    inc di
    or al, al
    jnz ga3
    pop fs
    mov si, arg
    cmp byte [si], 0
    ret

; split arg at first space -> [a1], [a2]
split2:
    mov [a1], si
sp1:
    mov al, [si]
    or al, al
    jz sp3
    cmp al, ' '
    je sp2
    inc si
    jmp sp1
sp2:
    mov byte [si], 0
    inc si
sp2b:
    cmp byte [si], ' '
    jne sp3
    inc si
    jmp sp2b
sp3:
    mov [a2], si
    ret

strcpy:
    lodsb
    stosb
    or al, al
    jnz strcpy
    ret

; si=file path, di=destination file path -> CF=1 on failure (overwrites an existing file)
copy1:
    mov [c1_dst], di
    mov cl, 0
    int 0x60
    jc c1_err
    test dl, 0x10
    jnz c1_err
    cmp ecx, 0xF000
    ja c1_err
    mov [c1_size], ecx
    push eax
    mov ax, 0x4000
    mov es, ax
    pop eax
    mov cl, 1
    int 0x60
    mov si, [c1_dst]
    mov cl, 0
    int 0x60
    jc c1_new
    test dl, 0x10
    jnz c1_err
    mov si, [c1_dst]
    mov cl, 14
    int 0x60
    jc c1_err
c1_new:
    mov si, [c1_dst]
    mov edx, [c1_size]
    mov al, 0x20
    mov cl, 13
    int 0x60
    pushf
    mov ax, cs
    mov es, ax
    popf
    ret
c1_err:
    mov ax, cs
    mov es, ax
    stc
    ret

arg db 130 dup(0)
a1 dw 0
a2 dw 0
c1_dst dw 0
c1_size dd 0
