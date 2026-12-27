#!/usr/bin/env python3
"""
Convert a Zephyr ELF32 (RISC-V) image into the test.pat format expected by the
wujian100_open testbench (tb/tb.v).

The testbench loads test.pat with $readmemh into a 32-bit word array that is
written into ISRAM (0x0 - 0xFFFF). Only ELF PT_LOAD segments whose physical
load address (p_paddr) falls inside ISRAM are emitted, using p_paddr as the
load location (XIP: .data is stored in ISRAM and copied to DSRAM by startup).

Format: one line per 32-bit word, "@<word_index> <hex_word>". The word is
formatted big-endian with respect to the target address (lowest-address byte
in bits [31:24]), matching the existing tools/Srec2vmem.py output and the byte
lane wiring in tb/tb.v.
"""

import argparse
import struct
import sys

ISRAM_BASE = 0x00000000
ISRAM_SIZE = 0x00010000  # 64 KiB

PT_LOAD = 1
ELF_MAGIC = b"\x7fELF"
ELFCLASS32 = 1
ELFDATA2LSB = 1


def read_elf32_load_segments(path):
    with open(path, "rb") as f:
        data = f.read()

    if len(data) < 52:
        raise ValueError(f"{path}: file too small to be an ELF32")
    if data[:4] != ELF_MAGIC:
        raise ValueError(f"{path}: not an ELF file")
    if data[4] != ELFCLASS32:
        raise ValueError(f"{path}: not ELF32")
    if data[5] != ELFDATA2LSB:
        raise ValueError(f"{path}: not little-endian ELF")

    (e_phoff,) = struct.unpack_from("<I", data, 28)
    e_phentsize, e_phnum = struct.unpack_from("<HH", data, 42)
    if e_phentsize < 32:
        raise ValueError(f"{path}: unexpected program header size {e_phentsize}")

    segments = []
    for i in range(e_phnum):
        off = e_phoff + i * e_phentsize
        if off + 32 > len(data):
            raise ValueError(f"{path}: truncated program header {i}")
        p_type, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_flags, p_align = (
            struct.unpack_from("<IIIIIIII", data, off)
        )
        if p_type != PT_LOAD or p_filesz == 0:
            continue
        if p_offset + p_filesz > len(data):
            raise ValueError(f"{path}: segment {i} extends past end of file")
        segments.append(
            {
                "paddr": p_paddr,
                "vaddr": p_vaddr,
                "filesz": p_filesz,
                "memsz": p_memsz,
                "bytes": data[p_offset : p_offset + p_filesz],
            }
        )
    return segments


def build_isram_image(segments):
    image = bytearray(ISRAM_SIZE)

    for seg in segments:
        addr = seg["paddr"]
        size = seg["filesz"]
        if addr >= ISRAM_BASE + ISRAM_SIZE or addr + size <= ISRAM_BASE:
            continue
        if addr < ISRAM_BASE or addr + size > ISRAM_BASE + ISRAM_SIZE:
            raise ValueError(
                f"PT_LOAD segment at 0x{addr:08x} (size 0x{size:x}) is not "
                f"fully inside ISRAM"
            )
        image[addr - ISRAM_BASE : addr - ISRAM_BASE + size] = seg["bytes"]

    return image


def main(argv):
    parser = argparse.ArgumentParser(
        description="Convert Zephyr ELF32 to wujian100_open test.pat"
    )
    parser.add_argument("elf", help="input ELF32 file (e.g. zephyr.elf)")
    parser.add_argument(
        "-o", "--output", default="test.pat", help="output pattern file (default: test.pat)"
    )
    parser.add_argument(
        "--size",
        default=ISRAM_SIZE,
        type=lambda x: int(x, 0),
        help="size of ISRAM image in bytes (default: 0x10000)",
    )
    args = parser.parse_args(argv)

    if args.size % 4 != 0:
        parser.error("--size must be a multiple of 4")

    segments = read_elf32_load_segments(args.elf)
    image = build_isram_image(segments)
    if args.size != ISRAM_SIZE:
        if args.size < ISRAM_SIZE:
            image = image[: args.size]
        else:
            image = image + bytearray(args.size - ISRAM_SIZE)

    with open(args.output, "w") as out:
        for word_index in range(len(image) // 4):
            b0, b1, b2, b3 = image[word_index * 4 : word_index * 4 + 4]
            word = (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
            out.write(f"@{word_index:08x} {word:08x}\n")

    print(
        f"Wrote {args.output}: {len(image) // 4} words "
        f"({len(image)} bytes), {len(segments)} PT_LOAD segment(s)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
