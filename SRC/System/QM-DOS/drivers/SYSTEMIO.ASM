; SYSTEMIO - resident exFAT driver. Loaded by KERNEL.SYS at 1800:0000, entered by far call.
; Installs INT 60h. CL = function, CF=1 on error. Paths are relative to the current
; directory unless they start with '\' (an optional "X:" prefix is ignored; '.' and '..' work).
; General registers are clobbered except as stated; DS, ES and SS:SP are preserved.
;   00 find     DS:SI=path                     -> EAX=first cluster, ECX=size, EDX=attr (10h = dir)
;   01 load     EAX=cluster, ES:0=dest         loads whole chain
;   02 rdclu    EAX=cluster, ES:BX=dest        read one cluster
;   03 wrclu    EAX=cluster, ES:BX=src         write one cluster
;   04 next     EAX=cluster                    -> EAX=next cluster
;   05 setnext  EAX=cluster, EDX=value         write FAT entry
;   06 free     -> EAX=first free cluster (allocation bitmap)
;   07 rdsec    EAX=absolute LBA, ES:BX=dest   read one sector
;   08 wrsec    EAX=absolute LBA, ES:BX=src    write one sector
;   09 mode     AL=1 read-only, AL=0 read/write (writes 3,5,8,13,14 fail while read-only)
;   10 setcwd   DS:SI=path                     change current directory
;   11 getcwd   ES:DI=dest                     current directory (ASCIIZ, no drive/leading '\')
;   12 readdir  EAX=dir cluster, EDX=index, ES:DI=26-byte record -> CF=1 at end
;               record: +0 name (ASCIIZ, 16) +16 attr (w) +18 size (d) +22 first cluster (d)
;   13 create   DS:SI=path, ES:0=data, EDX=size, AL=attr (20h file, 10h dir) -> EAX=first cluster
;   14 delete   DS:SI=path                     file, or empty directory
org 0x0000
use16

BMBUF = 0x4400

jmp systemio_main

systemio_main:
    pushad
    push ds
    push es
    mov ax, cs
    mov ds, ax
    mov es, ax
    cld
    mov si, msg_init
    call print
    call fs_init
    mov eax, [fs_pbase]
    mov cx, 1
    mov bx, FSBUF
    call fs_rd
    mov eax, [FSBUF+92]
    add eax, 2
    mov [fs_lim], eax
    add eax, 4093
    shr eax, 12
    mov [bm_secs], eax
    mov eax, [fs_root]
    call rdbuf
    mov si, FSBUF
bm_scan:
    cmp byte [si], 0x81
    je bm_got
    add si, 32
    dec dx
    jnz bm_scan
    jmp bm_none
bm_got:
    mov eax, [si+20]
    call fs_clu
    mov [bm_lba], eax
bm_none:
    xor ax, ax
    mov es, ax
    mov word [es:0x60*4], int60
    mov [es:0x60*4+2], cs
    mov si, msg_ready
    call print
    pop es
    pop ds
    popad
    retf

int60:
    push gs
    push ds
    pop gs
    push cs
    pop ds
    mov [ses], es
    cld
    or cl, cl
    jz s_find
    cmp cl, 1
    je s_load
    cmp cl, 2
    je s_rdclu
    cmp cl, 3
    je s_wrclu
    cmp cl, 4
    je s_next
    cmp cl, 5
    je s_setnext
    cmp cl, 6
    je s_free
    cmp cl, 7
    je s_rdsec
    cmp cl, 8
    je s_wrsec
    cmp cl, 9
    je s_mode
    cmp cl, 10
    je s_setcwd
    cmp cl, 11
    je s_getcwd
    cmp cl, 12
    je s_ent
    cmp cl, 13
    je s_create
    cmp cl, 14
    je s_delete
sio_err:
ro_err:
    stc
done:
    mov es, [ses]
    push gs
    pop ds
    pop gs
    sti
    retf 2

s_find:
    call getpath
    cmp byte [pbuf], 0
    jne sf1
    mov eax, [fs_root]
    mov dword [fs_size], 0
    mov word [fs_attr], 0x10
    clc
    jmp sf2
sf1:
    mov si, pbuf
    call fs_find
sf2:
    mov ecx, [fs_size]
    movzx edx, word [fs_attr]
    jmp done

s_load:
    call fs_load
    clc
    jmp done

s_rdclu:
    call fs_clu
    call clu_cnt
    call fs_rd
    clc
    jmp done

s_wrclu:
    cmp byte [fs_ro], 0
    jne ro_err
    call fs_clu
    call clu_cnt
    call fs_wr
    clc
    jmp done

s_mode:
    mov [fs_ro], al
    clc
    jmp done

clu_cnt:
    mov cl, [fs_shift]
    mov dx, 1
    shl dx, cl
    mov cx, dx
    ret

s_next:
    call fs_next
    clc
    jmp done

s_setnext:
    cmp byte [fs_ro], 0
    jne ro_err
    call fat_set
    clc
    jmp done

s_free:
    call bm_find
    jmp done

s_rdsec:
    mov cx, 1
    call fs_rd
    clc
    jmp done

s_wrsec:
    cmp byte [fs_ro], 0
    jne ro_err
    mov cx, 1
    call fs_wr
    clc
    jmp done

s_getcwd:
    mov si, curdir
gc1:
    lodsb
    stosb
    or al, al
    jnz gc1
    clc
    jmp done

s_setcwd:
    call getpath
    cmp byte [pbuf], 0
    je sc_set
    mov si, pbuf
    call fs_find
    jc sio_err
    test word [fs_attr], 0x10
    jz sio_err
sc_set:
    push ds
    pop es
    mov si, pbuf
    xor cx, cx
sc_l:
    lodsb
    or al, al
    jz sc_e
    inc cx
    jmp sc_l
sc_e:
    cmp cx, 62
    ja sio_err
    mov si, pbuf
    mov di, curdir
sc_c:
    lodsb
    stosb
    or al, al
    jnz sc_c
    clc
    jmp done

; ---- helpers -------------------------------------------------------------
; eax=cluster -> FSBUF = cluster contents, dx = entries in it (ES=DS)
rdbuf:
    call fs_clu
    mov cl, [fs_shift]
    mov dx, 1
    shl dx, cl
    mov cx, dx
    shl dx, 4
    mov bx, FSBUF
    call fs_rd
    ret

; eax=cluster: write FSBUF back (ES=DS)
wrbuf:
    call fs_clu
    call clu_cnt
    mov bx, FSBUF
    call fs_wr
    ret

; eax=LBA cx=count es:bx=src
fs_wr:
    pushad
    mov word [fs_dap+2], cx
    mov word [fs_dap+4], bx
    mov word [fs_dap+6], es
    mov dword [fs_dap+8], eax
    mov si, fs_dap
    mov dl, [fs_drv]
    mov ax, 0x4300
    int 0x13
    popad
    ret

; eax=cluster, edx=value
fat_set:
    pushad
    push es
    push ds
    pop es
    mov ecx, eax
    shr eax, 7
    add eax, [fs_fat]
    add eax, [fs_pbase]
    push eax
    mov bx, FATBUF
    mov si, cx
    and si, 127
    shl si, 2
    mov cx, 1
    call fs_rd
    mov [si+FATBUF], edx
    pop eax
    call fs_wr
    pop es
    popad
    ret

; eax=cluster, bl=1 set / 0 clear allocation bit
bm_set:
    pushad
    push es
    push ds
    pop es
    sub eax, 2
    mov ecx, eax
    shr eax, 12
    add eax, [bm_lba]
    push eax
    mov dl, bl
    mov si, cx
    and si, 4095
    mov cx, si
    shr si, 3
    and cx, 7
    mov bx, BMBUF
    push cx
    mov cx, 1
    call fs_rd
    pop cx
    mov al, 1
    shl al, cl
    or dl, dl
    jz bs_clr
    or [si+BMBUF], al
    jmp bs_w
bs_clr:
    not al
    and [si+BMBUF], al
bs_w:
    pop eax
    mov cx, 1
    call fs_wr
    pop es
    popad
    ret

; -> eax=first free cluster, CF=1 if none
bm_find:
    push es
    push ds
    pop es
    xor edx, edx
bf_s:
    mov eax, [bm_lba]
    add eax, edx
    mov bx, BMBUF
    mov cx, 1
    call fs_rd
    mov si, BMBUF
    mov cx, 512
bf_b:
    cmp byte [si], 0xFF
    jne bf_f
    inc si
    loop bf_b
    inc edx
    cmp edx, [bm_secs]
    jb bf_s
bf_x:
    stc
    pop es
    ret
bf_f:
    mov al, [si]
    xor bx, bx
bf_t:
    bt ax, bx
    jnc bf_g
    inc bx
    jmp bf_t
bf_g:
    sub si, BMBUF
    movzx esi, si
    shl esi, 3
    movzx ebx, bx
    add esi, ebx
    shl edx, 12
    add esi, edx
    mov eax, esi
    add eax, 2
    cmp eax, [fs_lim]
    jae bf_x
    clc
    pop es
    ret

; gs:si = caller path -> pbuf = normalized path relative to root ("" = root)
getpath:
    push es
    push ds
    pop es
    mov di, ubuf
    mov cx, 63
gp1:
    mov al, [gs:si]
    inc si
    stosb
    or al, al
    jz gp2
    loop gp1
    mov byte [di], 0
gp2:
    call resolve
    pop es
    ret

resolve:
    mov di, pbuf
    mov si, ubuf
    cmp byte [si+1], ':'
    jne rv1
    add si, 2
rv1:
    cmp byte [si], '\'
    je rv4
    push si
    mov si, curdir
rv2:
    lodsb
    stosb
    or al, al
    jnz rv2
    dec di
    pop si
    jmp rcomp
rv4:
    mov byte [di], 0
rcomp:
    cmp byte [si], '\'
    jne rc1
    inc si
    jmp rcomp
rc1:
    cmp byte [si], 0
    je rend
    mov bx, si
rc2:
    mov al, [si]
    or al, al
    jz rc3
    cmp al, '\'
    je rc3
    inc si
    jmp rc2
rc3:
    mov cx, si
    sub cx, bx
    cmp cx, 1
    jne rc4
    cmp byte [bx], '.'
    je rcomp
rc4:
    cmp cx, 2
    jne rc5
    cmp word [bx], 0x2E2E
    jne rc5
rc6:
    cmp di, pbuf
    je rc7
    dec di
    cmp byte [di], '\'
    jne rc6
rc7:
    mov byte [di], 0
    jmp rcomp
rc5:
    cmp di, pbuf
    je rc8
    mov byte [di], '\'
    inc di
rc8:
    mov ax, di
    add ax, cx
    cmp ax, pbuf+120
    ja rend
    push si
    mov si, bx
    rep movsb
    pop si
    mov byte [di], 0
    jmp rcomp
rend:
    mov byte [di], 0
    ret

; ---- readdir -------------------------------------------------------------
s_ent:
    mov [dseg], es
    mov [doff], di
    push ds
    pop es
    mov [e_idx], edx
e_clu:
    mov [fs_cur], eax
    call rdbuf
    mov si, FSBUF
e_ent:
    mov al, [si]
    or al, al
    jz e_end
    cmp al, 0x85
    jne e_nx
    cmp dword [e_idx], 0
    je e_emit
    dec dword [e_idx]
e_nx:
    add si, 32
    dec dx
    jnz e_ent
    mov eax, [fs_cur]
    call fs_next
    cmp eax, 0xFFFFFFF8
    jb e_clu
e_end:
    stc
    jmp done
e_emit:
    mov di, ebuf
    mov cx, 13
    xor ax, ax
    rep stosw
    mov di, ebuf
    movzx cx, byte [si+35]
    cmp cx, 15
    jbe e_c1
    mov cx, 15
e_c1:
    jcxz e_nd
    lea bx, [si+66]
e_nm:
    mov al, [bx]
    stosb
    add bx, 2
    loop e_nm
e_nd:
    mov ax, [si+4]
    mov word [ebuf+16], ax
    mov eax, [si+56]
    mov dword [ebuf+18], eax
    mov eax, [si+52]
    mov dword [ebuf+22], eax
    mov es, [dseg]
    mov di, [doff]
    mov si, ebuf
    mov cx, 26
    rep movsb
    clc
    jmp done

; ---- create --------------------------------------------------------------
s_create:
    cmp byte [fs_ro], 0
    jne ro_err
    mov [c_attr], al
    mov [c_size], edx
    mov ax, [ses]
    mov [dseg], ax
    push ds
    pop es
    call getpath
    cmp byte [pbuf], 0
    je sio_err
    mov si, pbuf
    xor bx, bx
mk1:
    mov al, [si]
    or al, al
    jz mk3
    cmp al, '\'
    jne mk2
    mov bx, si
mk2:
    inc si
    jmp mk1
mk3:
    or bx, bx
    jnz mk4
    mov word [c_name], pbuf
    mov eax, [fs_root]
    jmp mk5
mk4:
    mov byte [bx], 0
    inc bx
    mov [c_name], bx
    mov si, pbuf
    call fs_find
    jc sio_err
    test word [fs_attr], 0x10
    jz sio_err
mk5:
    mov [c_par], eax
    mov si, [c_name]
    xor cx, cx
mk6:
    cmp byte [si], 0
    je mk7
    inc si
    inc cx
    jmp mk6
mk7:
    or cx, cx
    jz sio_err
    cmp cx, 15
    ja sio_err
    mov [c_len], cx
    mov si, [c_name]
    mov di, fs_name
mk8:
    lodsb
    cmp al, 'a'
    jb mk9
    cmp al, 'z'
    ja mk9
    sub al, 32
mk9:
    stosb
    or al, al
    jnz mk8
    mov eax, [c_par]
    mov cx, [c_len]
    call fs_dir
    jnc sio_err
    mov cl, [fs_shift]
    add cl, 9
    mov ebx, 1
    shl ebx, cl
    test byte [c_attr], 0x10
    jz sd1
    mov [c_size], ebx
    mov di, FSBUF
    mov cx, 2048
    xor ax, ax
    rep stosw
    mov cl, [fs_shift]
    add cl, 9
sd1:
    mov eax, [c_size]
    add eax, ebx
    dec eax
    shr eax, cl
    mov [c_n], eax
    mov dword [c_first], 0
    mov dword [c_prev], 0
sd_loop:
    cmp dword [c_n], 0
    je sd_done
    call bm_find
    jc sio_err
    mov [c_cur], eax
    mov bl, 1
    call bm_set
    mov eax, [c_cur]
    cmp dword [c_first], 0
    jne sd3
    mov [c_first], eax
    jmp sd4
sd3:
    mov edx, eax
    mov eax, [c_prev]
    call fat_set
sd4:
    mov eax, [c_cur]
    mov edx, 0xFFFFFFFF
    call fat_set
    mov eax, [c_cur]
    call fs_clu
    call clu_cnt
    test byte [c_attr], 0x10
    jnz sd5
    xor bx, bx
    mov es, [dseg]
    call fs_wr
    push ds
    pop es
    mov ax, cx
    shl ax, 5
    add [dseg], ax
    jmp sd6
sd5:
    mov bx, FSBUF
    call fs_wr
sd6:
    mov eax, [c_cur]
    mov [c_prev], eax
    dec dword [c_n]
    jmp sd_loop
sd_done:
    mov di, ebuf
    mov cx, 64
    xor ax, ax
    rep stosw
    mov ax, [c_len]
    add ax, 14
    xor dx, dx
    mov bx, 15
    div bx
    mov [c_nn], ax
    add ax, 2
    mov [c_need], ax
    mov byte [ebuf], 0x85
    mov ax, [c_nn]
    inc al
    mov [ebuf+1], al
    mov al, [c_attr]
    mov [ebuf+4], al
    mov dword [ebuf+8], 0x5A210000
    mov dword [ebuf+12], 0x5A210000
    mov dword [ebuf+16], 0x5A210000
    mov byte [ebuf+32], 0xC0
    mov byte [ebuf+33], 1
    mov ax, [c_len]
    mov [ebuf+35], al
    mov eax, [c_size]
    mov dword [ebuf+40], eax
    mov dword [ebuf+56], eax
    mov eax, [c_first]
    mov dword [ebuf+52], eax
    mov si, [c_name]
    mov cx, [c_len]
    xor dx, dx
hs1:
    lodsb
    cmp al, 'a'
    jb hs2
    cmp al, 'z'
    ja hs2
    sub al, 32
hs2:
    xor ah, ah
    ror dx, 1
    add dx, ax
    ror dx, 1
    loop hs1
    mov word [ebuf+36], dx
    mov cx, [c_nn]
    mov bx, ebuf+64
hs3:
    mov byte [bx], 0xC1
    add bx, 32
    loop hs3
    mov si, [c_name]
    mov di, ebuf+66
    mov cx, [c_len]
    mov bx, 15
hs4:
    lodsb
    mov [di], al
    add di, 2
    dec bx
    jnz hs5
    add di, 2
    mov bx, 15
hs5:
    loop hs4
    mov cx, [c_need]
    shl cx, 5
    xor bx, bx
    xor dx, dx
hs6:
    cmp bx, 2
    je hs7
    cmp bx, 3
    je hs7
    mov al, [bx+ebuf]
    xor ah, ah
    ror dx, 1
    add dx, ax
hs7:
    inc bx
    cmp bx, cx
    jb hs6
    mov word [ebuf+2], dx
    mov eax, [c_par]
cd_l:
    mov [fs_cur], eax
    call rdbuf
    mov di, FSBUF
    xor cx, cx
    mov bx, di
cd_s:
    test byte [di], 0x80
    jz cd_f
    xor cx, cx
    lea bx, [di+32]
    jmp cd_n
cd_f:
    inc cx
    cmp cx, [c_need]
    je cd_ok
cd_n:
    add di, 32
    dec dx
    jnz cd_s
    mov eax, [fs_cur]
    call fs_next
    cmp eax, 0xFFFFFFF8
    jb cd_l
    jmp sio_err
cd_ok:
    mov di, bx
    mov si, ebuf
    mov cx, [c_need]
    shl cx, 5
    rep movsb
    mov eax, [fs_cur]
    call wrbuf
    mov eax, [c_first]
    clc
    jmp done

; ---- delete --------------------------------------------------------------
s_delete:
    cmp byte [fs_ro], 0
    jne ro_err
    push ds
    pop es
    call getpath
    cmp byte [pbuf], 0
    je sio_err
    mov si, pbuf
    call fs_find
    jc sio_err
    mov [d_clu], eax
    mov eax, [fs_cur]
    mov [d_pcl], eax
    mov ax, [fs_eoff]
    mov [d_off], ax
    test word [fs_attr], 0x10
    jz dl_free
    mov eax, [d_clu]
    call rdbuf
    mov si, FSBUF
dl_e:
    test byte [si], 0x80
    jnz sio_err
    add si, 32
    dec dx
    jnz dl_e
dl_free:
    mov eax, [d_clu]
dl_l:
    cmp eax, 2
    jb dl_m
    cmp eax, 0xFFFFFFF8
    jae dl_m
    mov [d_cur], eax
    call fs_next
    push eax
    mov eax, [d_cur]
    xor bl, bl
    call bm_set
    mov eax, [d_cur]
    xor edx, edx
    call fat_set
    pop eax
    jmp dl_l
dl_m:
    mov eax, [d_pcl]
    call rdbuf
    mov si, [d_off]
    movzx cx, byte [si+1]
    inc cx
dl_k:
    and byte [si], 0x7F
    add si, 32
    loop dl_k
    mov eax, [d_pcl]
    call wrbuf
    clc
    jmp done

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

include '../../FS.INC'

msg_init db 'SYSTEMIO: Initializing exFAT driver', 13, 10, 0
msg_ready db 'SYSTEMIO: Ready (INT 60h)', 13, 10, 0
fs_lim dd 0
fs_ro db 0
bm_lba dd 0
bm_secs dd 0
dseg dw 0
doff dw 0
ses dw 0
e_idx dd 0
c_size dd 0
c_first dd 0
c_prev dd 0
c_cur dd 0
c_n dd 0
c_par dd 0
c_name dw 0
c_len dw 0
c_nn dw 0
c_need dw 0
c_attr db 0
d_clu dd 0
d_pcl dd 0
d_cur dd 0
d_off dw 0
curdir db 64 dup(0)
ubuf db 66 dup(0)
pbuf db 128 dup(0)
ebuf db 128 dup(0)

times 8192-($-$$) db 0
