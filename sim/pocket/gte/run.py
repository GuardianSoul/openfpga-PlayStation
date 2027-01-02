#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Exercise the actual project modules and read path. Requires Icarus Verilog."""

from pathlib import Path
import argparse
import subprocess
import tempfile

from edges import check_edges

HERE = Path(__file__).resolve().parent
ADAPTER = 'psx/psx_top/gte-multicycle/laxer_mister_adapter.sv'


def block(text, first, limit):
    if text.count(first) != 1:
        raise ValueError('Unexpected adapter near ' + first)
    start = text.index(first)
    return text[start : text.index(limit, start)]


def read_path(project):
    # Isolate just the hardware between the GTE registers and CPU bus. The
    # testbench drives the engine's flags and asynchronous data independently.
    text = (project / ADAPTER).read_text()
    return (
        'reg '
        + block(text, '[15:0] gte_depth', ',')
        + ';\n'
        + block(text, '    wire [9:0] coded;', '    PocketGTEEngine')
        + block(text, '    always @(posedge clk2x)\n        if (reset) gte_depth', "    // The CPU's")
    )


def simulate(project, work, top, test, modules, expect=None):
    executable = work / top
    sources = [project / ('psx_' + name + '.sv') for name in modules]
    subprocess.run(
        ['iverilog', '-g2012', '-o', executable, '-s', top, *sources, HERE / test], cwd=work, check=True
    )
    result = subprocess.run(['vvp', executable], capture_output=True, text=True, cwd=work, timeout=120)
    output = result.stdout + result.stderr
    if expect is not None:
        if result.returncode == 0 or expect not in output:
            raise RuntimeError('Fault escaped detection\n' + output)
        return
    if result.returncode != 0 or 'PASS ' not in output:
        raise RuntimeError(output)
    print(output, end='', flush=True)


def run(project, work, faults):
    inputs = ['projected_fifo', 'zip_z']
    sampler = ['zip_z', 'uv_ratio', 'vertex_shader', 'vertex_sampler']
    original = read_path(project)
    include = work / 'source.inc'
    include.write_text(original)
    simulate(project, work, 'source_test', 'projection.sv', inputs)
    simulate(project, work, 'bench', 'eligibility.sv', sampler)
    simulate(project, work, 'witness', 'witness.sv', sampler)
    check_edges(project, work, faults)
    if faults:
        for anchor, replacement in [
            ('[23:21],vertex_meta[19:17]', '[19:17],vertex_meta[23:21]'),
            ('(|coded) ?', "1'b1 ?"),
            ('ce && gte_readEna', 'ce'),
        ]:
            if original.count(anchor) != 1:
                raise ValueError(anchor)
            include.write_text(original.replace(anchor, replacement))
            simulate(project, work, 'source_test', 'projection.sv', inputs, 'source mismatch')
        print('PASS rejected swapped X/Y, stale fractions and a disabled CPU read')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('prepared', type=Path)
    parser.add_argument('--faults', action='store_true')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        run(args.prepared.resolve() / 'project', Path(tmp), args.faults)
