#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Send a registered SDRAM-ready level to the APF clock on Pocket 0.6.5."""

import argparse
from pathlib import Path
import re
import shutil


TOP = 'save-states/core_top.sv'
BEFORE = """    reg [18:0] native_init_count=19'd0;
    wire native_init_done=native_init_count==19'h74c58;
    always @(posedge clk3x)
        if (!cpu_locked) native_init_count<=19'd0;
        else if (!native_init_done) native_init_count<={native_init_count[17:0], ~^{native_init_count[18], native_init_count[5], native_init_count[1], native_init_count[0]}};
"""
AFTER = """// Compare the unique predecessor (on clk3x), then cross one registered
// bit. The ready edge stays at exactly 262144 locked clock cycles.
// Count[19] shares the existing native_init_count[*] CDC constraints.
    reg [19:0] native_init_count=20'd0;
    wire native_init_done=native_init_count[19];
    always @(posedge clk3x)
        if (!cpu_locked) native_init_count<=20'd0;
        else if (!native_init_done)
            native_init_count<={native_init_count[18:0]==19'h3a62c,
                native_init_count[17:0],
                ~^{native_init_count[18], native_init_count[5], native_init_count[1], native_init_count[0]}};
"""


def transform(text):
    if text.count(BEFORE) != 1 or text.count("assign shared_initialized=native_init_done;") != 1:
        raise ValueError("Expected the unmodified 0.6.5 SDRAM readiness counter")
    outside = text.replace(BEFORE, '').replace("assign shared_initialized=native_init_done;", '')
    if re.search(r'\bnative_init_(?:count|done)\b', outside):
        raise ValueError("Unexpected use of the SDRAM initialization counter")
    return text.replace(BEFORE, AFTER)


def prepare(source, output, jobs=None, seed=None):
    project = source / 'project'
    if source.resolve() in output.resolve().parents or output.exists():
        raise ValueError('Choose a new output outside the input project')
    if any((project / name).exists() for name in ('db', 'incremental_db', 'output_files')):
        raise ValueError('Use the uncompiled 0.6.5 release project')
    sdc = (project / 'pocket.sdc').read_text()
    if '*|native_init_count[*]' not in sdc or '*|mem_ready74[0]' not in sdc:
        raise ValueError('Unexpected source or destination constraints')
    settings = (project / 'apf_top.qsf').read_bytes().decode()
    if settings.count(f'-name SYSTEMVERILOG_FILE "{TOP}" -library work') != 1:
        raise ValueError("Expected the 0.6.5 core_top assignment")
    for option, number in [('NUM_PARALLEL_PROCESSORS', jobs), ('SEED', seed)]:
        if number is not None:
            key = f'set_global_assignment -name {option} '
            settings, n = re.subn(rf'^{key}[0-9]+$', key + str(number), settings, flags=re.MULTILINE)
            if n != 1 or number < 1:
                raise ValueError("Invalid " + option + " assignment")
    updated = transform((project / TOP).read_bytes().decode())
    shutil.copytree(source, output)
    (output / 'project' / TOP).write_bytes(updated.encode())
    if jobs is not None or seed is not None:
        (output / 'project/apf_top.qsf').write_bytes(settings.encode())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Unpacked release with project/ and repo/')
    parser.add_argument('output', type=Path, help='Destination for a new project')
    parser.add_argument('--jobs', type=int, help='Optional Quartus processor count')
    parser.add_argument('--seed', type=int, help='Optional fitter seed')
    args = parser.parse_args()
    prepare(args.source, args.output, args.jobs, args.seed)
