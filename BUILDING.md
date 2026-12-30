# Building

## Tools

- Quartus Prime Lite 25.1 with Cyclone V device support
- Python 3.10 or newer, with Pillow for the release images
- For tests: Icarus Verilog 12, GHDL and Verilator

`scripts/setup_iverilog.sh` and `scripts/setup_ghdl.py` can install pinned
Icarus Verilog and GHDL builds under `build/tools/`.

## Get the source

```bash
git clone --recurse-submodules https://github.com/GuardianSoul/openfpga-PlayStation.git
```

For an existing checkout, run `git submodule update --init --recursive`.
The upstream cores under `references/` are pinned submodules. The build
copies and patches some of their files under `build/`; it does not change
the submodules.

## Test

```bash
make test
```

This runs the Python checks and the RTL simulations. No BIOS or game image
is needed.

## Rebuild a release

Every release comes with `GuardianSoul.PlayStation_<version>_<date>_source.tar.gz`: the exact
Quartus project its bitstream was built from, with all its sources. Open
`project/apf_top.qpf` in Quartus Prime Lite 25.1 and compile. The fitter
seed is already set in `apf_top.qsf`.

## Make a release

The scripts in `scripts/` generate the Quartus project (`prepare_full_pocket.py`,
then `prepare_pocket_early.py`), and `package_pocket_early.py` packages a fitted
build. A fitted and packaged build then becomes a release with:

```bash
make release RC_PROJECT=<fitted project> RC_PACKAGE=<package folder> VERSION=0.1.0
```

This checks timing, then writes `build/release/package/GuardianSoul.PlayStation_<version>_<date>.zip`
and `build/release/source/GuardianSoul.PlayStation_<version>_<date>_source.tar.gz`. The timing
check passes only when every path within one clock meets timing. A miss
between two clocks needs an entry in `support/release_timing_waivers.json`
that says why it is safe.

Generating the Quartus project takes several `prepare_*.py` runs with many
options, and is not yet a single command from a fresh checkout. To rebuild a
released core exactly, use its source archive (see above).

## Optional GPU project for v0.6.5

Extract the [v0.6.5](https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5)
source archive to `source/` (containing `project/` and `repo/`) and the SD
package to `stock/`. From this checkout use a fresh output directory.

```bash
python3 -B scripts/prepare_pocket_gpu_options.py source build/gpu \
    --interact stock/Cores/GuardianSoul.PlayStation/interact.json \
    --extra-hold --perspective
sim/pocket/gpu_options/run.sh build/gpu
sim/pocket/gpu_options/run_format.sh build/gpu source/project
```

The first test compares the scaler, checks the optional projective mapper
against a floating-point reference and sends synthetic GP0 and GP1 packets
to the prepared GPU. It models RAM, DSP operations and texture reads. The
second test compares the display output and format tags with stock.
Use Icarus 12, GHDL 6, Verilator 5 and a C++17 compiler. No BIOS or disc
image is required.

Compile `build/gpu/project/apf_top.qpf` with Quartus. Pair the bitstream
with `build/gpu/interact.json`. The default is seed 5 with one worker.
`--extra-hold` adds 80 ps to the CPU hold requirements on all nine related
clock pairs. The router targets an additional 80 ps to reduce small
post-route misses. Both targets add to the device uncertainty. Check full timing
and run `quartus_sta -t /absolute/path/to/scripts/audit_pocket_gpu_options.tcl`
from `project/` in a copy of the routed build for the control crossings.

### Picture settings

ID 60 at `0x50000050` retains **Off** (0) and **Original** (1, default).
**Smooth** (3) keeps GPU dithering and averages neighboring output samples
when each RGB555 channel differs by at most one step. It bypasses 24-bit
display, high-resolution interlaced fields, blanking and overlays.
Smoothing can soften fine details and leaves VRAM unchanged.

`--perspective` includes an experimental mapper and adds **+ Quad perspective**
to each of those choices (4, 5, 7). Try **Original + Quad perspective**
on a large tiled floor. The mapper derives a single projective UV transform
for both triangles of eligible screen-space quads with rectangular UVs.
It assumes a planar parallelogram and uses fixed-point arithmetic. Triangles,
small or irregular quads and failed geometry checks keep affine mapping.
The setting is sampled on the last UV write. Screen coordinates, coverage
and draw order stay unchanged. No subpixel positions or shared scene
depth are recovered. Nonplanar surfaces and UI can match the heuristic.
Switch back to **Original** for popping, stretching or slower rendering.
Omit `--perspective` to exclude the mapper and its menu choices from the fit.

Setup checks the texture spans first. A synchronous ROM and a dual-port
scratch RAM feed a single integer adder. Fetch and operand reads overlap
execution, pausing for multiply, reciprocal and data dependencies. Accepted
quads take 899 enabled setup clocks. Rows need 19 clocks to prime the
divider, then it can supply a coordinate pair per clock. This work can
outweigh the benefit of skipping clipped pixels.

### Polygon engine

Both builds skip invisible scanline work in Turbo mode, retaining the
destination read origin for masked or blended draws. A textured polygon
can extend its 1,048,575-clock timeout only if a textured pixel was issued
in that interval, up to four intervals total. The fast-forward mark shares
repeated lookup words to reduce logic use.

GPU reset drops pending polygon strobes, stale pipeline validity and
unfinished palette requests, including a wrapped read at the right edge
of VRAM. A texture cache sweep already in progress must finish before
the GPU reuses the oldest tag generation. A [command-buffer reset](https://psx-spx.consoledev.net/graphicsprocessingunitgpu/#gp101h-reset-command-buffer)
invalidates the palette and lets pixels already in flight drain once.
The packet tests check burst lengths, changed palette formats and pixel
counts on retry. They also interrupt cache sweeps at several offsets
after 255 cache clears and require the next textured draw to refetch.

## Repository layout

| Path | Contents |
| --- | --- |
| `rtl/` | Pocket platform, memory, audio and adapter logic written for this core |
| `scripts/` | Project generators, patch scripts, simulation and packaging tools |
| `sim/` | Testbenches and behavioral models |
| `tests/` | Python unit tests |
| `docs/` | The SD card helper page (served with GitHub Pages from `main`, folder `/docs`) |
| `support/` | APF data-slot and source descriptions |
| `references/` | Pinned upstream projects (submodules) |
| `licenses/` | License texts for project and third-party code |

## Contributing

Pull requests and issues are welcome. Keep upstream files unmodified under
`references/`; changes to upstream logic belong in a `scripts/prepare_*.py`
patch with a simulation check. New files should carry an SPDX license line.
