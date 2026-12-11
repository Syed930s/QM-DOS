org 0
use16
jmp main
main:
    call getarg
    jz usage
    xor edx, edx
    mov al, 0x10
    mov cl, 13
    int 0x60
    jc bad
    retf
usage:
    mov si, msg_use
    call print
    retf
bad:
    mov si, msg_bad
    call print
    retf
include 'LIB.INC'
msg_use db 'Usage: MD dir', 13, 10, 0
msg_bad db 'Cannot create directory (exists, invalid name or no space)', 13, 10, 0
