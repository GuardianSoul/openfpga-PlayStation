#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Export the standalone GTE texture unit to a new directory. No other PRs required."""

import argparse
from pathlib import Path

RTL = Path(__file__).resolve().parents[1] / 'rtl/pocket/gte'


def specialize(source, scale):
    # Pocket ignores speculative output until PREPARELINE. Outside that state
    # machine, wait for an explicit first row so the new anchor is always valid.
    rows = (
        (
            """    // The reference starts warming its default first row at the end
    // of setup, even before a caller explicitly restarts the row.""",
            """    // Pulse start_row once loaded, including for the first row.
    reg row_selected;
    always @(posedge clk) begin
        if(reset || (ce && (clear || start))) row_selected<=0;
        else if(ce && loaded && start_row) row_selected<=1;
    end""",
        ),
        ('advance=ce && loaded &&', 'advance=ce && loaded && row_selected &&'),
    )
    # Both grids use identical coefficients, vertex units and intermediate widths.
    half = (
        (
            '// Eighth-dot GTE positions in the integer rasterizer.',
            '// First X and Y are in half pixels. GTE and GP0 positions retain the native units.',
        ),
        ('[9:0] first_x', '[10:0] first_x'),
        ('[8:0] first_y', '[9:0] first_y'),
        ("{2'b00,first_x,3'b0}", "{2'b00,first_x,2'b0}"),
        ("{3'b000,first_y,3'b0}", "{3'b000,first_y,2'b0}"),
        ('sending ? data[p]<<3', 'sending ? data[p]<<2'),
        ('whole-pixel x steps.', 'half-pixel x steps.'),
    )
    for old, new in rows + (half if scale == 2 else ()):
        if source.count(old) != 1:
            raise ValueError(f'Unexpected shader source near {old!r}')
        source = source.replace(old, new)
    return source


def pair_trials(source):
    """Keep the division and fallback rules. Do two trials on each enabled edge."""
    old = """        reg [27:0] a,b;
        always @(posedge clk) if (ce) begin
            a <= trial_step(qu[i],d[i],i==0);
            b <= trial_step(qv[i],d[i],i==0);"""
    new = """        // A digit pair consumes the same denominator. Only the
        // first trial of the entire quotient forces a subtraction.
        wire [27:0] mid_u=trial_step(qu[i],d[i],i==0);
        wire [27:0] mid_v=trial_step(qv[i],d[i],i==0);
        reg [27:0] a,b;
        always @(posedge clk) if (ce) begin
            a <= trial_step(mid_u,d[i],1'b0);
            b <= trial_step(mid_v,d[i],1'b0);"""
    for before, after, count in (
        ('appears at edge 8.', 'appears at edge 4.', 1),
        ('qu [0:8], qv [0:8]', 'qu [0:4], qv [0:4]', 1),
        ('d [0:7]', 'd [0:3]', 1),
        ('[7:0] active, good;', '[3:0] active, good;', 1),
        ("<= 8'b0;", "<= 4'b0;", 2),
        ('[6:0],in_valid', '[2:0],in_valid', 2),
        ('i<8;i=i+1) begin: g_bit', 'i<4;i=i+1) begin: g_pair', 1),
        (old, new, 1),
        ('if (i<7)', 'if (i<3)', 1),
        ('active[7]', 'active[3]', 1),
        ('good[7]', 'good[3]', 3),
        ('qu[8][7:0]', 'qu[4][7:0]', 1),
        ('qv[8][7:0]', 'qv[4][7:0]', 1),
    ):
        if source.count(before) != count:
            raise ValueError(f'Unexpected divider source near {before!r}')
        source = source.replace(before, after)
    return source


def export(output, scale, paired=False):
    if scale not in (1, 2):
        raise ValueError('Expected 1 or 2 samples per axis')
    shader = 'psx_vertex_shader.sv'
    ratio = 'psx_uv_ratio.sv'
    text = specialize((RTL / shader).read_text(), scale)
    divider = (RTL / ratio).read_bytes()
    if paired:
        divider = pair_trials(divider.decode()).encode()
    output.mkdir(parents=True)
    (output / shader).write_text(text)
    (output / ratio).write_bytes(divider)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument(
        '--scale', type=int, choices=(1, 2), required=True, help='samples per native pixel per axis'
    )
    parser.add_argument(
        '--paired', action='store_true', help='two division trials per clock, four fewer waits per row'
    )
    args = parser.parse_args()
    export(args.output, args.scale, args.paired)
