#!/usr/bin/env python3
"""Build psx_cue_mount's firmware (rtl/pocket/cue_fw) into rtl/pocket/psx_cue_fw0.hex .. 3.hex.

The hex files (one per byte lane of the RAM) are committed, so building the core needs no RISC-V toolchain; run
this after changing the firmware (clang with the riscv32 target, ld.lld and
llvm-objcopy). --check rebuilds into a temporary file and fails if the
committed hex differs.
"""
import argparse
import re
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
# release062 cheats: the cd_index01 lanes (gi) plus CUE_CHEATS (psx_cue_mount CHEATS=1; the codes are in PlayStation.bin)
HEX_GC = [ROOT/f'rtl/pocket/psx_cue_fw_gc{lane}.hex' for lane in range(4)]
# release062 cheats_only: the cheats lanes (gc) without the extras' settings file
HEX_GO = [ROOT/f'rtl/pocket/psx_cue_fw_go{lane}.hex' for lane in range(4)]
# release062 cheats_wake: the go lanes, and the cheats after a wake or a loaded Memory
HEX_GW = [ROOT/f'rtl/pocket/psx_cue_fw_gw{lane}.hex' for lane in range(4)]
DEFS_GW = ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01', 'CUE_CHEATS', 'CUE_NO_EXTRAS', 'CUE_CHEATS_WAKE')
WORDS = 4096        # psx_cue_mount's RAM
CODE_LIMIT = 0x3E50  # link.ld: the stack starts here


STACK_FREE = 48      # at least this much stays free below the deepest call chain (CUE_CHEATS)


def stack_depth(elf):
    """The most stack any call chain from _start can use: (bytes, the chain), from the built program itself. The
    firmware has no interrupts; a function that calls itself, or a call through a pointer, stops this."""
    objdump = find_tool('llvm-objdump'); assert objdump, 'llvm-objdump is needed'
    own, calls, jumps, shared, cur = {}, {}, {}, {}, None
    for line in subprocess.run([objdump, '-d', '--no-show-raw-insn', str(elf)], capture_output=True, text=True, check=True).stdout.splitlines():
        if m := re.match(r'[0-9a-f]+ <(.+)>:', line): cur = m[1]; own[cur], calls[cur], jumps[cur], shared[cur] = 0, set(), set(), []; continue
        m = re.match(r'\s*[0-9a-f]+:\s+(\S+)\s*(.*)', line)
        if not m or not cur: continue
        op, arg = m.groups()
        if op == 'addi' and (d := re.match(r'sp, sp, -(\w+)', arg)): own[cur] += int(d[1], 0)
        if op in ('jal', 'j', 'jalr', 'jr', 'call', 'tail'):
            t = re.search(r'<([^>+]+)(\+0x[0-9a-f]+)?>', arg)
            if op == 'jal' and arg.startswith('t0,') and not t[1].startswith('__riscv_'): shared[cur].append(t[1])     # an entry shared by several functions: what it takes is this one's
            elif not t: assert op == 'jr' or 'ra' == arg, f'a call through a pointer: {line}'
            elif s := re.match(r'__riscv_save_(\d+)$', t[1]): own[cur] += (int(s[1]) + 4) // 4 * 16     # what it leaves taken
            elif not t[1].startswith('__riscv_restore') and t[1] != cur: (jumps if op in ('j', 'jr', 'tail') else calls)[cur].add(t[1])
    entry = dict(own)
    for f in own: own[f] += sum(entry[s] for s in shared[f]); calls[f] |= {c for s in shared[f] for c in calls[s] | jumps[s]}
    for f in own:
        if f.startswith('__riscv_'): own[f], calls[f], jumps[f] = 0, set(), set()
    # a function that jumps to another as its last step has given its own stack back first
    most = {f: (0, ()) for f in own}
    for _ in own:
        new = {f: max([(own[f], (f,))] + [(own[f] + most[c][0], (f, c)) for c in calls[f]] + [(most[c][0], (f, c)) for c in jumps[f]]) for f in own}
        if [x[0] for x in new.values()] == [x[0] for x in most.values()]: break
        most = new
    else: raise SystemExit('the firmware calls itself: its stack has no known limit')
    chain = ['_start']
    while len(most[chain[-1]][1]) > 1 and len(chain) < 40: chain.append(most[chain[-1]][1][1])
    return most['_start'][0], chain


def build(out, defines=(), src=None):
    src = src or SRC
    clang, objcopy = find_tool('clang'), find_tool('llvm-objcopy')
    if not clang or not objcopy: raise SystemExit('clang and llvm-objcopy are needed')
    with tempfile.TemporaryDirectory() as tmp:
        elf, binary = Path(tmp)/'fw.elf', Path(tmp)/'fw.bin'
        subprocess.run([clang, '--target=riscv32-unknown-elf', '-march=rv32i', '-mabi=ilp32', '-Os', '-mrelax' if 'CUE_CHEATS' in defines else '-mno-relax',      # short calls: room for the cheat reader
                        '-ffreestanding', '-fno-builtin', '-nostdlib', '-msmall-data-limit=0',
                        '-fuse-ld=lld', '-Wall', '-Werror', '-Wl,-T,' + str(src/('link_cheats.ld' if 'CUE_CHEATS' in defines else 'link.ld')), '-Wl,--gc-sections',
                        '-ffunction-sections', *[f'-D{d}' for d in defines], '-o', str(elf), str(src/'start.S'), str(src/'cue_mount.c')], check=True)
        if 'CUE_CHEATS' in defines:
            used, chain = stack_depth(elf)
            if used > WORDS*4 - CODE_LIMIT - STACK_FREE: raise SystemExit(f'the stack can take {used} bytes: ' + ' > '.join(chain))
        subprocess.run([objcopy, '-O', 'binary', '-j', '.text', '-j', '.high', *(('-j', '.winend') if 'CUE_CHEATS' in defines else ()), str(elf), str(binary)], check=True)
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
            build(out, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01', 'CUE_CHEATS'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GC)): raise SystemExit('rtl/pocket/psx_cue_fw_gc*.hex are stale: run scripts/build_cue_fw.py')
            build(out, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01', 'CUE_CHEATS', 'CUE_NO_EXTRAS'))
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GO)): raise SystemExit('rtl/pocket/psx_cue_fw_go*.hex are stale: run scripts/build_cue_fw.py')
            build(out, DEFS_GW)
            if any(a.read_text() != b.read_text() for a, b in zip(out, HEX_GW)): raise SystemExit('rtl/pocket/psx_cue_fw_gw*.hex are stale: run scripts/build_cue_fw.py')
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
    size = build(HEX_GC, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01', 'CUE_CHEATS'))
    print(f'rtl/pocket/psx_cue_fw_gc0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')

    size = build(HEX_GO, ('CUE_GENTABLE', 'CUE_AUDIO_SILENCE', 'CUE_DIRECT', 'CUE_INDEX01', 'CUE_CHEATS', 'CUE_NO_EXTRAS'))
    print(f'rtl/pocket/psx_cue_fw_go0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')
    size = build(HEX_GW, DEFS_GW)
    print(f'rtl/pocket/psx_cue_fw_gw0-3.hex: image ends at {size:#x} (stack from {CODE_LIMIT:#x})')


if __name__ == '__main__':
    sys.exit(main())
