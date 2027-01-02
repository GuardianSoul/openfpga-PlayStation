#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Prove the fractional range selection and its synthesis-sized truncations."""

from pathlib import Path
import subprocess, sys, hashlib


def between(t, a, b):
    assert t.count(a) == t.count(b) == 1
    return t[t.index(a) : t.index(b)]


def replace(t, a, b):
    assert t.count(a) == 1, a
    return t.replace(a, b)


def prove(rtl, work):
    source = (rtl / 'psx_precise_uv.sv').read_text()
    core = (rtl / 'psx_fine_planes.sv').read_text()
    choice = between(source, '    wire [11:0] span', '    // The low 15 bits')
    choose = (
        '''module choose(input wire signed [19:0] hi,lo,input wire axis);
    wire [3:0] seq=axis?8:4;
'''
        + choice
        + '''
    wire signed [21:0] a={{2{hi[19]}},hi};
    wire signed [21:0] b={{2{lo[19]}},lo};
    wire signed [21:0] native=(a>>>8)-(b>>>8);
    wire signed [21:0] size=(a>>>(5-extra))-(b>>>(5-extra));
    wire signed [21:0] finer=(a>>>(4-extra))-(b>>>(4-extra));
    wire signed [21:0] bound=axis?4096:8192;
    always @* if(hi>=lo) begin
        assert((|extent[12:10])==(native>=(bound>>>3)));
        if(native<(bound>>>3))begin
            assert(extra<=5);
            assert(size>=0 && size<bound);
            if(extra<5)assert(finer>=bound);
        end
    end
endmodule
'''
    )
    norm = between(source, '    wire [2:0] drop', '    always @(posedge clk) begin')
    addr = between(source, '    wire [2:0] xshift', '    // The final Y coordinate')
    diffs = between(core, '    wire [14:0] start_x=', '    wire narrow=')
    start = (
        '''module start(input wire signed [19:0] coordinate,input wire [2:0] sx,sy,
    input wire [10:0] first_x,input wire [9:0] first_y,input wire axis,full_pixel);
    wire [3:0] seq=axis?13:9;
'''
        + norm
        + addr
        + replace(replace(diffs, '{first_x,', '{row_x,'), '{first_y,', '{row_y,')
        .replace('-x0;', '-scaled;')
        .replace('-y0;', '-scaled;')
        + '''
    wire [2:0] zoom=axis ? sy:sx;
    wire signed [22:0] signed_pos={{3{coordinate[19]}},coordinate};
    wire signed [22:0] sample_pos=axis?{13'd0,first_y}:{12'd0,first_x};
    wire signed [22:0] floor_pos=signed_pos>>>(5-zoom);
    wire signed [22:0] point=sample_pos<<(zoom+(full_pixel?3:2));
    wire signed [22:0] dist_raw=point-floor_pos;
    wire signed [14:0] actual=axis?start_y:start_x;
    always @* if(zoom<=5)begin
        assert(floor_pos[14:0]==scaled);
        if(dist_raw>=-16384 && dist_raw<16384)assert(dist_raw=={{8{actual[14]}},actual});
        assert((axis?yshift:xshift)==zoom+full_pixel);
    end
endmodule
'''
    )
    work.mkdir()
    (work / 'rtl.sha256').write_text(
        ''.join(
            hashlib.sha256(p.read_bytes()).hexdigest() + '  ' + p.name + '\n'
            for p in sorted(rtl.glob('*.sv'))
        )
    )
    jobs = [
        ('choose', 'choose', choose, True),
        ('start', 'start', start, True),
        ('prefix', 'choose', replace(choose, 'hi[7:3]<lo[7:3]', 'hi[7:3]<=lo[7:3]'), False),
        ('span', 'choose', replace(choose, 'hi[7:0]<lo[7:0]', "1'b0"), False),
        ('axis', 'choose', replace(choose, "seq==8 ? {span,1'b0}", "seq==8 ? {1'b0,span}"), False),
        ('scale', 'start', replace(start, 'sx+{2\'b0,full_pixel}', 'sx'), False),
        ('first', 'start', replace(start, "{row_y,2'b0}", "{row_y[11:0],3'b0}"), False),
        ('floor', 'start', replace(start, 'coordinate >> drop', 'coordinate >> (drop+1)'), False),
    ]
    for name, top, t, correct in jobs:
        p = work / (name + '.sv')
        p.write_text(t)
        cmd = (
            'read_verilog -formal -sv '
            + p.name
            + '; prep -top '
            + top
            + '; chformal -lower; sat -prove-asserts -show-inputs'
        )
        result = subprocess.run(
            ['yosys', '-p', cmd], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=work
        )
        (work / (name + '.log')).write_text(result.stdout)
        token = 'no model found: SUCCESS!' if correct else 'model found: FAIL!'
        if result.returncode or token not in result.stdout:
            raise RuntimeError(name + '\n' + result.stdout[-800:])
        print('PASS', name, 'proved' if correct else 'counterexample found')


if __name__ == '__main__':
    assert __debug__
    prove(*map(Path, sys.argv[1:]))
