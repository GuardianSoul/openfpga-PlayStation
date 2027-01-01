#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Run isolated texture tests. Requires Python 3.10+, Verilator 5 and C++17."""

import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
EXPORT = HERE.parents[3] / 'scripts/export_pocket_texture.py'


def build(root, scale, fault=None, paired=False):
    folder = root / str(scale)
    options = ['--paired'] if paired else []
    subprocess.run([sys.executable, '-B', EXPORT, folder, '--scale', str(scale), *options], check=True)
    shader = folder / 'psx_vertex_shader.sv'
    if fault:
        old, new = fault
        source = shader.read_text()
        if source.count(old) != 1:
            raise RuntimeError(f'Unexpected test source near {old}')
        shader.write_text(source.replace(old, new))
    build = folder / 'obj'
    subprocess.run(
        [
            'verilator',
            '--cc',
            '--exe',
            '--build',
            '-j',
            '1',
            '--assert',
            '--Mdir',
            build,
            '--top-module',
            'psx_vertex_shader',
            '-CFLAGS',
            f'-std=c++17 -DSCALE={scale}' + (' -DPAIRED' if paired else ''),
            folder / 'psx_uv_ratio.sv',
            shader,
            HERE / 'check.cpp',
        ],
        check=True,
        stdout=subprocess.DEVNULL,
    )
    output = folder / 'native.bin'
    result = subprocess.run([build / 'Vpsx_vertex_shader', output], capture_output=True, text=True)
    if fault:
        expected = 'unsolicited row' if 'row_selected' in old else 'texture mismatch'
        if result.returncode != 1 or expected not in result.stderr:
            raise RuntimeError(f'Fault was not caught: {fault}\n{result.stderr}')
        print(f'PASS detected {old} -> {new}')
    else:
        if result.returncode:
            raise RuntimeError(result.stderr)
        print(result.stdout.strip())
        return output.read_bytes(), output.with_suffix('.bin.all').read_bytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--paired', action='store_true', help='also compare both grids with paired trials')
    parser.add_argument('--faults', action='store_true', help='also break the grid and first-row guard')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        native = build(root, 1)
        doubled = build(root, 2)
        if not native[0] or doubled[0] != native[0]:
            raise RuntimeError('The common grid differs')
        print('PASS every original texture selection matches')
        if args.paired:
            for scale, reference in enumerate((native, doubled), start=1):
                if build(root / 'paired', scale, paired=True) != reference:
                    raise RuntimeError(f'Paired trial mismatch at scale {scale}')
                print(f'PASS all texture and fallback decisions match at scale {scale}')
        if args.faults:
            for index, change in enumerate(
                [
                    ("first_x,2'b0", "first_x[10:1],3'b0"),
                    ("first_y,2'b0", "first_y[9:1],3'b0"),
                    ('data[p]<<2', 'data[p]<<3'),
                    ('loaded && row_selected &&', 'loaded &&'),
                ]
            ):
                build(root / f'fault{index}', 2, change, paired=args.paired)


if __name__ == '__main__':
    main()
