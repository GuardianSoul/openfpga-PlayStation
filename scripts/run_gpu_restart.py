#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Test the GPU-specific packed divider from a stock or patched release project."""

import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Extracted or prepared 0.6.5 source tree')
    parser.add_argument('--expect-stale', action='store_true', help='Require both stock failure signatures')
    args = parser.parse_args()
    gpu = (args.source / 'project/save-states/gpu.vhd').read_text()
    marker = 'entity gpu_lane_divider is'
    if gpu.count(marker) != 1:
        parser.error('Expected one packed GPU divider')
    start = gpu.index(marker)
    end = gpu.index('end architecture;', start) + len('end architecture;')
    bench = Path(__file__).resolve().parents[1] / 'sim/pocket/tb_gpu_restart.vhd'
    with TemporaryDirectory() as temp:
        (Path(temp) / 'lane.vhd').write_text(
            'library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;\n' + gpu[start:end] + '\n'
        )
        for action, *options in (
            ('-a', 'lane.vhd', str(bench)),
            ('-e', 'tb_gpu_restart'),
            ('-r', 'tb_gpu_restart', f'-gEXPECT_STALE={str(args.expect_stale).lower()}', '--assert-level=error'),
        ):
            subprocess.run(['ghdl', action, '--std=08', *options], cwd=temp, check=True)


if __name__ == '__main__':
    main()
