#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Exercise an extracted, prepared v0.6.5 project. No console or disc needed."""

import argparse
import gzip
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / 'sim' / 'pocket'


def check_menu(path):
    items = json.loads(path.read_bytes())['interact']['variables']
    if len(items) != 16 or len({i['id'] for i in items}) != len(items):
        raise ValueError('Unexpected setting count or collision')
    (entry,) = [i for i in items if i['id'] == 55]
    if (
        entry['address'] != '0x50000040'
        or entry['defaultval'] != 0
        or entry['type'] != 'list'
        or [s['value'] for s in entry['options']] != [0, 1, 2, 4, 3, 5]
    ):
        raise ValueError('Controller setting differs from the hardware values')
    print('PASS menu, 16 entries', flush=True)


def run(build, work, replays, card_switch=False):
    p = build / 'project'
    rtl = build / 'repo' / 'rtl' / 'pocket'
    r = build / 'repo' / 'references' / 'PSX_MiSTer' / 'rtl'
    check_menu(build / 'interact.json')

    def execute(*args, match=None):
        command = [str(s) for s in args]
        if not shutil.which(command[0]):
            raise SystemExit(f'{command[0]} missing from PATH')
        done = subprocess.run(
            command, cwd=work, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=10800
        )
        print(done.stdout, end='', flush=True)
        if done.returncode or (match and match not in done.stdout):
            raise SystemExit('Simulation or result check failed: ' + ' '.join(command))

    def systemverilog(bench, *sources, match):
        execute('iverilog', '-g2012', '-s', bench, '-o', bench + '.vvp', *sources, BENCH / (bench + '.sv'))
        execute('vvp', bench + '.vvp', match=match)

    if not card_switch:
        systemverilog(
            'tb_pocket_tap_inputs',
            p / 'psx_pocket_tap_inputs.sv',
            rtl / 'psx_pocket_analog.sv',
            match='PASS APF tap inputs',
        )
        systemverilog(
            'tb_pocket_tap_inputs_ds',
            p / 'psx_pocket_tap_inputs.sv',
            p / 'psx_pocket_tap_inputs_ds.sv',
            rtl / 'psx_pocket_analog.sv',
            match='PASS APF analog tap inputs',
        )
    opts = ('--std=08', '-frelaxed')
    execute('ghdl', '-a', *opts, '--work=altera_mf', ROOT / 'sim/reference/altera_mf_altsyncram_model.vhd')
    execute(
        'ghdl',
        '-a',
        *opts,
        r / 'dpram.vhd',
        r / 'pJoypad.vhd',
        r / 'joypad_mem.vhd',
        p / 'joypad_pocket_tap.vhd',
        p / 'joypad_pad_table.vhd',
        p / 'joypad_pocket_tap_ds.vhd',
        p / 'joypad_card1.vhd',
        BENCH / 'tb_pocket_tap.vhd',
        BENCH / 'tb_pocket_tap_sio.vhd',
    )
    if card_switch:
        execute('ghdl', '-a', *opts, BENCH / 'tb_pocket_tap_card.vhd')
        # These are the internal routes, including the analog bit, not menu indices.
        for edges, label, totals in (
            (True, 'edge layout', (31, 27, 31, 27)),
            (False, 'layout', (416, 413, 428, 425)),
        ):
            for route, count in zip((1, 2, 5, 6), totals):
                execute(
                    'ghdl',
                    '-r',
                    *opts,
                    'tb_pocket_tap_card',
                    f'-gLAYOUT={route}',
                    f'-gEDGES_ONLY={str(edges).lower()}',
                    '--ieee-asserts=disable-at-0',
                    match=f'PASS {label} {route} bytes {count}',
                )
        return

    def replay(mode, port, trace, pads):
        if mode not in ('digital', 'analog') or port not in ('1', '2'):
            raise ValueError('Expected digital or analog and tap port 1 or 2')
        bench, label = ('tb_pocket_tap_ds', 'analog tap') if mode == 'analog' else ('tb_pocket_tap', 'tap')
        counts = []
        for kind, name in (('trace', trace), ('pads', pads)):
            opener = gzip.open if name.endswith('.gz') else open
            with opener(name, 'rb') as src:
                data = src.read()
            if not data.endswith(b'\n'):
                raise ValueError('Empty or incomplete controller fixture')
            counts.append(data.count(b'\n'))
            (work / kind).write_bytes(data)
        size, count = counts
        execute(
            'ghdl',
            '-r',
            *opts,
            bench,
            f'-gTAP_PORT={port}',
            '-gTRACE=trace',
            '-gBUTTONS=pads',
            '--ieee-asserts=disable-at-0',
            match=f'PASS {label}, {size} bytes in {count} selections',
        )

    execute('ghdl', '-r', *opts, 'tb_pocket_tap', match='PASS tap, 2271 bytes in 513 selections')
    execute('ghdl', '-a', *opts, BENCH / 'tb_pocket_tap_ds.vhd')
    execute(
        'ghdl',
        '-r',
        *opts,
        'tb_pocket_tap_ds',
        '--ieee-asserts=disable-at-0',
        match='PASS analog tap, 3540 bytes in 311 selections',
    )
    for record in replays:
        replay(*record)
    # Includes complete memory card write/read transactions and two long polls.
    execute(
        'ghdl',
        '-r',
        *opts,
        'tb_pocket_tap_sio',
        '-gTAP_BITS=3',
        '--ieee-asserts=disable-at-0',
        match='PASS SIO, 781 RX bytes and ACK interrupts',
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        'prepared', type=Path, help='output of prepare_pocket_multitap.py containing project/ and repo/'
    )
    suite = parser.add_mutually_exclusive_group()
    suite.add_argument(
        '--card-switch',
        action='store_true',
        help='run only the longer layout-switch and memory card tests',
    )
    suite.add_argument(
        '--replay',
        nargs=4,
        action='append',
        default=[],
        metavar=('MODE', 'PORT', 'TRACE', 'PADS'),
        help='extra transaction log for digital or analog mode on port 1 or 2',
    )
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='pocket-tap-') as tmp:
        run(args.prepared.resolve(), Path(tmp), args.replay, args.card_switch)
    print('PASS prepared project')


if __name__ == '__main__':
    main()
