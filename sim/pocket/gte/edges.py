# SPDX-License-Identifier: GPL-2.0-only
"""Independent integer half-space reference for psx_phase_rows."""

from itertools import permutations
from pathlib import Path
from random import Random
import subprocess


def rows(vertices):
    # Inputs are in eighths. Move right and down by 1/16 pixel for ties.
    a, b, c = [(2 * x + 1, 2 * y + 1) for x, y in vertices]
    det = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if det == 0:
        return
    if det < 0:
        b, c = c, b
    # Intersect the three half-spaces with each integer row. No sorting,
    # slope division or reuse of the previous intersection.
    for r in range(512):
        first, limit = 0, 1024
        for (x, y), (u, v) in ((a, b), (b, c), (c, a)):
            dx, dy = u - x, v - y
            k = dx * (16 * r - y) + dy * x
            # k - 16*dy*column is nonnegative on a left edge and
            # strictly positive on a right edge. A horizontal tie is impossible.
            if dy < 0:
                first = max(first, -(k // (-16 * dy)))
            elif dy > 0:
                limit = min(limit, 1 + (k - 1) // (16 * dy))
            elif k < 0:
                break
        else:
            if first < limit:
                yield r, first, limit


def triangles():
    for points in [
        ((0, 0), (64, 0), (64, 64)),
        ((0, 0), (64, 64), (0, 64)),
        ((-2, -2), (204, 3), (23, 211)),
        ((13, 40), (5, 40), (8, 40)),
        ((8195, 4097), (8191, 4095), (8183, 4094)),
        ((-8191, -2047), (0, 0), (0, 2047)),
        ((0, 4095), (8191, 0), (8191, 4095)),
        ((-4000, 2347), (670, -1481), (2854, 6)),
        ((8191, 1), (16375, 9), (8191, 17)),
        ((-4096, 0), (-2048, 2048), (0, 4095)),
    ]:
        yield from permutations(points)
    rng = Random(13394)
    for i in range(224):
        left, top = rng.randrange(-750, 1070), rng.randrange(-400, 540)
        w, h = (64, 48) if i % 2 else (1024, 512)
        yield [(8 * left + rng.randrange(8 * w), 8 * top + rng.randrange(8 * h)) for _ in range(3)]


def check_edges(project, work, faults):
    count = spans = dots = 0
    with (work / 'vectors.txt').open('w') as out:
        for points in triangles():
            expected = list(rows(points))
            print(*[q for pair in points for q in pair], len(expected), file=out)
            count += 1
            spans += len(expected)
            for r, x, end in expected:
                dots += end - x
                print(r, x, end, file=out)
    bench = Path(__file__).with_name('edges.sv')
    original = project / 'psx_vertex_sampler.sv'
    for change in [None] + (['~{dx[13],dx}', 'else if(start) begin'] if faults else []):
        source = original
        if change is not None:
            text = source.read_text()
            new = "15'd0" if change.startswith('~') else 'else if(start && !valid) begin'
            if text.count(change) != 1:
                raise ValueError(change)
            source = work / 'broken.sv'
            source.write_text(text.replace(change, new))
        subprocess.run(
            ['iverilog', '-g2012', '-s', 'edges', '-o', 'edges', source, bench], cwd=work, check=True
        )
        p = subprocess.run(['vvp', 'edges'], cwd=work, text=True, capture_output=True, timeout=180)
        if change is None:
            if p.returncode or f'PASS {count} triangles {spans} rows {dots} dots' not in p.stdout:
                raise RuntimeError(p.stdout + p.stderr)
            print(p.stdout, end='', flush=True)
        elif not p.returncode or 'wrong span' not in p.stdout:
            raise RuntimeError(f'Unexpected mutation outcome for {change}\n' + p.stdout + p.stderr)
    if faults:
        print('PASS rejected wrong tie bias and ignored restart during backpressure')
