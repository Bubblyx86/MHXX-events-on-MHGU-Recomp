"""Convert the project ARM ELF to a Forge NRO."""
import hashlib
import struct

def convert(data):
    assert data[:6] == b'\x7fELF\x01\x01' and struct.unpack_from('<H', data, 18)[0] == 40
    phoff = struct.unpack_from('<I', data, 28)[0]
    phsize, phnum = struct.unpack_from('<HH', data, 42)
    loads = []
    for i in range(phnum):
        p = struct.unpack_from('<8I', data, phoff+i*phsize)
        if p[0] == 1:
            loads.append(p)
    assert len(loads) == 3 and loads[0][2] == 0
    segs = [(p[2], (p[4]+4095)&~4095) for p in loads]
    total = max(a+n for a, n in segs)
    image = bytearray(total)
    for p in loads:
        image[p[2]:p[2]+p[4]] = data[p[1]:p[1]+p[4]]
    image[16:128] = bytes(112)
    image[16:20] = b'NRO0'
    struct.pack_into('<I', image, 24, total)
    for i, (off, size) in enumerate(segs):
        struct.pack_into('<II', image, 32+i*8, off, size)
    bss = max(0, ((loads[2][5]+4095)&~4095)-segs[2][1])
    struct.pack_into('<I', image, 56, bss)
    image[64:96] = hashlib.sha256(data).digest()
    assert image[struct.unpack_from('<I', image, 4)[0]:][:4] == b'MOD0'
    return image
