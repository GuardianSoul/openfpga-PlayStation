#!/usr/bin/env python3
"""Build psx_cue_mount's firmware (rtl/pocket/cue_fw) into rtl/pocket/psx_cue_fw0.hex .. 3.hex.

The hex files (one per byte lane of the RAM) are committed, so building the core needs no RISC-V toolchain; run
this after changing the firmware (clang with the riscv32 target, ld.lld and
llvm-objcopy). --check rebuilds into a temporary file and fails if the
committed hex differs.
"""
import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from tool_paths import ROOT, find_tool

SRC = ROOT/'rtl/pocket/cue_fw'
HEX = [ROOT/f'rtl/pocket/psx_cue_fw{lane}.hex' for lane in range(4)]
# The release's one-file stream variant (CUE_GENTABLE: generated track tables, no cheat applier; for
# psx_cue_mount CHEATS=0 with release062 area061_cd_stream_gentable.py)
HEX_GT = [ROOT/f'rtl/pocket/psx_cue_fw_gt{lane}.hex' for lane in range(4)]
# release062 opt-in cd_fetch_split: the one-file stream variant plus CUE_AUDIO_SILENCE (a CD-DA sector the Pocket
# cannot serve plays as silence)
HEX_GS = [ROOT/f'rtl/pocket/psx_cue_fw_gs{lane}.hex' for lane in range(4)]
# 0.6.1 hotfix (cd_fetch_split on 0.6.1's default image; psx_cue_mount CHEATS=0 there, so the unreachable cheat applier
# is left out for code space): CUE_NO_CHEATS + CUE_AUDIO_SILENCE
HEX_H1 = [ROOT/f'rtl/pocket/psx_cue_fw_h1{lane}.hex' for lane in range(4)]
# release062 opt-in cue_direct: the cd_fetch_split lanes (gs) plus CUE_DIRECT (files 0 and 1 of a many-file game
# JSON read from their own slots 101 / 102, not reopened by path into FILE_SLOT)
HEX_GD = [ROOT/f'rtl/pocket/psx_cue_fw_gd{lane}.hex' for lane in range(4)]
# release062 cd_index01: the cue_direct lanes (gd) plus CUE_INDEX01 (table word 3 = each track's INDEX 01)
HEX_GI = [ROOT/f'rtl/pocket/psx_cue_fw_gi{lane}.hex' for lane in range(4)]
WORDS = 4096        # psx_cue_mount's RAM
CODE_LIMIT = 0x3E50  # link.ld: the stack starts here


def build(out, defines=()):
    clang, objcopy = find_tool('clang'), find_tool('llvm-objcopy')
    if not clang or not objcopy: raise SystemExit('clang and llvm-objcopy are needed')
    with tempfile.TemporaryDirectory() as tmp:
        elf, binary = Path(tmp)/'fw.elf', Path(tmp)/'fw.bin'
        subprocess.run([clang, '--target=riscv32-unknown-elf', '-march=rv32i', '-mabi=ilp32', '-Os',
                        '-ffreestanding', '-fno-builtin', '-nostdlib', '-mno-relax', '-msmall-data-limit=0',
                        '-fuse-ld=lld', '-Wall', '-Werror', '-Wl,-T,' + str(SRC/'link.ld'), '-Wl,--gc-sections',
                        '-ffunction-sections', *[f'-D{d}' for d in defines], '-o', str(elf), str(SRC/'start.S'), str(SRC/'cue_mount.c')], check=True)
        subprocess.run([objcopy, '-O', 'binary', '-j', '.text', '-j', '.high', str(elf), str(binary)], check=True)
        data = binary.read_bytes()
    if len(data) > CODE_LIMIT: raise SystemExit(f'firmware is {len(data)} bytes, over {CODE_LIMIT}')
    data += bytes(WORDS*4 - len(data))
    for lane, path in enumerate(out): path.write_text(''.join(f'{b:02x}\n' for b in data[lane::4]))
    return len(data.rstrip(b'\0'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='fail if the committed hex is stale')
    args = parser.parse_args()
    if args.check:
        with tempfile.TemporaryDirectory() as tmp:
            out = [Path(tmp)/f'fw{lane}.hex' for lane in range(4)]
            build(out)
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX)): raise SystemExit('rtl/pocket/psx_cue_fw*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_GENTABLE',))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GT)): raise SystemExit('rtl/pocket/psx_cue_fw_gt*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GS)): raise SystemExit('rtl/pocket/psx_cue_fw_gs*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_NO_CHEATS', 'CUE_AUDIO_SILENCE'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_H1)): raise SystemExit('rtl/pocket/psx_cue_fw_h1*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GD)): raise SystemExit('rtl/pocket/psx_cue_fw_gd*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GI)): raise SystemExit('rtl/pocket/psx_cue_fw_gi*.hex are stale: run scripts/build_cue_fw.py')
        print('firmware hex is current')
        return
    size = build(HEX)
    print(f'rtl/pocket/psx_cue_fw0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_GT, ('CUE_GENTABLE',))
    print(f'rtl/pocket/psx_cue_fw_gt0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_GS, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE'))
    print(f'rtl/pocket/psx_cue_fw_gs0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_H1, ('CUE_NO_CHEATS', 'CUE_AUDIO_SILENCE'))
    print(f'rtl/pocket/psx_cue_fw_h10-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_GD, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT'))
    print(f'rtl/pocket/psx_cue_fw_gd0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_GI, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01'))
    print(f'rtl/pocket/psx_cue_fw_gi0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')


if __name__ == '__main__':
    sys.exit(main())
