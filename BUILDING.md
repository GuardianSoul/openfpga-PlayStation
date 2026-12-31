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

## Polygon timeout and optional Turbo row scheduling

From the checkout, point `SRC` at an extracted 0.6.5 source archive with
`project/` and `repo/`. Use a new output directory outside that archive.

```bash
python3 scripts/run_gpu_rows.py "$SRC" --timeouts
python3 scripts/prepare_gpu_rows.py "$SRC" build/guard
python3 scripts/prepare_gpu_rows.py "$SRC" build/rows --pipeline --seed 3 --jobs 1
```

The first preparation changes timeout handling alone. A polygon that times
out must leave the engine idle with no pixel strobe and no unissued early
read. The port can still finish a read it accepted. The fix leaves the
watchdog length, FIFO handshakes and shared line engine alone. It covers
stalled draws and does not resynchronize a truncated GP0 packet.

`--pipeline` also overlaps row products when the existing Turbo Mode is
on at command entry. The multiplier accepts the next gradient and screen
coordinate while an accumulator adds the previous product. Row setup for
RGB, UV and RGB+UV takes 7, 5 and 11 enabled clocks respectively, down
from 12, 8 and 20. The arithmetic and drawing order stay the same. With
Turbo off, the original issue interval applies. Changes during a draw take
effect on the next draw. No menu or platform firmware change is required.

The simulation uses GHDL with the release polygon, reciprocal unit and lane
dividers, small models of the vertex memories and accumulators, and a
controlled VRAM responder. It compares ordered VRAM reads and pixel fields
with and without backpressure. Omit `--timeouts` for a quick run. The longer
run also reproduces the faults on unmodified RTL before checking the fixes
over complete 20-bit watchdog intervals. No game, BIOS or shortened timer is
used. A full build still needs timing checks before hardware use.
