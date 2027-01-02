#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Run the two divider schedules against a common integer reference."""

from pathlib import Path
import argparse
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
EXPORT = HERE.parents[4] / 'scripts/export_pocket_precise_uv.py'


def test(folder, paired, fault=None):
    option = ['--paired'] if paired else []
    subprocess.run([sys.executable, '-B', EXPORT, folder, *option], check=True)
    if fault:
        module, old, new, expected = fault
        component = folder / (module + '.sv')
        text = component.read_text()
        if text.count(old) != 1:
            raise RuntimeError(f'Unexpected RTL near {old!r}')
        component.write_text(text.replace(old, new))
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
            'psx_precise_uv',
            '-CFLAGS',
            f'-std=c++17 -DPAIRED={int(paired)}',
            folder / 'psx_uv_ratio.sv',
            folder / 'psx_fine_planes.sv',
            folder / 'psx_precise_uv.sv',
            HERE / 'check.cpp',
        ],
        check=True,
        stdout=subprocess.DEVNULL,
    )
    result = subprocess.run(
        [build / 'Vpsx_precise_uv', folder / 'samples.bin'], capture_output=True, text=True
    )
    if fault:
        if result.returncode != 1 or expected not in result.stderr:
            raise RuntimeError(f'Fault missed for {old!r}\n{result.stdout}\n{result.stderr}')
        print('PASS rejected', module, old, flush=True)
        return
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    print('Paired trials' if paired else 'Single trials')
    print(result.stdout, end='', flush=True)
    return (folder / 'samples.bin').read_bytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        '--faults', action='store_true', help='also test four deliberately incorrect variants'
    )
    a = parser.parse_args()
    with tempfile.TemporaryDirectory() as path:
        root = Path(path)
        single = test(root / 'single', False)
        paired = test(root / 'paired', True)
        if not single or len(single) % 3 or single != paired:
            raise RuntimeError('Different valid bits or selected UVs')
        print('PASS matching schedules for', len(single) // 3, 'samples', flush=True)
        if a.faults:
            changes = [
                ('psx_precise_uv', 'hi[7:0]<lo[7:0]', "1'b0", 'reject disagreement'),
                (
                    'psx_precise_uv',
                    'full_pixel<=!double_grid',
                    'full_pixel<=double_grid',
                    'coordinate mismatch',
                ),
                ('psx_fine_planes', '&& row_selected &&', '&&', 'stale row'),
                ('psx_uv_ratio', 'trial_step(mid_v,d[i]', 'trial_step(mid_u,d[i]', 'coordinate mismatch'),
            ]
            for i, change in enumerate(changes):
                test(root / f'error{i}', True, change)


if __name__ == '__main__':
    main()
