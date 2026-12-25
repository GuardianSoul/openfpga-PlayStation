#!/usr/bin/env python3
"""Simulate rtl/memory/psx_sdram_ctrl.sv against a strict SDRAM chip model.

Random PSX-like traffic on every channel (CPU reads, cache fills, DMA reads
and writes, SPU and loader accesses, forced refreshes) is checked against a
golden memory, and the chip model reports every command-timing violation.
  python3 scripts/run_sdram_ctrl.py [--ops N] [--seed S]
"""
import argparse
import collections
import json
from pathlib import Path
import re
import statistics
import subprocess
import sys
import tempfile

from tool_paths import ROOT, find_tool

ALTDDIO = """module altddio_out #(parameter extend_oe_disable="", intended_device_family="", invert_output="",
    lpm_hint="", lpm_type="", oe_reg="", power_up_high="", integer width=1) (
    input wire [width-1:0] datain_h, datain_l, input wire outclock, output wire [width-1:0] dataout,
    input wire aclr, aset, oe, outclocken, sclr, sset);
    assign dataout = oe ? (outclock ? datain_h : datain_l) : {width{1'bz}};
endmodule
"""


def latencies(log):
    kinds = collections.defaultdict(list); summary = None
    for line in log.read_text().splitlines():
        words = line.split()
        if words[0] == 'summary': summary = dict(zip(words[1::2], words[2::2]))
        else: kinds[words[0]].append(int(words[2]) - int(words[1]))
    return kinds, summary


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--ops', type=int, default=4000)
    parser.add_argument('--pins', action='store_true', help='also write ours-pins.log (chip pins every clk3) in the work directory')
    parser.add_argument('--hint', action='store_true', help='drive the read-hint ports (controllers with prepare_ram_read_hint.py)')
    parser.add_argument('--immediate', action='store_true', help='request a scalar read that follows one on the edge that sees its ready')
    parser.add_argument('--cheats', action='store_true', help='half of the ch3 requests are cheat accesses to the main RAM rows the CPU and DMA use (needs --open-row)')
    parser.add_argument('--ctrl', type=Path, default=ROOT/'rtl/memory/psx_sdram_ctrl.sv', help='controller source (e.g. a prepare step\'s output)')
    parser.add_argument('--seed', type=int, default=1)
    parser.add_argument('--main4', type=int, choices=(0, 1, 2), default=0, help='bench map for a prepare_main_4bank.py controller (1 plain, 2 --hash)')
    parser.add_argument('--cas', type=int, choices=(2, 3), default=2, help='controller and chip CAS latency (the reference runs only at 2)')
    parser.add_argument('--dclk', type=float, default=2.0, help='ns: chip clock delay from the FPGA clock edge to the chip')
    parser.add_argument('--tret', type=float, default=2.0, help='ns: data return delay from the chip to the FPGA input register')
    parser.add_argument('--tac', type=float, help='ns: chip clock-to-data max (default: datasheet 6.0 at CL2, 5.5 at CL3)')
    parser.add_argument('--toh', type=float, default=2.5, help='ns: chip data hold min')
    parser.add_argument('--compare-cl2', action='store_true', help='with --cas 3: also run CL2 on the same traffic and fail if any access kind idle latency grows by more than one clk1x (mean: 1.5, queueing)')
    parser.add_argument('--spu-first', action='store_true', help='SPU_FIRST=1: also run SPU_FIRST=0 on the same traffic; ch3 worst-case latency must drop and no access kind may lose correctness')
    parser.add_argument('--open-row', action='store_true', help='OPEN_ROW=1 (CL3): rows stay open; main RAM bit 10 selects bank 3')
    parser.add_argument('--spu-first-param', type=int, default=0, help=argparse.SUPPRESS)
    parser.add_argument('--expect-fail', action='store_true', help='control: pass only if the controller misreads (delays outside its capture window)')
    args = parser.parse_args()
    if args.open_row and args.cas != 3: parser.error('--open-row needs --cas 3')
    iverilog, vvp = find_tool('iverilog'), find_tool('vvp')
    if not iverilog or not vvp: sys.exit('Icarus Verilog not found (scripts/setup_iverilog.sh)')
    parent = ROOT/'build/sim/sdram-ctrl'; parent.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix='run-', dir=parent))
    (work/'altddio_out.sv').write_text(ALTDDIO)
    if args.spu_first: args.spu_first_param = 1
    tac = args.tac if args.tac is not None else (6.0 if args.cas == 2 else 5.5)
    sources = [work/'altddio_out.sv', args.ctrl, ROOT/'sim/memory/sdram_chip_model.sv',
               ROOT/'sim/memory/tb_psx_sdram_ctrl.sv']
    params = [f'-Ptb_psx_sdram_ctrl.OPS={args.ops}', f'-Ptb_psx_sdram_ctrl.SEED={args.seed}',
              f'-Ptb_psx_sdram_ctrl.CAS={args.cas}', f'-Ptb_psx_sdram_ctrl.SPU_FIRST={args.spu_first_param}',
              f'-Ptb_psx_sdram_ctrl.OPEN_ROW={int(args.open_row)}', f'-Ptb_psx_sdram_ctrl.MAIN4={args.main4}', f'-Ptb_psx_sdram_ctrl.IMMEDIATE={int(args.immediate)}', f'-Ptb_psx_sdram_ctrl.CHEATS={int(args.cheats)}',
              f'-Ptb_psx_sdram_ctrl.DCLK={args.dclk}',
              f'-Ptb_psx_sdram_ctrl.TAC={tac}', f'-Ptb_psx_sdram_ctrl.TOH={args.toh}', f'-Ptb_psx_sdram_ctrl.TRET={args.tret}']
    build = ['-g2012', '-o', str(work/'tb.vvp'), '-s', 'tb_psx_sdram_ctrl', *params, *(['-DHINT_PORTS'] if args.hint else []),
             *(['-DROWSEL_PORTS'] if 'ch1_adr_x' in args.ctrl.read_text() else []), *map(str, sources)]   # adr-rowsel / hint-rowsel: both candidates and the choice
    first = subprocess.run([iverilog, *build], capture_output=True, text=True)
    if first.returncode:   # a composed controller may use a wire above its declaration, which newer versions refuse unless told not to
        if 'declaration after use' not in first.stdout + first.stderr: sys.exit(first.stdout + first.stderr)
        subprocess.run([iverilog, '-gno-strict-declaration', *build], check=True, stderr=subprocess.DEVNULL)
    print('work', work)
    run = subprocess.run([vvp, '-n', str(work/'tb.vvp')] + (['+pins'] if args.pins else []), cwd=work, capture_output=True, text=True, timeout=3600)
    (work/'sim.log').write_text(run.stdout + run.stderr)
    ours, ours_summary = latencies(work/'ours.log')
    report = dict(work=str(work), ours=ours_summary, latency={})
    failed = 'ERROR' in run.stdout or not ours_summary or ours_summary.get('errors') != '0'
    # Refresh rate: one REFRESH per 780 clk3 (8192 rows / 64 ms at 101.6 MHz) after the
    # 20,480-clk power-up, with up to 8 owed plus the one in progress.
    if ours_summary and int(ours_summary['refreshes']) < (int(ours_summary['clk3']) - 20480) // 780 - 9:
        print('ERROR refresh rate: %s refreshes in %s clk3' % (ours_summary['refreshes'], ours_summary['clk3']))
        failed = True
    for line in run.stdout.splitlines():
        if line.startswith(('ERROR', 'cheat')): print(line)
    for kind in sorted(ours):
        row = dict(ours=dict(min=min(ours[kind]), mean=round(statistics.mean(ours[kind]), 2), max=max(ours[kind])))
        report['latency'][kind] = row
    (work/'report.json').write_text(json.dumps(report, indent=2)+'\n')
    print(json.dumps(report, indent=2))
    if args.expect_fail:
        if not failed: sys.exit(f'psx_sdram_ctrl control FAILED: no error outside the capture window, see {work}/sim.log')
        print('psx_sdram_ctrl control passed: misreads detected outside the capture window'); return
    if failed: sys.exit(f'psx_sdram_ctrl FAILED, see {work}/sim.log')
    if args.compare_cl2 and args.cas == 3:
        # The same traffic at CL2: CL3 costs one clk3x per read, which can
        # cross one clk1x hand-off edge (29.5 ns) but never more.
        base = subprocess.run([sys.executable, __file__, '--ops', str(args.ops), '--seed', str(args.seed), '--cas', '2',
                               '--dclk', str(args.dclk), '--tret', str(args.tret), '--toh', str(args.toh)],
                              capture_output=True, text=True, timeout=3600)
        if base.returncode: sys.exit('CL2 comparison run failed:\n' + base.stdout[-2000:])
        cl2 = json.loads((Path(re.search(r'"work": "([^"]+)"', base.stdout).group(1))/'report.json').read_text())['latency']
        growth = {}
        for kind, row in report['latency'].items():
            if kind == 'boot' or kind not in cl2: continue
            dmin = row['ours']['min'] - cl2[kind]['ours']['min']; dmean = row['ours']['mean'] - cl2[kind]['ours']['mean']
            growth[kind] = dict(min=dmin, mean=round(dmean, 2))
            # idle (min) latency may grow by one clk1x; the mean also carries
            # queueing behind other reads that each grew too
            if dmin > 1 or dmean > 1.5: sys.exit(f'{kind}: CL3 grows latency by {dmin} (min) / {dmean:.2f} (mean) clk1x vs CL2')
        print('CL3 vs CL2 latency growth (clk1x):', json.dumps(growth))
    if args.spu_first:
        # Same traffic with the default order: SPU accesses must wait less.
        base = subprocess.run([sys.executable, __file__, '--ops', str(args.ops), '--seed', str(args.seed), '--cas', str(args.cas),
                               '--dclk', str(args.dclk), '--tret', str(args.tret), '--toh', str(args.toh)]
                              + (['--open-row'] if args.open_row else []),
                              capture_output=True, text=True, timeout=3600)
        if base.returncode: sys.exit('SPU_FIRST=0 comparison run failed:\n' + base.stdout[-2000:])
        old = json.loads((Path(re.search(r'"work": "([^"]+)"', base.stdout).group(1))/'report.json').read_text())['latency']
        table = {k: dict(default=old[k]['ours'], spu_first=report['latency'][k]['ours']) for k in report['latency'] if k in old}
        print('SPU_FIRST latency (clk1x):', json.dumps(table))
        for kind in ('ch3read', 'ch3write'):
            if kind in old and report['latency'][kind]['ours']['max'] >= old[kind]['ours']['max']:
                sys.exit(f'{kind}: SPU_FIRST does not lower the worst-case latency')
    print('psx_sdram_ctrl passed:', ours_summary)


if __name__ == '__main__': main()
