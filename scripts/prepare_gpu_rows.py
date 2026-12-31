#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Fix polygon timeout cleanup in a copy of a 0.6.5 project and optionally pipeline row products."""

import argparse
from hashlib import sha256
from pathlib import Path
import re
import shutil

POLY = 'gpu-recip/gpu_poly.vhd'
GPU = 'save-states/gpu.vhd'
KNOWN = {
    'df6a157a3aea6bf0e96d178be946b67c33a6fa6248f988b4952a1e175a9b3be9',  # release
    '58ef7a9b7ee46199756dfe608930d6713fd3f394a79c923fdd31d28c4122a688',  # polygon options
    'ea84a7e68f62256f0e2ae71ed4597e44307ce97d02dbc6b188ef17914ee790e0',  # GTE
}


def protect(text):
    if sha256(text.encode()).hexdigest() not in KNOWN:
        raise ValueError('Unknown polygon revision or watchdog patch already applied')
    end = '            end case;\n         \n         end if;\n         \n      end if;\n   end process;\n\n\nend architecture;'
    if text.count(end) != 1:
        raise ValueError('Unexpected polygon controller')
    # No change to input handshakes, in-flight VRAM requests, the LFSR,
    # the extension policy or any of the shared line states.
    return text.replace(
        end,
        '''            end case;

            -- done and error above terminate the polygon. A simultaneous
            -- state transition must not keep it running, emit another pixel
            -- or leave an unissued early request armed for the next command.
            -- An accepted read still drains through requestVRAMDone.
            if (wdSat = '1' and state /= IDLE and isLine = '0') then
               state <= IDLE;
               earlyRd <= '0';
               dreqHold <= '0';
               pipeline_new <= '0';
            end if;
         end if;
      end if;
   end process;
end architecture;''',
    )


def edit(s, old, new):
    if s.count(old) != 1:
        raise ValueError(old)
    return s.replace(old, new)


def raster(s):
    decl = "   signal lineMulStep         : integer range 0 to 9 := 0;"
    s = edit(
        s,
        decl,
        decl
        + """
   signal lineProduct         : integer range 0 to 9 := 0;
   signal lineRow, lineLast, lineIssue : std_logic;""",
    )
    s = edit(
        s,
        """   mbS(1) <= al_b(state = CALCLINE);
   mbS(0) <= al_b(lineMulStep mod 2 = 1) when state = CALCLINE else""",
        """   -- The multiplier's registered operands are independent of the five
   -- accumulators. In Turbo, send the next operand pair while the previous
   -- product is added. lineProduct tags the pair in the input registers.
   lineRow   <= al_b(state = CALCLINE or state = CALCLINEADD);
   lineLast  <= al_b(lineProduct = 9 or (lineProduct = 5 and rec_texture = '0'));
   lineIssue <= al_b(state = CALCLINE or (state = CALCLINEADD and clipFast = '1' and lineLast = '0'));
   mbS(1) <= lineRow;
   mbS(0) <= al_b(lineMulStep mod 2 = 1) when lineRow = '1' else""",
    )
    s = edit(
        s,
        'gradientIndex <= lineMulStep when state = CALCLINE else',
        "gradientIndex <= lineMulStep when lineRow = '1' else",
    )
    s = edit(
        s,
        '(state = CALCTEXTURE4 and mulStep <= 3) or state = CALCLINE);',
        "(state = CALCTEXTURE4 and mulStep <= 3) or lineIssue = '1');",
    )
    s = edit(s, "if (lineMulStep / 2 = i) then wkEn(i)", "if (lineProduct / 2 = i) then wkEn(i)")
    start = s.index("               when CALCLINE =>")
    end = s.index("                when REQUESTFIRST =>", start)
    return (
        s[:start]
        + """               when CALCLINE =>
                  lineProduct <= lineMulStep;
                  if lineMulStep < 9 then lineMulStep <= lineMulStep + 1; end if;
                  state <= CALCLINEADD;

               when CALCLINEADD =>
                  if lineLast = '1' then
                     state <= lineNextState;
                  elsif clipFast = '1' then
                     lineProduct <= lineMulStep;
                     if lineMulStep < 9 then lineMulStep <= lineMulStep + 1; end if;
                     state <= CALCLINEADD;
                  else
                     state <= CALCLINE;
                  end if;

"""
        + s[end:]
    )


def transform(poly, gpu, pipeline):
    poly = protect(poly)
    if not pipeline:
        return poly, gpu
    link = '   igpu_poly : entity work.gpu_poly\n   port map\n   (\n'
    if 'signal clipFast ' in poly:
        # The polygon options patch already latches this pin in IDLE.
        if (
            'if (state = IDLE) then clipFast <= not paceOn; end if;' not in poly
            or link + '      paceOn               => paceOn,' not in gpu
        ):
            raise ValueError('Missing polygon pacing signal')
    else:
        pin = '      REPRODUCIBLEGPUTIMING: in  std_logic;'
        poly = edit(poly, pin, "      paceOn               : in std_logic := '1';\n" + pin)
        sel = '   signal lineMulStep         : integer range 0 to 9 := 0;'
        poly = edit(poly, sel, "   signal clipFast            : std_logic := '0';\n" + sel)
        anchor = '   -- the multiplier\'s coordinate'
        poly = edit(
            poly,
            anchor,
            """   -- Keep a menu change from altering the issue rate halfway through a draw.
   process (clk2x) begin
      if rising_edge(clk2x) then
         if (state = IDLE) then clipFast <= not paceOn; end if;
      end if;
   end process;
"""
            + anchor,
        )
        if 'paceOn               : in  std_logic' not in gpu:
            raise ValueError('Missing parent pacing signal')
        gpu = edit(gpu, link, link + '      paceOn               => paceOn,\n')
    return raster(poly), gpu


def prepare(source, output, pipeline=False, seed=None, jobs=None):
    if source.resolve() in output.resolve().parents or output.exists():
        raise ValueError('Choose a new output outside the source tree')
    project = source / 'project'
    if any((project / folder).exists() for folder in ('db', 'incremental_db', 'output_files')):
        raise ValueError('Use a clean project before compilation')
    settings = (project / 'apf_top.qsf').read_bytes().decode()
    for filename in (GPU, POLY):
        if settings.count(f'-name VHDL_FILE "{filename}" -library work') != 1:
            raise ValueError('Expected the 0.6.5 assignments')
    for name, value in (('SEED', seed), ('NUM_PARALLEL_PROCESSORS', jobs)):
        if value is None:
            continue
        prefix = f'set_global_assignment -name {name} '
        settings, n = re.subn(rf'^{prefix}\d+$', f'{prefix}{value}', settings, flags=re.MULTILINE)
        if n != 1 or value < 1:
            raise ValueError(f'Invalid {name} assignment')
    poly, gpu = transform(
        (project / POLY).read_bytes().decode(), (project / GPU).read_bytes().decode(), pipeline
    )
    shutil.copytree(source, output)
    for name, data in ((GPU, gpu), (POLY, poly), ('apf_top.qsf', settings)):
        path = output / 'project' / name
        if path.read_bytes() != data.encode():
            path.write_bytes(data.encode())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Extracted source archive with project/ and repo/')
    parser.add_argument('output', type=Path, help='New directory')
    parser.add_argument(
        '--pipeline', action='store_true', help='Overlap successive row products only in Turbo Mode'
    )
    parser.add_argument('--seed', type=int, help='Optional Quartus fitter seed')
    parser.add_argument('--jobs', type=int, help='Optional Quartus processor count')
    args = parser.parse_args()
    prepare(args.source, args.output, args.pipeline, args.seed, args.jobs)
