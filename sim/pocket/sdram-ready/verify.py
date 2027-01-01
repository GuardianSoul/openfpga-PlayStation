#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check the source-domain invariant and the APF status → BIOS slot transition."""

from pathlib import Path
from tempfile import TemporaryDirectory
import argparse, subprocess, sys

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parents[2] / 'scripts'))
import prepare_pocket_ready as patch

# Relative path delays (ps) from the setup view at the slow 85 C corner
# of one 0.6.5-derived GTE fit. These are a transport stress vector,
# not a measurement of pulses on a Pocket. No inertial filtering.
DELAY_PS = [
    502,
    172,
    409,
    1177,
    1501,
    1396,
    968,
    697,
    573,
    0,
    76,
    1248,
    1145,
    1471,
    2124,
    554,
    647,
    1182,
    937,
]
POLL = 94430


def counter(label, source, formal=False):
    ports = ',output wire [18:0] bits,output wire ready' if formal else ''
    s = f'module {label}_counter(input wire clk3x,cpu_locked{ports});\n' + source
    if formal:
        s += 'assign bits=native_init_count[18:0];assign ready=native_init_done;\n'
    return s + 'endmodule\n'


def prove(where):
    # The equality relation holds at power-up. Prove one step from any
    # related pair, for either value of cpu_locked, dropping initial values.
    suffix = """
module both(input clk,cpu_locked, output same);
    wire [18:0] a,b;
    wire r,s;
    old_counter u(clk,cpu_locked,a,r);
    new_counter v(clk,cpu_locked,b,s);
    assign same=(a==b)&&(r==s);
endmodule
"""
    script = (
        'read_verilog -sv compare.sv; hierarchy -top both; proc; flatten; opt_clean; '
        'setattr -unset init w:*; sat -seq 2 -set-at 1 same 1 -prove same 1 -prove-skip 1'
    )
    for name, x, y in [
        ('real', '', ''),
        ('early', "19'h3a62c", "19'h1d316"),
        ('late', "19'h3a62c", "19'h74c58"),
        ('reset', "<=20'd0", "<=20'd1"),
    ]:
        if x:
            assert patch.AFTER.count(x) == 1
        new = patch.AFTER.replace(x, y) if x else patch.AFTER
        text = counter('old', patch.BEFORE, True) + counter('new', new, True) + suffix
        (where / 'compare.sv').write_text(text)
        flag = '-verify' if not x else '-falsify'
        subprocess.run(['yosys', '-q', '-p', script + ' ' + flag], cwd=where, check=True)
        print('PASS invariant' if not x else 'PASS detected ' + name + ' fault', flush=True)


def simulate(where, source):
    project = source / 'project'
    top = (project / patch.TOP).read_text()
    if patch.AFTER not in patch.transform(top):
        raise ValueError('Counter did not match')
    # Expand Icarus' two unused trailing ports explicitly.
    cmd = (project / 'bridge-cmd-lean/core_bridge_cmd.v').read_text()
    port = 'synch_3 s01(bridge_endian_little, endian_little_s, clk);'
    assert cmd.count(port) == 1
    (where / 'cmd.v').write_text(cmd.replace(port, port[:-2] + ',,);'))
    common = (source / 'repo/references/MIRLO64/platform/pocket/common.v').read_text()
    start = common.index('module synch_3 ')
    (where / 'counters.sv').write_text(
        counter('old', patch.BEFORE)
        + counter('new', patch.AFTER)
        + common[start : common.index('endmodule', start) + 9]
        + '\n'
    )
    # The first coincidence alone does not fail the loader. In that case
    # FREEZE waits for the real ready edge and the BIOS word is accepted.
    for early, phase in [(0, 5944291), (1, 5650000), (2, 5944291)]:
        decl = f'localparam integer SKEW={int(early > 0)},EARLY={early},PHASE={phase},SAMPLE={POLL};\n'
        decl += 'wire [18:0] skewed;\n'
        for bit, delay in enumerate(DELAY_PS):
            decl += (
                f'wire #{1000 * delay} d{bit}=old.native_init_count[{bit}]; assign skewed[{bit}]=d{bit};\n'
            )
        (where / 'skew.svh').write_text(decl)
        print(
            'Model',
            'path-skew stress' if early else 'zero skew',
            'phase fs',
            phase,
            'early samples',
            early,
            flush=True,
        )
        subprocess.run(
            [
                'iverilog',
                '-g2012',
                '-s',
                'tb',
                '-o',
                'startup',
                here / 'models.sv',
                'counters.sv',
                project / 'release-boot/psx_boot_gate.sv',
                'cmd.v',
                project / 'bios-names/psx_bios_loader.sv',
                here / 'startup.sv',
            ],
            cwd=where,
            check=True,
        )
        subprocess.run(['vvp', 'startup'], cwd=where, check=True)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('source', type=Path, help="Unpatched 0.6.5 archive with repo/ and project/")
    ap.add_argument('--proof-only', action='store_true')
    a = ap.parse_args()
    if not __debug__:
        ap.error('Enable assertions')
    with TemporaryDirectory() as tmp:
        prove(Path(tmp))
        if not a.proof_only:
            simulate(Path(tmp), a.source.resolve())
