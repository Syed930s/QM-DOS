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
    jz nf
    mov si, arg
    mov cl, 14
    int 0x60
    jc bad
    retf
usage:
    mov si, msg_use
    jmp outp
nf:
    mov si, msg_nf
    jmp outp
bad:
    mov si, msg_bad
outp:
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: RMDIR dir', 13, 10, 0
msg_nf db 'Directory not found', 13, 10, 0
msg_bad db 'Cannot remove (not empty or read-only)', 13, 10, 0
