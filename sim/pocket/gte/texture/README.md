<!-- SPDX-License-Identifier: GPL-2.0-only -->
# Projected texture coordinates at 1× or 2×

If your renderer supplies projected positions with more than three
fractional bits, see the [optional Q12.8 input](precise/README.md).
That export can change grids between triangles.

Use this part on its own if your renderer already has projected positions
and a positive depth at each vertex. The two SystemVerilog files implement
triangle setup, scanline evaluation and the final U and V divisions. They
do not require the Pocket wrapper, the tag cache, a particular GTE or any
other PR. The full [experimental Pocket project](../README.md) uses 1×.

From the checkout root, export **one** grid to a fresh directory.

```sh
python3 -B scripts/export_pocket_texture.py build/uv --scale 2
```

Choose `--scale 1` for the native grid. Use the exported files for both
grids. Compile `psx_vertex_shader.sv` and
`psx_uv_ratio.sv` together. Instantiate `psx_vertex_shader`. Include only
one implementation of `psx_uv_ratio` if you also have the quad experiment.

To shorten row startup on either grid, add `--paired` to the export command.
For example, the following export uses the native grid and a four-stage
divider.

```sh
python3 -B scripts/export_pocket_texture.py build/uv4 --scale 1 --paired
```

Each stage performs two consecutive division trials on the same
denominator. The result arrives four enabled clocks sooner per row.
Throughput stays at one coordinate pair per enabled clock. The extra
combinational work per stage can limit the clock frequency. Check timing
in the receiving design. Both the default export and the full Pocket
project keep the original eight-stage divider.

## Vertex inputs

Supply the unsorted A, B, C triangle. For the usual quad split the second
triangle is C, B, D. Both grids take the **same native-space vertices**.

| Port | Value |
| --- | --- |
| `x0, y0` | A's signed 12-bit integer coordinates including drawing offset. Round down, even below zero. |
| `ex1, ey1, ex2, ey2` | Signed 13-bit differences B − A and C − A of the integer coordinates. |
| `phase0, phase1, phase2` | Six bits each, upper three for X and lower three for Y. Use the top three fractional bits of each coordinate. |
| `z0, z1, z2` | Positive unsigned 16-bit depths in a common scale, e.g. GTE SZ. Zero denotes missing data. The unit forms reciprocal weights internally. |
| `uv0, uv1, uv2` | Each word holds V in the high byte and U in the low byte, before texture windows. |

For example, −1.25 has integer part −2 and fraction code 6.
The represented position is the midpoint of a bin, at the integer plus
`(code + 0.5) / 8`. Match the rasterizer's sample origin to this convention.
At a vertex the target coordinates are `(U + 0.5, V + 0.5)`. The unit
interpolates these times reciprocal Z and divides by interpolated reciprocal
Z, keeping the integer part of each result.

Before launch, check the provenance of all vertices and the usual GP0
limits. The largest **pairwise** difference must be at most 1023 in X
and 511 in Y in native integer coordinates. Check B against C too. The
unit checks only the two supplied edges. Retain the normal clipping and
coverage tests. Use depth only where the game and renderer agree on the
projection. For missing, clipped or saturated projections use the original
texture path. The complete experiment also filters small triangles, sprites,
blended polygons and quads with a missing vertex.

## Handshake

All transfers happen on rising `clk` edges with `ce` high. A synchronous
`reset` flushes the unit even with `ce` low. A pulse on `clear` needs `ce`.
The exported files add one bit of state to hold off the walker until
the first row. The full Pocket renderer already ignores any prefetch
before its explicit `PREPARELINE` row restart.

1. With `busy` low, pulse `start` for one enabled edge. Hold phases and
   depths through setup until `busy` drops. Other vertex inputs can change
   immediately after the launch edge. A new launch discards the previous
   triangle. Wait for `loaded` or `reject`. On rejection use the affine path
   for this triangle.
2. Once loaded, pulse `start_row` for one enabled edge together with the
   absolute address of the first covered sample. Use it on the first row
   too. A `hold` while waiting for the first row is expected. Keep `step`
   low during restart. The pulse discards all earlier
   samples, including any in flight.
3. Wait for `loaded && !hold`. While warming up, keep `ce` running even if
   the consuming pipeline is waiting. When `use_uv` is high, take `u,v`.
   Otherwise take the affine result for **this sample**. Advance the affine
   reference on the same accepted samples so fallback stays aligned.
4. Pulse `step` to consume that sample and advance one position in +X.
   Leaving `step` low holds a valid result. Once primed, the unit can
   deliver one sample per enabled clock. Restart for each new span or gap.

| Grid | `first_x` | `first_y` | Native sample location | Step |
| --- | --- | --- | --- | --- |
| 1× | 0…1023 | 0…511 | (x, y) | 1 pixel |
| 2× | 0…2047 | 0…1023 | (x/2, y/2) | ½ pixel |

For example, the 2× position (641, 99) samples native (320.5, 49.5).
The even positions coincide with the original grid. Only the first
position widths, their conversion to eighths, and the X increment change.
Neither grid implements coverage, texture fetches, depth testing or storage.
Apply the texture window and the usual transparency and mask rules after
selecting the coordinates. A 2× console renderer also needs suitable
framebuffer storage, readback, texture feedback and scanout.

Even an interior sample can require affine fallback. For example, with
zero phase codes at (0, 0), (1000, 0), (0, 500) and depths 1, 65535,
65535, the normalized denominator at (998, 1) is below the cutoff of
256. The test checks this case on both grids.

For a perspective check, take the zero-phase triangle (0, 0), (256, 0),
(0, 256) with UVs (0, 0), (255, 0), (0, 255) and depths 512, 2048, 1024.
At (64, 64), affine UVs are (64, 64) and corrected UVs are (23, 46).
At (64.5, 64.5), the doubled grid returns (23, 47).

## Standalone test

Use Python 3.10+, Verilator 5 and a C++17 compiler supporting `__int128`.
No game files, BIOS, other PRs or source archives are required.

```sh
python3 -B sim/pocket/gte/texture/run.py --paired --faults
```

The test builds both exports, evaluates each dot from fixed-point planes
using wide integers, and compares the two streams at all 237,568 common
positions. It includes extrapolation as a fallback control. Some samples
lie outside the rendered triangle. It also checks all six orderings of a
maximum-span triangle, negative anchors, raw Z from 1 to 65535, row
restarts, flushes, clock enables and stalls. The four optional faults
drop the low X bit, drop the low Y bit, use the wrong step and bypass
the first-row guard. With `--paired` the test also compares every output
from the two divider variants, including all subpixel samples and affine
fallbacks. Fault injection uses the selected divider.

In these stimuli setup took 264–335 enabled clocks including launch.
Priming a row took 19 or 24 further enabled clocks after `start_row` by
default, or 15 or 20 with `--paired`.
Use the handshake for both. These counts exclude memory traffic, texture
lookups and the rest of the GPU.
