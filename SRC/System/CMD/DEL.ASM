org 0
use16
jmp main
main:
    call getarg
    jz usage
    mov cl, 0
    int 0x60
    jc nf
    test dl, 0x10
    jnz isdir
    mov si, arg
    mov cl, 14
    int 0x60
    jc bad
    mov si, msg_ok
    call print
    retf
usage:
    mov si, msg_use
    jmp outp
nf:
    mov si, msg_nf
    jmp outp
isdir:
    mov si, msg_dir
    jmp outp
bad:
    mov si, msg_bad
outp:
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: DEL file', 13, 10, 0
msg_nf db 'File not found', 13, 10, 0
msg_dir db 'Is a directory, use RMDIR', 13, 10, 0
msg_bad db 'Cannot delete (read-only?)', 13, 10, 0
msg_ok db 'Deleted', 13, 10, 0
