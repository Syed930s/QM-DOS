#!/usr/bin/env python3
# Builds IMG/QM-DOS.IMG: MBR (BOOT.BIN) + one real exFAT partition containing BIN/.
import os, struct, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.path.join(root, 'BIN'); OUT = os.path.join(root, 'IMG', 'QM-DOS.IMG')
SEC = 512; SHIFT = 3; CL = SEC << SHIFT
TOTAL = 65536; PLBA = 2048; PLEN = TOTAL - PLBA
FATOFF = 24; FATLEN = 64; HEAP = FATOFF + FATLEN
NCL = (PLEN - HEAP) // (1 << SHIFT)
img = bytearray(TOTAL * SEC)
fat = {0: 0xFFFFFFF8, 1: 0xFFFFFFFF}
nxt = [2]
data = {}  # cluster -> bytes

def alloc(buf):
    n = max(1, -(-len(buf) // CL)); first = nxt[0]; nxt[0] += n
    for i in range(n):
        fat[first + i] = first + i + 1 if i < n - 1 else 0xFFFFFFFF
        data[first + i] = bytes(buf[i * CL:(i + 1) * CL]).ljust(CL, b'\0')
    return first, n

def ror16(h, b): return (((h << 15) | (h >> 1)) + b) & 0xFFFF
def ror32(h, b): return (((h << 31) | (h >> 1)) + b) & 0xFFFFFFFF
def upcase(c): return c.upper() if 'a' <= c <= 'z' else c

def entry_set(name, attr, first, size):
    u = name.encode('utf-16le'); nn = -(-len(name) // 15)
    h = 0
    for c in name:
        for b in upcase(c).encode('utf-16le'): h = ror16(h, b)
    e = bytearray(32 * (2 + nn))
    e[0] = 0x85; e[1] = 1 + nn; struct.pack_into('<H', e, 4, attr)
    struct.pack_into('<I', e, 8, 0x5A210000); struct.pack_into('<I', e, 12, 0x5A210000); struct.pack_into('<I', e, 16, 0x5A210000)
    e[32] = 0xC0; e[33] = 1; e[35] = len(name); struct.pack_into('<H', e, 36, h)
    struct.pack_into('<Q', e, 40, size); struct.pack_into('<I', e, 52, first); struct.pack_into('<Q', e, 56, size)
    for i in range(nn):
        o = 64 + 32 * i; e[o] = 0xC1; e[o + 2:o + 32] = u[i * 30:(i + 1) * 30].ljust(30, b'\0')
    s = 0
    for i, b in enumerate(e):
        if i in (2, 3): continue
        s = ror16(s, b)
    struct.pack_into('<H', e, 2, s)
    return bytes(e)

def dir_cluster(path):
    # allocate the directory first so its cluster number is known, fill after
    ents = b''
    first = nxt[0]; alloc(b'')
    for n in sorted(os.listdir(path)):
        p = os.path.join(path, n)
        if os.path.isdir(p):
            f, sz = dir_cluster(p); ents += entry_set(n, 0x10, f, sz)
        else:
            d = open(p, 'rb').read(); f, c = alloc(d); ents += entry_set(n, 0x20, f, len(d))
    assert len(ents) <= CL * 1, 'directory too big'
    data[first] = ents.ljust(CL, b'\0')
    return first, CL

# bitmap (cl 2), upcase (cl 3), root (cl 4)
bm_first, _ = alloc(b'')           # reserved, filled later
uc = b''.join(struct.pack('<H', ord(upcase(chr(i)))) for i in range(128))
uc_first, _ = alloc(uc)
ucsum = 0
for b in uc: ucsum = ror32(ucsum, b)
root_first, _ = dir_cluster(BIN)
used = nxt[0] - 2
bitmap = bytearray((NCL + 7) // 8)
for i in range(used): bitmap[i // 8] |= 1 << (i % 8)
data[bm_first] = bytes(bitmap).ljust(CL, b'\0')
rootents = bytearray(data[root_first])
sysents = bytearray(96)
sysents[0] = 0x81; struct.pack_into('<I', sysents, 20, bm_first); struct.pack_into('<Q', sysents, 24, len(bitmap))
sysents[32] = 0x82; struct.pack_into('<I', sysents, 36, ucsum); struct.pack_into('<I', sysents, 52, uc_first); struct.pack_into('<Q', sysents, 56, len(uc))
rootents = bytes(sysents[:64]) + bytes(rootents[:CL - 64])
assert not any(data[root_first][CL - 64:]), 'root overflow'
data[root_first] = rootents
for c, d in data.items():
    o = (PLBA + HEAP + (c - 2) * (1 << SHIFT)) * SEC; img[o:o + CL] = d
for c, v in fat.items():
    struct.pack_into('<I', img, (PLBA + FATOFF) * SEC + c * 4, v)
# VBR + boot region
vbr = bytearray(SEC)
vbr[0:3] = b'\xEB\x76\x90'; vbr[3:11] = b'EXFAT   '
struct.pack_into('<QQIIIII', vbr, 64, PLBA, PLEN, FATOFF, FATLEN, HEAP, NCL, root_first)
struct.pack_into('<I', vbr, 100, 0x514D0001); struct.pack_into('<H', vbr, 104, 0x0100)
vbr[108] = 9; vbr[109] = SHIFT; vbr[110] = 1; vbr[111] = 0x80; vbr[112] = 0xFF
vbr[510:512] = b'\x55\xAA'
reg = bytearray(SEC * 12); reg[0:SEC] = vbr
for i in range(1, 9): reg[i * SEC + 508:i * SEC + 512] = b'\0\0\x55\xAA'
s = 0
for i, b in enumerate(reg[:SEC * 11]):
    if i in (106, 107, 112): continue
    s = ror32(s, b)
reg[SEC * 11:SEC * 12] = struct.pack('<I', s) * (SEC // 4)
img[PLBA * SEC:(PLBA + 12) * SEC] = reg; img[(PLBA + 12) * SEC:(PLBA + 24) * SEC] = reg
# MBR
boot = open(os.path.join(BIN, 'System/QM-DOS/BOOT/BOOT.BIN'), 'rb').read()
img[0:446] = boot[:446]; img[SEC:len(boot)] = boot[SEC:]
img[446:462] = struct.pack('<B3sB3sII', 0x80, b'\xFE\xFF\xFF', 7, b'\xFE\xFF\xFF', PLBA, PLEN)
img[510:512] = b'\x55\xAA'
open(OUT, 'wb').write(img); print('IMG ok: %d clusters used' % used)
