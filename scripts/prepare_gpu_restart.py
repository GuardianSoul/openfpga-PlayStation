#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Cancel stale GPU divider completions in a copy of the 0.6.5 release project."""

import argparse
import hashlib
from pathlib import Path
import re
import shutil

# The archive embeds a GPU-specific sign/magnitude divider inside gpu.vhd.
# Leave the shared source template and the CPU divider unchanged.
GPU = 'save-states/gpu.vhd'
LANE_SHA256 = '7c54360fb881b9e9bb6519efde2610d9037d57fabc6111bdcc32c646b17aaed3'


def guard(text):
    start = 'entity gpu_lane_divider is'
    end = 'end architecture;'
    if text.count(start) != 1:
        raise ValueError('Expected one packed GPU divider')
    i = text.index(start)
    j = text.index(end, i) + len(end)
    lane = text[i:j]
    if hashlib.sha256(lane.encode()).hexdigest() != LANE_SHA256:
        raise ValueError('Unrecognized or already patched GPU divider')
    lane = lane.replace("signal done_q : std_logic := '0';",
                        "signal done_q, done_reg : std_logic := '0';")
    lane = lane.replace('''         done <= done_q;
      end if;
   end process;''', '''         -- An abort can leave the previous division in flight. Cancel
         -- completions in both stages when the next division starts.
         done_reg <= done_q and not start;
      end if;
   end process;
   done <= done_reg and not start;''')
    return text[:i] + lane + text[j:]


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
    updated = guard((project / GPU).read_bytes().decode())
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
