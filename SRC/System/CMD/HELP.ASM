org 0
use16
jmp main
main:
    mov si, txt
    call print
    retf
include 'LIB.INC'
txt db 'QM-DOS commands:', 13, 10
    db '  DIR [path]          list a directory', 13, 10
    db '  CD [path]           change or show the current directory', 13, 10
    db '  TYPE file           show a text file', 13, 10
    db '  COPY src dst        copy a file (dst may be a directory)', 13, 10
    db '  XCOPY src dst       copy a directory tree', 13, 10
    db '  DEL file            delete a file', 13, 10
    db '  MD dir              create a directory', 13, 10
    db '  RMDIR dir           remove an empty directory', 13, 10
    db '  ECHO text           print text', 13, 10
    db '  START prog [args]   run a .COM program from any path', 13, 10
    db '  ALIAS [n=cmd args]  list, set or (n=) remove aliases', 13, 10
    db '  HELP                this list', 13, 10, 0
