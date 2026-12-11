org 0
use16
jmp main
main:
    call getarg
    call print
    call crlf
    retf
include 'LIB.INC'
