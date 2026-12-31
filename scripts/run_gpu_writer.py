#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Simulate the actual write combiner from a Pocket GPU project with GHDL."""

from argparse import ArgumentParser
from pathlib import Path
from tempfile import TemporaryDirectory
import re
import subprocess

from prepare_gpu_writer import GPU, writer


def run(source):
    text = (source / 'project' / GPU).read_text()
    template = Path(__file__).resolve().parents[1] / 'sim/pocket/tb_gpu_writer.vhd'
    bench = template.read_text()
    signals = ('pixel64data pixel64wordEna pixel64addr pixel64filled pixel64source pixel64check '
               'pixel64timeout fifoOut_Wr fifoOut_Wr_1 fifoOut_Din').split()
    declarations = []
    for name in signals:
        rows = re.findall(rf'^ +signal +{name} *:[^;\n]+;', text, re.I | re.M)
        if len(rows) != 1:
            raise ValueError(f'Expected one {name} declaration')
        declarations.append(rows[0])
    bench = bench.replace('   -- writer declarations', '\n'.join(declarations))
    bench = bench.replace('   -- writer process', writer(text))

    with TemporaryDirectory() as d:
        tb = 'tb_gpu_writer'
        path = Path(d) / (tb + '.vhd')
        path.write_text(bench)
        subprocess.run(['ghdl', '-a', '--std=08', path.name], cwd=d, check=True)
        subprocess.run(['ghdl', '-e', '--std=08', tb], cwd=d, check=True)
        subprocess.run(['ghdl', '-r', '--std=08', tb, '--assert-level=error'], cwd=d, check=True)


if __name__ == '__main__':
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Original or patched Pocket project root')
    run(parser.parse_args().source)
