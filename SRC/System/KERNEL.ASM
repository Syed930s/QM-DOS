org 0x0000
use16

jmp kernel_main

kernel_main:
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0xFFF0
    sti
    mov ax, cs
    mov ds, ax
    mov es, ax
    cld
    mov si, msg_welcome
    call print
    call fs_init
    mov si, msg_fs_ok
    call print
    mov si, drv_path
    call fs_find
    jc no_drv
    push eax
    mov ax, 0x1800
    mov es, ax
    pop eax
    call fs_load
    call 0x1800:0x0000
    mov ax, cs
    mov ds, ax
    mov es, ax
    jmp drv_done
no_drv:
    mov si, msg_drv_err
    call print
    jmp kernel_loop
drv_done:
    mov si, cmd_path
    xor cl, cl
    int 0x60
    jc cmd_not_found
    push eax
    mov ax, 0x2000
    mov es, ax
    pop eax
    mov cl, 1
    int 0x60
    mov si, msg_cmd_ok
    call print
    jmp 0x2000:0x0000

cmd_not_found:
    mov si, msg_cmd_err
    call print
kernel_loop:
    hlt
    jmp kernel_loop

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

include 'FS.INC'

msg_welcome db 'QM-DOS Kernel v1.0', 13, 10, 0
msg_fs_ok db 'Filesystem initialized', 13, 10, 0
msg_cmd_ok db 'CMD.COM loaded', 13, 10, 0
msg_cmd_err db 'CMD.COM not found', 13, 10, 0
drv_path db 'System\QM-DOS\drivers\SYSTEMIO.SYS', 0
msg_drv_err db 'SYSTEMIO.SYS not found', 13, 10, 0
cmd_path db '\System\CMD.COM', 0

times 8192-($-$$) db 0
