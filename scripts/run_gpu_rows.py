#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Compare release and patched GPU polygon outputs using GHDL."""

import argparse
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

from prepare_gpu_rows import GPU, POLY, transform

here = Path(__file__).resolve().parents[1] / "sim/pocket/gpu_rows"
variants = ("release", "watchdog", "pipeline")
flags = ["--std=08", "-frelaxed"]


def build(project, out, variant):
    out.mkdir()
    poly, gpu = ((project / name).read_bytes().decode() for name in (POLY, GPU))
    if variant != "release":
        poly, gpu = transform(poly, gpu, variant == "pipeline")
    # The only memory simulation model required here is a pair of four-word
    # vertex banks. Use direct entity instantiation for GHDL.
    assert poly.count(' : altsyncram\n') == 2
    poly = poly.replace(' : altsyncram\n', ' : entity work.altsyncram\n')
    poly = poly.replace('library altera_mf;\nuse altera_mf.altera_mf_components.all;\n', '').replace(
        'library mem;\n', ''
    )
    # GHDL drives unresolved members of a composite inout as U. Give the
    # two sides of each record separate directions just in the simulation.
    tb = (here / 'tb.vhd').read_text()
    if variant == "pipeline":
        assert tb.count('-- PACE_PORT') == 1
        tb = tb.replace('-- PACE_PORT', 'paceOn=>pace,')
    for i in range(1, 7):
        poly, hits = re.subn(
            rf'div{i}\s*: inout div_type;', f'div{i}_in : in div_type; div{i}_out : out div_type;', poly
        )
        assert hits == 1
        for field in ('start', 'dividend', 'divisor'):
            poly = poly.replace(f'div{i}.{field}', f'div{i}_out.{field}')
        for field in ('done', 'quotient', 'remainder'):
            poly = poly.replace(f'div{i}.{field}', f'div{i}_in.{field}')
        assert f'div{i}.' not in re.sub(r'--[^\n]*', '', poly)
        tb = tb.replace(f'div{i}=>d({i})', f'div{i}_in=>din({i}), div{i}_out=>d({i})')
    (out / 'tb.vhd').write_text(tb)
    (out / 'poly.vhd').write_text(poly)
    assert gpu.count('entity gpu_lane_divider is') == 1
    i = gpu.index('entity gpu_lane_divider is')
    j = gpu.index('end architecture;', i) + len('end architecture;')
    (out / 'divider.vhd').write_text(
        'library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;\n' + gpu[i:j] + '\n'
    )
    files = [
        project / 'fill-display/pGPU.vhd',
        project.parent / 'repo/rtl/pocket/psx_gpu_recip_unit.vhd',
        out / 'divider.vhd',
        here / 'ram.vhd',
        out / 'poly.vhd',
        out / 'tb.vhd',
    ]
    for cmd in [['-a', *flags, *files], ['-e', *flags, 'tb']]:
        subprocess.run(['ghdl', *cmd], check=True, cwd=out)


def run(out, turbo=False, gaps=False, expire=False):
    generics = dict(turbo=turbo, gaps=gaps, expire=expire, expect_bug=out.name == 'release')
    print(out.name, generics, flush=True)
    subprocess.run(
        [
            'ghdl',
            '-r',
            *flags,
            'tb',
            *(f'-g{k}={str(v).lower()}' for k, v in generics.items()),
            '--ieee-asserts=disable',
            '--assert-level=error',
        ],
        cwd=out,
        check=True,
    )
    trace = (out / 'trace.txt').read_bytes()
    assert trace and not re.search(rb'[^PR0-9A-F\n]', trace)
    times = [tuple(map(int, line.split())) for line in (out / 'cycles.txt').read_text().splitlines()]
    assert len(times) == (6 if expire else 12)
    assert trace.count(b'R') == sum(t[1] for t in times)
    assert trace.count(b'P') == sum(t[2] for t in times)
    return trace, times


def compare(project, temp, timeouts):
    for name in variants:
        build(project, temp / name, name)
    for gaps in (False, True):
        reference, times = run(temp / 'release', gaps=gaps)
        control, observed = run(temp / 'watchdog', gaps=gaps)
        assert reference == control and times == observed
        slow, observed = run(temp / 'pipeline', gaps=gaps)
        assert reference == slow and times == observed
        fast, reduced = run(temp / 'pipeline', turbo=True, gaps=gaps)
        assert reference == fast
        assert [t[1:] for t in times] == [t[1:] for t in reduced]
        before, after = (sum(row[0] for row in rows) for rows in (times, reduced))
        assert after < before
        print(
            f"PASS gaps={gaps}: {sum(t[2] for t in times)} pixels, {sum(t[1] for t in times)} reads, "
            f"{before} clocks, {after} Turbo",
            flush=True,
        )
    if timeouts:
        for name in variants:
            run(temp / name, turbo=name == "pipeline", expire=True)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Enable Python assertions to compare traces")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Clean, unmodified 0.6.5 source archive root')
    parser.add_argument('--timeouts', action='store_true', help='Also exercise the full 20-bit watchdog')
    args = parser.parse_args()
    with TemporaryDirectory() as folder:
        compare(args.source.resolve() / 'project', Path(folder), args.timeouts)
