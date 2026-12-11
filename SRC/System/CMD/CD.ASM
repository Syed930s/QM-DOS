org 0
use16
jmp main
main:
    call getarg
    jz show
    mov cl, 10
    int 0x60
    jc bad
    retf
show:
    mov di, cwdb
    mov cl, 11
    int 0x60
    mov si, root
    call print
    mov si, cwdb
    call print
    call crlf
    retf
bad:
    mov si, msg_bad
    call print
    retf
include 'LIB.INC'
root db 'C:', 92, 0
msg_bad db 'Invalid directory', 13, 10, 0
cwdb db 64 dup(0)
