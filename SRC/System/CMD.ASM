org 0x0000
use16

jmp cmd_main

cmd_main:
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0xFFF0
    sti
    mov ax, cs
    mov ds, ax
    mov es, ax
    cld
main_loop:
    mov si, msg_prompt
    call print
    mov di, cwd_buf
    mov cl, 11
    int 0x60
    mov si, cwd_buf
    call print
    mov si, msg_prompt2
    call print
    call get_input
    call parse_command
    jmp main_loop

get_input:
    push ax
    push si
    mov si, input_buffer
    xor cx, cx
input_loop:
    mov ah, 0x00
    int 0x16
    cmp al, 13
    je input_done
    cmp al, 8
    je backspace
    cmp cx, 127
    jae input_loop
    mov [si], al
    inc si
    inc cx
    mov ah, 0x0E
    int 0x10
    jmp input_loop
backspace:
    cmp cx, 0
    je input_loop
    dec si
    dec cx
    mov byte [si], 0
    mov ah, 0x0E
    mov al, 8
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp input_loop
input_done:
    mov byte [si], 0
    mov al, 13
    mov ah, 0x0E
    int 0x10
    mov al, 10
    int 0x10
    pop si
    pop ax
    ret

parse_command:
    mov byte [param_buffer], 0
    mov si, input_buffer
skip_lead:
    lodsb
    cmp al, ' '
    je skip_lead
    or al, al
    jz pc_ret
    dec si
    mov di, command_buffer
cc:
    lodsb
    or al, al
    jz cd
    cmp al, ' '
    je cd
    cmp di, command_buffer+12
    jae cc
    stosb
    jmp cc
cd:
    mov byte [di], 0
    or al, al
    jz run
skp:
    lodsb
    cmp al, ' '
    je skp
    mov di, param_buffer
    jmp cpe
cp:
    lodsb
cpe:
    stosb
    or al, al
    jnz cp
run:
    call alias_expand
    mov si, command_buffer
    mov di, cmd_full_path+12
cn:
    lodsb
    or al, al
    jz cne
    stosb
    jmp cn
cne:
    mov eax, '.COM'
    stosd
    xor al, al
    stosb
    mov si, cmd_full_path
    xor cl, cl
    int 0x60
    jc cmd_not_found
    push eax
    mov ax, 0x3000
    mov es, ax
    pop eax
    mov cl, 1
    int 0x60
    xor ax, ax
    mov es, ax
    mov si, param_buffer
    mov di, 0x0600
    mov cx, 128
    rep movsb
    mov [sv_sp], sp
    mov ax, 0x3000
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov sp, 0xFFF0
    push cs
    push exec_ret
    push 0x3000
    push 0
    retf
exec_ret:
    mov ax, cs
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    xor ax, ax
    mov ss, ax
    mov sp, [sv_sp]
pc_ret:
    ret

; expand aliases (table at 0000:0800, 16 x 32 bytes: name[12], target[20])
alias_expand:
    xor ax, ax
    mov fs, ax
    mov cx, 16
    mov bx, 0x0800
al1:
    cmp byte [fs:bx], 0
    je aln
    mov si, command_buffer
    mov di, bx
al2:
    mov al, [si]
    cmp al, 'a'
    jb al3
    cmp al, 'z'
    ja al3
    sub al, 32
al3:
    cmp al, [fs:di]
    jne aln
    inc si
    inc di
    or al, al
    jnz al2
    jmp al_hit
aln:
    add bx, 32
    loop al1
    ret
al_hit:
    lea si, [bx+12]
    mov di, command_buffer
al4:
    mov al, [fs:si]
    inc si
    or al, al
    jz al_nul
    cmp al, ' '
    je al_sp
    stosb
    jmp al4
al_sp:
    mov byte [di], 0
    mov di, ptmp
al7:
    cmp byte [fs:si], ' '
    jne al9
    inc si
    jmp al7
al9:
    mov al, [fs:si]
    inc si
    stosb
    or al, al
    jnz al9
    dec di
    jmp al_merge
al_nul:
    mov byte [di], 0
    mov di, ptmp
    mov byte [di], 0
al_merge:
    cmp byte [param_buffer], 0
    je al_cp
    cmp di, ptmp
    je al_nosp
    mov byte [di], ' '
    inc di
al_nosp:
    mov si, param_buffer
al_c2:
    lodsb
    stosb
    or al, al
    jnz al_c2
al_cp:
    mov si, ptmp
    mov di, param_buffer
al_c3:
    lodsb
    stosb
    or al, al
    jnz al_c3
    ret
cmd_not_found:
    mov si, msg_not_found
    call print
    ret

print:
    push ax
    push bx
    push si
    mov bx, 7
print_loop:
    lodsb
    or al, al
    jz print_done
    mov ah, 0x0E
    int 0x10
    jmp print_loop
print_done:
    pop si
    pop bx
    pop ax
    ret

msg_prompt db 'C:\', 0
msg_prompt2 db '> ', 0
cwd_buf db 64 dup(0)
ptmp db 160 dup(0)
msg_not_found db 'Bad command or file name', 13, 10, 0
cmd_full_path db '\System\CMD\', 20 dup(0)
sv_sp dw 0
input_buffer db 128 dup(0)
command_buffer db 16 dup(0)
param_buffer db 160 dup(0)

times 8192-($-$$) db 0
