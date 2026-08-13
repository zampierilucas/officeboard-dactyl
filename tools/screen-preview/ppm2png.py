#!/usr/bin/env python3
"""Convert the harness's binary PPM to PNG without needing PIL."""
import struct, sys, zlib

src, dst = sys.argv[1], sys.argv[2]
with open(src, 'rb') as f:
    assert f.readline().strip() == b'P6'
    w, h = map(int, f.readline().split())
    assert int(f.readline()) == 255
    data = f.read()

raw = b''.join(b'\x00' + data[y * w * 3:(y + 1) * w * 3] for y in range(h))

def chunk(tag, payload):
    return (struct.pack('>I', len(payload)) + tag + payload
            + struct.pack('>I', zlib.crc32(tag + payload) & 0xffffffff))

png = (b'\x89PNG\r\n\x1a\n'
       + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
       + chunk(b'IDAT', zlib.compress(raw, 9))
       + chunk(b'IEND', b''))
open(dst, 'wb').write(png)
print(f"{dst}: {w}x{h}")
