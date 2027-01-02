<!-- SPDX-License-Identifier: GPL-2.0-only -->
# Experimental GTE texture mapping for Pocket

This is a separate 0.6.5 test project. It replaces the optional quad estimator
with a perspective calculation that also works on individual triangles. It can
use fractional vertex positions for the triangle edges. The regular build is
unchanged.

**Already have projected vertices?** The [standalone texture unit](texture/README.md)
accepts native or doubled sample positions. It needs only two RTL files and
has its own Verilator test. You can use it without building the core below.

**Use a separate core identity for hardware testing.** This design omits save
states, sleep, fast-forward and the Analogizer/SNAC interface to make room.
Keep the cartridge slot empty. Turbo, the emulated memory card and four Dock
controllers remain. Do not use the regular core's sleep or link-port metadata
with the experimental bitstream. The generator produces Quartus sources and
`interact.json` only. It does not install files or produce a release.

## How to build and test

Use Python 3.10 or newer, Icarus Verilog 12 and GHDL 6. The simulations need
no game or BIOS. For a complete build use Quartus Prime Lite 25.1 with
Cyclone V support.

Unpack the [0.6.5 source archive and SD package](https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5)
to `source` (containing `project` and `repo`) and `stock` (containing `Cores`).
Run the commands in this checkout with fresh output directories.

The input is the combined project from [Dock multitap](https://github.com/GuardianSoul/openfpga-PlayStation/pull/43),
[GPU options](https://github.com/GuardianSoul/openfpga-PlayStation/pull/44)
and [GPU divider restart](https://github.com/GuardianSoul/openfpga-PlayStation/pull/45).
This lets the experimental target reuse the pad, filter, reset and clipping
logic without keeping its own copies. In a combined checkout use `tap=.`,
`video=.` and `restart=.`. For separate checkouts the following commands
select the tested revisions of the three prerequisites.

```bash
tap=../psx-test-tap
video=../psx-test-video
restart=../psx-test-restart
git fetch https://github.com/GuardianSoul/openfpga-PlayStation.git \
    refs/pull/43/head refs/pull/44/head refs/pull/45/head
git worktree add --detach "$tap" c97e11da88bf38c3297c91b6abdaf3d48a926686
git worktree add --detach "$video" b83448e02daca0d6807b1d9a5708fc9312046791
git worktree add --detach "$restart" 446d9bd7bdfa9999dab88ccd612b3c5ec30c2fdd
```

First generate the three inputs in order. The seed and worker count in the
first command preserve the release project settings for the GPU step.

```bash
python3 -B "$tap/scripts/prepare_pocket_multitap.py" source build/tap \
    --interact stock/Cores/GuardianSoul.PlayStation/interact.json --seed 3 --jobs 8
python3 -B "$video/scripts/prepare_pocket_gpu_options.py" build/tap build/video \
    --interact build/tap/interact.json --seed 5 --jobs 1 --extra-hold --perspective
python3 -B "$restart/scripts/prepare_gpu_restart.py" build/video build/combined
python3 -B scripts/prepare_pocket_gte.py build/combined build/gte

python3 -B tests/test_prepare_pocket_gte.py
python3 -B sim/pocket/gte/run.py build/gte --faults
python3 -B "$restart/scripts/run_gpu_restart.py" build/gte
python3 -B sim/pocket/gte/pads.py build/combined build/gte --tap "$tap"
python3 -B sim/pocket/gte/pads.py build/combined build/gte --tap "$tap" --card-switch
```

The generator checks all 198 project and repository inputs it uses and the
combined menu before applying the changes. It drops the now unused
`psx_perspective.sv`. The output check covers all 202 project and repository
files, including the four new modules. Fingerprints pin this test project to
the measured sources. Recheck any intentional hardware change with the same
tests and a new fit before updating them.

The optional [registered SDRAM-ready change](https://github.com/GuardianSoul/openfpga-PlayStation/pull/50)
can be applied before or after GTE preparation. Each input is pinned to the
output with its matching startup circuit. To use it after the steps above,
run `python3 -B scripts/prepare_pocket_ready.py build/gte build/registered`
in a combined checkout. Use the new project for subsequent steps. If using
the optional GPU row pipeline or writer reset, apply those after GTE
preparation. The fit figures here refer to the original startup circuit.

The tests exercise the projection FIFO and the actual adapter read stage
over every input depth, including saturation, missing depth and clipped
coordinates. They check 1,548 primitives, both halves of quads, clock
enables, clears and fallback. A narrow triangle must produce the expected
interior texture address in all six vertex orders at each of 26 row restart
points. A separate test intersects each pixel row with the triangle's three
half-spaces using integer arithmetic. It checks the emitted spans, including
a shared diagonal, clipping at all four sides, reversed winding, stalls and
an interrupted draw. The fault tests swap position fractions, retain invalid
fractions, ignore a read enable, change the edge bias and drop a restart.
The pad regression checks the complete alternate menu and the unchanged
controller entry before running the existing RTL tests.

For a fit use `build/gte/project/apf_top.qpf`. Run all four stages from the
project directory and check the final timing report in addition to the
targeted constraints.

```bash
audit="$PWD/scripts/audit_pocket_gte.tcl"
(
    set -e
    cd build/gte/project
    for part in map fit asm; do
        "quartus_$part" --read_settings_files=on --write_settings_files=off apf_top -c apf_top
    done
    quartus_sta apf_top -c apf_top
    quartus_sta -t "$audit"
)
```

At seed 5 the routed project used 18,166 of 18,480 ALMs, all 308 M10Ks
and all 66 DSP blocks. Minimum setup and hold slack were +0.102 and
+0.043 ns. The targeted check covered 19 register groups in both
directions, setup and hold at four corners, for 304 checks. Those margins
are small. This has been simulated and timed. Pocket and Dock testing is
still needed.

## Runtime behavior

The menu combines dithering and geometry in the existing register at
`0x50000050`. The low bits retain the previous dither and filter values.

| Choices | Payloads | Geometry |
| --- | --- | --- |
| Off, Original, Smooth | 0, 1, 3 | Original |
| + GTE textures | 4, 5, 7 | Perspective texture coordinates with the regular outline |
| + GTE + edges | 12, 13, 15 | Perspective and one-eighth-pixel vertex positions |

`Original` remains the default. The edge option moves the boundary on the
native pixel grid. No mode changes output resolution or introduces a depth
buffer. Draw order, mask and blending rules remain in force.

1. The projection FIFO observes GTE screen positions before truncation.
   A valid tag has three fractional bits per axis and a ten-bit depth code.
   Zero depth code means untracked. Clipping, divide saturation and unrelated
   register writes can invalidate the record.
2. The CPU paths follow selected copies, aligned stores, scratchpad and
   memory traffic. A 4,096-entry table stores tags alongside main-memory
   traffic. Neighboring words share an entry. Lookups check the address
   before passing a tag into DMA. A miss loses the enhancement.
3. All vertices must qualify before an opaque textured primitive can use
   the new path. The setup constructs fixed-point planes for reciprocal
   depth and the two texture coordinates divided by depth. The sampler
   divides at each dot, using the regular affine result when the calculation
   is unsafe. With edges enabled a second row walker evaluates the original
   positions plus their fractional parts.

CPU-generated vertices, untracked copies, small primitives, texture effects
and competing table entries can leave adjacent surfaces in different modes.
Seams, visible changes to intentional distortion and slowdowns are possible.
Try texture correction alone first. Return to `Original` for the regular
mapping. This option cannot resolve all vertex wobble or overlap errors.
