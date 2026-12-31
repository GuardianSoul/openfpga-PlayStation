#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Reset the GPU pixel write timeout in a copy of the 0.6.5 release project."""

import argparse
import hashlib
from pathlib import Path
import re
import shutil

GPU = 'save-states/gpu.vhd'
WRITER_SHA256 = 'b66a6f42dc29336197359b73c514d4e2d8499f7b263dde694b293d5ab1de284c'


def writer(text):
    marker = 'fifoOut_Wr_1 <= fifoOut_Wr;'
    if text.count(marker) != 1:
        raise ValueError('Expected one GPU pixel writer')
    i = text.rindex('   process (clk2x)', 0, text.index(marker))
    end = '   end process;'
    j = text.index(end, i) + len(end)
    return text[i:j]


def fix(text):
    block = writer(text)
    if hashlib.sha256(block.encode()).hexdigest() != WRITER_SHA256:
        raise ValueError('Unrecognized or already patched GPU pixel writer')
    # A live timer can generate a write even when pixel64filled is clear.
    # Reset it before the CE gate, including when the console is paused.
    reset = "         if (reset = '1') then"
    if block.count(reset) != 1:
        raise ValueError('Expected one writer reset')
    return text.replace(block, block.replace(reset, reset + "\n            pixel64timeout <= 0;"))


def prepare(source, output, seed=None, jobs=None):
    if source.resolve() in output.resolve().parents:
        raise ValueError('Choose an output outside the source tree')
    project = source / 'project'
    if any((project / folder).exists() for folder in ('db', 'incremental_db', 'output_files')):
        raise ValueError('Use a clean project before compilation')
    settings = (project / 'apf_top.qsf').read_bytes().decode()
    if settings.count(f'-name VHDL_FILE "{GPU}" -library work') != 1:
        raise ValueError('Expected the 0.6.5 GPU assignment')
    for name, value in (('SEED', seed), ('NUM_PARALLEL_PROCESSORS', jobs)):
        if value is None:
            continue
        prefix = f'set_global_assignment -name {name} '
        settings, n = re.subn(rf'^{prefix}\d+$', f'{prefix}{value}', settings, flags=re.MULTILINE)
        if n != 1 or value < 1:
            raise ValueError(f'Invalid {name} assignment')
    updated = fix((project / GPU).read_bytes().decode())
    shutil.copytree(source, output)
    (output / 'project' / GPU).write_bytes(updated.encode())
    if seed is not None or jobs is not None:
        (output / 'project/apf_top.qsf').write_bytes(settings.encode())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Extracted 0.6.5 source archive')
    parser.add_argument('output', type=Path, help='New directory')
    parser.add_argument('--seed', type=int, help='Optional Quartus fitter seed')
    parser.add_argument('--jobs', type=int, help='Optional Quartus processor count')
    args = parser.parse_args()
    prepare(args.source, args.output, args.seed, args.jobs)
