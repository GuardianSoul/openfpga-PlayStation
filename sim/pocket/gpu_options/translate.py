#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Translate the GPU from a prepared project without editing the release tree."""

import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import sys
from collections import defaultdict


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def hardware(s):
    lines = []
    depth = 0
    for line in s.splitlines(keepends=True):
        if re.search(r'--\s*synthesis\s+translate_off', line, re.I):
            depth += 1
        elif re.search(r'--\s*synthesis\s+translate_on', line, re.I):
            depth -= 1
        elif not depth:
            lines.append(line)
    assert not depth
    return ''.join(lines)


def once(s, a, b):
    assert s.count(a) == 1, (s.count(a), a)
    return s.replace(a, b)


def entity(name, body):
    return f'''library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity {name} is
{body}
end entity;
architecture opaque of {name} is begin end;
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('prepared', type=Path)
    parser.add_argument('repo', type=Path, help='checkout or source containing sim/reference and scripts')
    parser.add_argument('work', type=Path)
    a = parser.parse_args()
    root = a.prepared.resolve() / 'project'
    repo = a.repo.resolve()
    out = a.work.resolve()
    out.mkdir(parents=True, exist_ok=True)
    sys.path.insert(0, str(repo / 'scripts'))
    from ghdl_verilog import normalize_generated_verilog

    vhdl = re.findall(r' -name VHDL_FILE "([^"]+)" -library (\w+)', (root / 'apf_top.qsf').read_text())
    special = ['dpram', 'dpram_dif', 'pocket_dpram_sdp']
    # Only analyze the GPU and its dependencies, in QSF order.
    deps = {
        'dpram',
        'SyncFifo',
        'SyncFifoFallThrough',
        'pGPU',
        'justifier_sensor',
        'gpu',
        'pocket_dpram_sdp',
    }
    vhdl = [
        (f, lib) for f, lib in vhdl if Path(f).stem.startswith(('gpu_', 'psx_gpu_')) or Path(f).stem in deps
    ]
    interface = {}
    units = []
    manifest = {}
    shim = repo / 'sim/reference/altera_mf_altsyncram_model.vhd'
    body = shim.read_text().split('end package;')[0] + 'end package;\n'
    body = body.replace('init_file : string', 'init_file, rdcontrol_reg_b : string').replace(
        'maximum_depth : natural', 'byte_size, maximum_depth : natural'
    )
    body = body.replace(
        '         q_a       :',
        '''         byteena_a : in std_logic_vector(width_byteena_a-1 downto 0) := (others=>'1');
         byteena_b : in std_logic_vector(width_byteena_b-1 downto 0) := (others=>'1');
         rden_a : in std_logic := '1';
         rden_b : in std_logic := '1';
         q_a       :''',
    )
    body += entity('altsyncram', body.split('component altsyncram')[1].split('end component')[0])
    (out / 'sim_package.vhd').write_text(body)
    for f, lib in vhdl:
        path = root / f
        name = path.stem
        manifest[f] = digest(path)
        text = hardware(path.read_text())
        if name in special:
            for match in re.finditer(
                r'(?is)^\s*entity\s+(\w+)\s+is\s+(.*?)^\s*end(?:\s+\w+)?\s*;', text, re.M
            ):
                n, body = match.groups()
                interface[n] = entity(n, body)
            continue
        if name == 'gpu_videoout':
            for expr in [
                'to_integer(videoout_request_clkvid.lineDisp)',
                'to_integer(Gun1Y_screen)',
                'to_integer(Gun2Y_screen)',
            ]:
                text = text.replace(expr, "integer'(" + expr + ")")
            text = re.sub(
                r'(i_pixel_out_x\s*=> )videoout_request_clkvid.xpos,',
                r"\1integer'(videoout_request_clkvid.xpos),",
                text,
            )
        if name == 'gpu_poly':
            # Preserve all divider fields. GHDL needs a single driver per record.
            defaults = []
            for i in range(1, 7):
                text, replaced = re.subn(
                    rf'      div{i}\s*: inout div_type;',
                    f'      div{i}_in : in div_type;\n      div{i}_out : out div_type;',
                    text,
                )
                assert replaced == 1
                for field in ('start', 'dividend', 'divisor'):
                    text = text.replace(f'div{i}.{field}', f'div{i}_out.{field}')
                for field in ('done', 'quotient', 'remainder'):
                    text = text.replace(f'div{i}.{field}', f'div{i}_in.{field}')
                defaults.append(
                    f"   div{i}_out.done <= '0'; div{i}_out.quotient <= (others=>'0'); div{i}_out.remainder <= (others=>'0');"
                )
            text = once(text, '\nbegin\n', '\nbegin\n' + '\n'.join(defaults) + '\n')
            text = text.replace('x"100000000"', 'signed\'(\x22000000000\x22 & x"100000000")')
        if name == 'gpu':
            marker = '   type t_div_array is array(0 to 5) of div_type;'
            text = once(text, marker, marker + '\n   signal poly_div_out : t_div_array;')
            for i in range(1, 7):
                text, n = re.subn(
                    rf'      div{i}\s*=> poly_div\({i - 1}\),',
                    f'      div{i}_in => poly_div({i - 1}),\n      div{i}_out => poly_div_out({i - 1}),',
                    text,
                )
                assert n == 1
            for field in ('start', 'dividend', 'divisor'):
                marker = f'      div_array(i).{field}'
                text = once(
                    text, marker, f'      poly_div(i).{field} <= poly_div_out(i).{field};\n' + marker
                )

        def bind(m):
            name, body = m.groups()
            interface.setdefault(name, entity(name, body))
            return m[0] + f'\n   for all : {name} use entity simip.{name};'

        text = re.sub(r'(?i)\bcomponent (psx_\w+)\s+is([\s\S]*?)end component;', bind, text)
        text = re.sub(r'(?i)entity (?:work|mem)\.(' + '|'.join(special) + r')\b', r'entity simip.\1', text)
        if 'simip.' in text:
            text = re.sub(r'(?im)^(architecture\s+\w+\s+of\s+\w+\s+is)', r'library simip;\n\1', text)
        units.append((lib, path.name, text))
    assert set(special) <= set(interface), set(special) - set(interface)
    (out / 'sim_ip.vhd').write_text(''.join(interface.values()))
    opts = ['--std=08', '-frelaxed']

    def run(*cmd, stdout=None):
        subprocess.run(cmd, cwd=out, stdout=stdout, check=True)

    for db in out.glob('*-obj08.cf'):
        db.unlink()
    run('ghdl', '-a', *opts, '--work=altera_mf', 'sim_package.vhd')
    run('ghdl', '-a', *opts, '--work=simip', 'sim_ip.vhd')
    files = defaultdict(list)
    for lib, name, text in units:
        dest = out / lib / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(text)
        files[lib].append(str(dest))
    for lib in ('mem', 'work'):
        run('ghdl', '-a', *opts, '--work=' + lib, *files[lib])
    print('PASS analysis', len(units), 'sources', len(interface), 'simulation bindings', flush=True)
    path = out / 'gpu.v'
    with path.open('w') as fp:
        run(
            'ghdl',
            '--synth',
            *opts,
            '--vendor-library=simip',
            '--vendor-library=altera_mf',
            '--out=verilog',
            'gpu',
            stdout=fp,
        )
    report = normalize_generated_verilog(path)
    print(
        'PASS conversion',
        path.stat().st_size,
        'bytes,',
        report['signed_shift_operator_fixes'],
        'signed right shift adjustments',
    )
    assert all(digest(root / f) == v for f, v in manifest.items())
    (out / 'vhdl.sha256').write_text(''.join(f'{v}  {f}\n' for f, v in manifest.items()))


if __name__ == '__main__':
    main()
