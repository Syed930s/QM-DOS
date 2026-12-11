QM-DOS Operating System
=======================

A simple DOS-like operating system for HDD/SSD (no floppy support).

Directory Structure:
-------------------
SRC/
    System/
        KERNEL.ASM          - Core kernel
        CMD.ASM             - Command interpreter
        CMD/                - External commands
            TYPE.ASM        - Display file contents (implemented)
            *.ASM           - Other commands (placeholders)
        QM-DOS/
            drivers/
                SYSTEMIO.ASM - exFAT filesystem driver
            BOOT/
                BOOT.ASM    - Boot sector for HDD/SSD

BIN/
    System/                 - Compiled binaries
        KERNEL.SYS
        CMD.COM
        CMD/
            *.COM
        QM-DOS/
            drivers/
                SYSTEMIO.SYS
            BOOT/
                BOOT.BIN

IMG/
    QM-DOS.IMG              - Bootable disk image

Building:
--------
./build.sh

Running:
-------
./run.sh

Features:
--------
- exFAT filesystem support
- HDD/SSD boot (no floppy)
- Command interpreter with PATH support
- Drive switching (C:, D:, etc.)
- Operators: < > | ; & &&

Boot Process:
------------
1. BIOS loads BOOT.BIN from MBR
2. Boot sector searches partitions for exFAT with QM-DOS layout
3. Loads KERNEL.SYS from first valid partition
4. Kernel initializes and loads CMD.COM
5. CMD.COM provides command line interface

Commands (all file I/O goes through SYSTEMIO, INT 60h; see the header of SYSTEMIO.ASM):
--------
- DIR [path]         - List a directory
- CD [path]          - Change/show the current directory (. and .. supported)
- TYPE <file>        - Display a text file
- COPY <src> <dst>   - Copy a file (dst may be a directory)
- XCOPY <src> <dst>  - Copy a directory tree
- DEL <file>         - Delete a file
- MD <dir>           - Create a directory
- RMDIR <dir>        - Remove an empty directory
- ECHO <text>        - Print text
- START <prog> [args]- Run a .COM program from any path
- ALIAS [n=cmd args] - List, set, or remove (n=) aliases
- HELP               - Command list

Limits: names up to 15 chars, directories of one cluster, files up to 60 KB for COPY.
