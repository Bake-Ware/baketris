"""Puts single-architecture Mach-O files into one universal file (lipo -create, for machines without it): fat.py OUT IN IN"""
import struct
import sys

parts, off = [], 1 << 14
for p in sys.argv[2:]:
    d = open(p, "rb").read()
    magic, cpu, sub = struct.unpack("<III", d[:12])
    assert magic == 0xFEEDFACF, p
    parts.append((cpu, sub, off, d))
    off = (off + len(d) + (1 << 14) - 1) >> 14 << 14
out = bytearray(struct.pack(">II", 0xCAFEBABE, len(parts)))
for cpu, sub, at, d in parts:
    out += struct.pack(">IIIII", cpu, sub, at, len(d), 14)
for cpu, sub, at, d in parts:
    out += b"\0" * (at - len(out)) + d
open(sys.argv[1], "wb").write(out)
