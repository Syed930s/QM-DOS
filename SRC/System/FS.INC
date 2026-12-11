; Shared exFAT reader. Needs DS=CS. Buffers live at fixed offsets in the segment.
; Boot params come from 0000:0500 (set by BOOT.BIN).
FSBUF  = 0x3000
FATBUF = 0x4000

fs_init:
    push fs
    xor ax,ax
    mov fs,ax
    mov al,[fs:0x504]
    mov [fs_drv],al
    mov eax,[fs:0x500]
    mov [fs_pbase],eax
    movzx eax,word [fs:0x506]
    mov [fs_fat],eax
    movzx eax,word [fs:0x508]
    mov [fs_heap],eax
    movzx eax,word [fs:0x50A]
    mov [fs_root],eax
    mov al,[fs:0x50C]
    mov [fs_shift],al
    pop fs
    ret

; eax=LBA cx=count es:bx=dest
fs_rd:
    pushad
    mov word [fs_dap+2],cx
    mov word [fs_dap+4],bx
    mov word [fs_dap+6],es
    mov dword [fs_dap+8],eax
    mov si,fs_dap
    mov dl,[fs_drv]
    mov ah,0x42
    int 0x13
    popad
    ret

; eax=cluster -> eax=LBA
fs_clu:
    push cx
    sub eax,2
    mov cl,[fs_shift]
    shl eax,cl
    add eax,[fs_heap]
    add eax,[fs_pbase]
    pop cx
    ret

; eax=cluster -> eax=next cluster
fs_next:
    push ebx
    push cx
    push es
    mov ebx,eax
    shr eax,7
    add eax,[fs_fat]
    add eax,[fs_pbase]
    push ds
    pop es
    push bx
    mov bx,FATBUF
    mov cx,1
    call fs_rd
    pop bx
    and bx,127
    shl bx,2
    mov eax,[bx+FATBUF]
    pop es
    pop cx
    pop ebx
    ret

; si=path (ASCIIZ, '\' separated, relative to root) -> eax=first cluster, [fs_size]; CF=1 not found
fs_find:
    push ebx
    push ecx
    push edx
    push esi
    push edi
    push es
    push ds
    pop es
    mov eax,[fs_root]
.comp:
    mov edx,eax
    mov di,fs_name
    xor cx,cx
.cc:
    lodsb
    or al,al
    jz .sep
    cmp al,'\'
    je .sep
    cmp al,'a'
    jb .st
    cmp al,'z'
    ja .st
    sub al,32
.st:
    cmp cx,15
    jae .fail
    stosb
    inc cx
    jmp .cc
.sep:
    mov bl,al
    jcxz .e0
    mov eax,edx
    call fs_dir
    jc .fail
    or bl,bl
    jnz .comp
    clc
    jmp .out
.e0:
    or bl,bl
    jnz .comp
.fail:
    stc
.out:
    pop es
    pop edi
    pop esi
    pop edx
    pop ecx
    pop ebx
    ret

; eax=dir cluster, fs_name, cx=len -> eax=cluster, [fs_size]; CF=1 not found
fs_dir:
    push ebx
    push edx
    push esi
    push edi
    push es
    push ds
    pop es
    mov [fs_len],cx
.clu:
    mov [fs_cur],eax
    call fs_clu
    mov cl,[fs_shift]
    mov dx,1
    shl dx,cl
    mov cx,dx
    shl dx,4
    mov bx,FSBUF
    call fs_rd
    mov di,FSBUF
.ent:
    cmp byte [di],0
    je .nf
    cmp byte [di],0x85
    jne .nx
    mov al,[di+35]
    cmp al,byte [fs_len]
    jne .nx
    mov si,fs_name
    lea bx,[di+66]
    mov cx,[fs_len]
.cmp:
    mov al,[bx]
    cmp byte [bx+1],0
    jne .nx
    cmp al,'a'
    jb .u
    cmp al,'z'
    ja .u
    sub al,32
.u:
    cmp al,[si]
    jne .nx
    inc si
    add bx,2
    loop .cmp
    mov eax,[di+52]
    mov ebx,[di+56]
    mov [fs_size],ebx
    mov bx,[di+4]
    mov [fs_attr],bx
    mov [fs_eoff],di
    clc
    jmp .out
.nx:
    add di,32
    dec dx
    jnz .ent
    mov eax,[fs_cur]
    call fs_next
    cmp eax,0xFFFFFFF8
    jb .clu
.nf:
    stc
.out:
    pop es
    pop edi
    pop esi
    pop edx
    pop ebx
    ret

; eax=first cluster, es:0=dest -> loads whole chain
fs_load:
    push es
    pushad
.l:
    cmp eax,2
    jb .d
    cmp eax,0xFFFFFFF8
    jae .d
    push eax
    call fs_clu
    mov cl,[fs_shift]
    mov dx,1
    shl dx,cl
    mov cx,dx
    xor bx,bx
    call fs_rd
    mov cl,[fs_shift]
    mov ax,32
    shl ax,cl
    mov bx,es
    add bx,ax
    mov es,bx
    pop eax
    call fs_next
    jmp .l
.d:
    popad
    pop es
    ret

fs_drv   db 0x80
fs_shift db 3
fs_pbase dd 0
fs_fat   dd 0
fs_heap  dd 0
fs_root  dd 0
fs_size  dd 0
fs_cur   dd 0
fs_len   dw 0
fs_attr  dw 0
fs_eoff  dw 0
fs_name  db 16 dup(0)
fs_dap   db 16,0
         dw 0,0,0
         dd 0,0
