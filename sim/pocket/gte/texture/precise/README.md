<!-- SPDX-License-Identifier: GPL-2.0-only -->
# U/V interpolation for fine vertex positions

Use this optional unit if another renderer already supplies subpixel positions
and positive depth. It can switch between native and double resolution for
each triangle. It has no dependency on the Pocket top level, projection cache,
coverage rules or another pull request. For a smaller unit with integer
edges and three-bit fractions, see the [fixed-grid export](../README.md).

From the checkout root, run the following command with a new output directory.

```sh
python3 -B scripts/export_pocket_precise_uv.py build/uv --paired
```

Compile the three exported files together. The top is `psx_precise_uv`.
`psx_fine_planes` shares its arithmetic with `psx_vertex_shader`.
`psx_uv_ratio` performs either one or two trials per clock. Use one version
of the divider per compilation. The paired version has a different latency.
The normal Pocket build and both fixed-grid exports are unchanged.

## Inputs

| Pins | Meaning |
| --- | --- |
| `x0,y0` through `x2,y2` | Absolute projected positions. Signed 20-bit two's complement with eight fractional bits in native pixel units. Apply the draw offset first. |
| `z0,z1,z2` | Positive unsigned 16-bit camera depths, all in the same scale. Use the depth before reciprocation. Zero rejects the triangle. |
| `uv0,uv1,uv2` | Unsigned original coordinates. U in bits 7 through 0, V in bits 15 through 8. |
| `double_grid` | Low for 1024 × 512. High for 2048 × 1024. No change to the vertex units. |
| `first_x,first_y` | First covered sample of a horizontal run. Use the chosen grid's integer units. |

For example, pack −1.25 as `20'hffec0`. Multiply an unrounded projected
position by 256 and round down. Keep the same vertex order for XY, Z
and UV. At double resolution the sample at (129, 129) represents (64.5,
64.5) in native units. All inputs must fit their declared widths before
truncation. Use the renderer's affine path if the projection or depth is
missing, clipped or inconsistent with the draw command.

**Coverage must use the same projected vertices.** Every sample in a run
must lie inside or on the triangle used by the caller to determine coverage.
Supply those same positions here. If coverage uses more than eight fractional
bits, round each vertex coordinate down to Q12.8 for this unit. Use the
same sample origin in both blocks. Integer GP0
edges can extend almost a pixel beyond the projected triangle. In that
case use the fixed-grid export with its matching edges, or keep affine UV.
The 43-bit row accumulators can wrap on extrapolation. A high `use_uv`
only validates the division, and cannot detect an out-of-coverage request.

The unit chooses three to eight fractional bits independently in X and Y.
It keeps the highest precision that fits all three vertex differences in
the local accumulator and works with the centers of the resulting bins.
A triangle can still be rejected. The largest pairwise difference after
flooring to native integer positions must be below 1024 in X and 512 in Y.
Zero area at the selected precision also rejects the triangle.

The interpolation targets (U + 0.5, V + 0.5) at each vertex. It divides
the interpolated numerators by the interpolated reciprocal depth using
fixed-point arithmetic. Small denominators and out-of-range quotients
can select the affine fallback for just one sample. Quantization can
change a texel or introduce seams along a shared edge.

## Sequencing

1. Assert synchronous `reset` for at least one rising edge before use.
   Reset works with `ce` low. All other commands require `ce` high.
   `clear` cancels the current job. Hold the external controller too when
   `ce` is low. Issue only one command at a time.
2. Pulse `start` for one enabled edge while `busy` is low. Keep the
   vertex inputs and grid stable until `busy` drops. A new start discards
   any remaining samples. Once `busy` falls, use `reject` to take the
   original path for the whole triangle or `loaded` to begin sampling.
3. Pulse `start_row` with `first_x,first_y` for each run, including the
   first one. This discards the previous row even if partially consumed.
   Wait for `loaded && !hold` before sampling. With `--paired` there
   are 15 or 20 enabled edges after the row start. Without it there are
   19 or 24. The shorter case applies when both local first-sample deltas
   from vertex zero lie in the range −512 through 511.
4. While `loaded && !hold`, use `u,v` when `use_uv` is high or the
   renderer's affine coordinates otherwise. Assert `step` on the edge
   that consumes the sample in either case. Leave `step` low for
   backpressure. Once started the unit can return one pair of coordinates
   per enabled clock.
5. Supply only covered, scissored samples. The unit has no end-of-row
   signal. The caller owns coverage, run length, texture windows, reads,
   transparency, mask testing, draw order and framebuffer addressing.

## Test from source

The following commands require Python 3.10 or later, Verilator 5, make
and a C++17 compiler supporting 128-bit integers. The optional proof uses
Yosys with SystemVerilog support. Use fresh directories for each run.

```sh
python3 -B sim/pocket/gte/texture/precise/run.py --faults
python3 -B sim/pocket/gte/texture/precise/proof.py build/uv build/proof
```

The test compares the two schedules with a bit-level model and each
other. It covers all 36 pairs of fractional precisions, both windings,
constant and extreme depths, thin triangles, CE stalls, restarts, reset,
clear and fallback. It also drives samples outside the triangle to test
the interface. For samples inside the supplied triangle or a finer source
triangle, a second check uses signed, unwrapped planes and compares UVs to exact rational
interpolation at the selected bin centers. Each component must be within
one texel. This bound tests division and plane rounding. Moving a vertex
to the center of its bin can cause additional error. The proofs check
the precision choice and coordinate range. Coverage stays external.

One case uses the Q12.9 vertices (−5,−1), (3,−1) and (3,1) in raw units.
They cover (0,0) with weights (3,1,4)/8. Flooring those positions to
Q12.8 gives (−3,−1), (1,−1) and (1,0), which exclude (0,0).
The caller can still submit that sample because it used the same
finer vertices to decide coverage. Both grids return the uniform UV
(127,67) for this triangle.
