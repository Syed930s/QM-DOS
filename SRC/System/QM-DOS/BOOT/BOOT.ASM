use16
org 0x7C00
	jmp 0:s1
s1:
	cli
	xor ax,ax
	mov ds,ax
	mov es,ax
	mov ss,ax
	mov sp,0x7C00
	sti
	cld
	mov [0x504],dl
	mov si,dap1
	mov ah,0x42
	int 0x13
	jmp boot
dap1 db 16,0
	dw 4,0x7E00,0
	dd 1,0
	times 446-($-$$) db 0
	db 0x80,0x00,0x02,0x00,0x07,0x00,0xC1,0x07
	dd 2048
	dd 63488
	times 48 db 0
	dw 0xAA55
boot:
	mov word [0x5C0],0x0010
	mov word [0x5C2],0x0001
	mov word [0x5CA],0x0000
	mov si,0x7C00+446
pl:
	cmp byte [si+4],0
	je pn
	mov [0x51C],si
	mov eax,[si+8]
	mov [0x500],eax
	mov ax,[0x500]
	mov bx,0xA000
	xor dx,dx
	call rd1
	jc pn
	cmp dword [0xA003],0x41465845
	jne pn
	cmp byte [0xA007],'T'
	jne pn
	mov ax,[0xA050]
	mov [0x506],ax
	mov ax,[0xA058]
	mov [0x508],ax
	mov ax,[0xA060]
	mov [0x50A],ax
	mov al,[0xA06D]
	mov [0x50C],al
	mov di,[0x50A]
	mov si,nsys
	mov cx,6
	call scan
	jc pn
	test word [0x516],0x10
	jz pn
	mov di,[0x514]
	mov si,nker
	mov cx,10
	call scan
	jc pn
	cmp word [0x518],0
	je pn
	mov cx,[0x514]
	jcxz pn
	mov ax,0x1000
	mov es,ax
	xor di,di
	mov dx,[0x518]
kl:
	call rdct
	sub dx,ax
	jbe kx
	call fnext
	jcxz pn
	jmp kl
kx:
	jmp 0x1000:0x0000
pn:
	mov si,[0x51C]
	add si,16
	cmp si,0x7C00+510
	jb pl
	mov si,mboot
pr:
	lodsb
	cmp al,'$'
	je hf
	mov ah,0x0E
	mov bx,0x0007
	int 0x10
	jmp pr
hf:
	hlt
	jmp hf
rd1:
	pusha
	mov [0x5C4],bx
	mov [0x5C6],dx
	mov [0x5C8],ax
	mov si,0x5C0
	mov dl,[0x504]
	mov ah,0x42
	int 0x13
	popa
	ret
rdct:
	push di
	mov bx,di
	mov dx,es
	mov ax,cx
	sub ax,2
	push cx
	mov cl,[0x50C]
	shl ax,cl
	pop cx
	add ax,[0x508]
	add ax,[0x500]
	mov di,0x0001
	push cx
	mov cl,[0x50C]
	shl di,cl
	pop cx
rl:
	call rd1
	add bx,0x0200
	inc ax
	dec di
	jnz rl
	pop di
	push cx
	mov ax,0x0001
	mov cl,[0x50C]
	add cl,9
	shl ax,cl
	add di,ax
	pop cx
	ret
fnext:
	push di
	push bx
	push dx
	mov ax,cx
	shl ax,1
	shl ax,1
	mov di,ax
	and di,0x01FF
	push cx
	mov cl,9
	shr ax,cl
	pop cx
	add ax,[0x506]
	add ax,[0x500]
	mov bx,0xA000
	xor dx,dx
	call rd1
	mov bx,0xA000
	add bx,di
	mov cx,[bx]
	cmp word [bx+2],0
	jne ffe
	cmp cx,0xFFF8
	jae ffe
	pop dx
	pop bx
	pop di
	ret
ffe:
	xor cx,cx
	pop dx
	pop bx
	pop di
	ret
scan:
	push di
	push si
	push cx
	mov di,0x520
	rep movsw
	pop cx
	pop si
	pop di
	mov [0x510],cx
	mov [0x50E],di
scl:
	mov cx,[0x50E]
	mov di,0x8800
	call rdct
	mov di,0x8800
	mov ax,0x0010
	mov cl,[0x50C]
	shl ax,cl
	mov dx,ax
sent:
	cmp byte [di],0
	je sfa
	cmp byte [di],0x85
	jne ssk
	movzx ax,byte [di+35]
	cmp ax,[0x510]
	jne ssk
	push di
	add di,66
	mov si,0x520
	mov cx,[0x510]
scw:
	lodsw
	cmp ax,[di]
	jne scb
	add di,2
	loop scw
	pop di
	mov ax,[di+4]
	mov [0x516],ax
	mov ax,[di+52]
	mov [0x514],ax
	mov ax,[di+56]
	mov [0x518],ax
	clc
	ret
scb:
	pop di
ssk:
	add di,32
	dec dx
	jnz sent
snc:
	mov cx,[0x50E]
	call fnext
	mov [0x50E],cx
	jcxz sfa
	jmp scl
sfa:
	stc
	ret
nsys du 'System'
nker du 'KERNEL.SYS'
mboot db 'QM-DOS: no system partition',13,10,'$'
	times 2560-($-$$) db 0
