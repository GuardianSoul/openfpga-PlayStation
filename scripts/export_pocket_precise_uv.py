#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Export the standalone U/V engine for projected Q12.8 vertices on either grid."""

import argparse
from pathlib import Path

from export_pocket_texture import RTL, pair_trials, specialize


def planes(text):
    # Reuse the ordinary texture engine. The front end picks a local
    # binary point. Its normalized edges still fit the same multiplier.
    def edit(old, new):
        nonlocal text
        if text.count(old) != 1:
            raise ValueError(f"Unexpected shader source near {old!r}")
        text = text.replace(old, new)

    def region(a, b, body):
        edit(text[text.index(a) : text.index(b, text.index(a))], body)

    region(
        '// First X and Y',
        '    input wire [15:0] z0',
        '''// Fixed-width projected planes. The caller holds normalized inputs until the
// last sample. The row engine needs an explicit start_row even on its first row.
module psx_fine_planes(
    input wire clk, reset, ce, clear, start,
    input wire [14:0] x0,y0,
    input wire signed [13:0] px1,py1,px2,py2,
    input wire [2:0] xshift,
''',
    )
    edit('[10:0] first_x', '[12:0] first_x')
    edit('[9:0] first_y', '[12:0] first_y')
    region(
        '    // A 1023',
        '    // A single signed multiply',
        '''    // The caller checks all three edges in both axes before launch.
    reg [15:0] lat_uv0,lat_uv1,lat_uv2;
    always @(posedge clk) if(ce && start) begin
        lat_uv0<=uv0;
        lat_uv1<=uv1;
        lat_uv2<=uv2;
    end
''',
    )
    edit('DRAW=9,BAD=10;', 'DRAW=9,BAD=10,STRIDE=11;')
    edit('wide || !(|z0)', '!(|z0)')
    edit('(op>=5 && op<=10) || op==12);', '(op>=5 && op<=10 && op!=9) || op==12);')
    edit(
        '    wire [4:0] write_sel=',
        '''    wire stride_write=state==STRIDE && count==0;
    wire [4:0] write_sel=stride_write ? 5'd21 : ''',
    )
    edit(
        'if(state==INIT || state==STORE_XY || state==STORE)',
        'if(state==INIT || state==STORE_XY || state==STORE || stride_write)',
    )
    edit(
        '                    11: begin\n                        // Add the rounded-down',
        '''                    9: begin state<=STRIDE; count<={1'b0,xshift}; end
                    11: begin
                        // Add the rounded-down''',
    )
    edit(
        '            NORM: begin',
        '''            // Slot 1 holds one fine-unit dX. Slot 5 is the scaled
            // horizontal step. Prepare it once per plane, leaving the
            // three per-dot adders and the divider unchanged.
            STRIDE: begin
                if(count!=0) begin
                    acc<={25'd0,acc[41:0],1'b0};
                    count<=count-1'b1;
                end else state<=LOAD;
            end
            NORM: begin''',
    )
    edit('    reg signed [14:0] anchor_x,anchor_y;\n', '')
    edit(
        "    wire [14:0] start_x={2'b00,first_x,2'b0}-15'(anchor_x);",
        "    wire [14:0] start_x={first_x,2'b0}-x0;",
    )
    edit(
        "    wire [14:0] start_y={3'b000,first_y,2'b0}-15'(anchor_y);",
        "    wire [14:0] start_y={first_y,2'b0}-y0;",
    )
    region('        if(ce && start) begin anchor_x', '        if(discard) begin', '')
    edit("bits==0 ? 3'd1 : bits==1", "bits==0 ? 3'd5 : bits==1")
    edit('wire save=state==STORE_XY', 'wire save=stride_write || state==STORE_XY')
    edit("wire [2:0] target=zero ?", "wire [2:0] target=stride_write ? 3'd5 : zero ?")
    edit('    // Signed eighth-dot deltas', '    // Signed local deltas')
    edit('half-pixel x steps.', 'scaled x steps.')
    return text


def export(output, paired=False):
    shader = specialize((RTL / 'psx_vertex_shader.sv').read_text(), 2)
    derived = planes(shader)
    divider = (RTL / 'psx_uv_ratio.sv').read_text()
    if paired:
        divider = pair_trials(divider)
    front = (RTL.parent / 'precise/psx_precise_uv.sv').read_text()
    output.mkdir(parents=True)
    (output / 'psx_precise_uv.sv').write_text(front)
    (output / 'psx_fine_planes.sv').write_text(derived)
    (output / 'psx_uv_ratio.sv').write_text(divider)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument(
        '--paired', action='store_true', help='use four divider stages, two trials per clock'
    )
    args = parser.parse_args()
    export(args.output, args.paired)
