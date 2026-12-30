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

### Optional Dock multitap project

Start with both archives from [v0.6.5](https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5).
Extract the source to `source/` (containing `project/` and `repo/`) and the
SD package to `stock/`. From this checkout, with the tools above on PATH,
use a fresh destination outside the source tree.

```bash
python3 -B scripts/prepare_pocket_multitap.py source build/tap \
    --interact stock/Cores/GuardianSoul.PlayStation/interact.json --extra-hold
python3 -B scripts/run_pocket_multitap.py build/tap
```

The generator leaves the release and pinned references intact. Compile
`build/tap/project/apf_top.qpf` and use the accompanying `build/tap/interact.json`
with the resulting bitstream. The default seed is 5 with one worker.
`--extra-hold` adds 80 ps to the CPU hold requirements on all nine
related clock pairs. The router targets a further 80 ps to reduce
post-route misses. Both margins add to the derived device uncertainty.
Check full timing,
then run `quartus_sta -t /absolute/path/to/scripts/audit_pocket_multitap.tcl`
from the `project/` directory of a copy of the routed build. This checks
all 134 retained launch bits of the extended P2 handshake at four corners.

**Controller / Multitap** reuses ID 55 at `0x50000040`. Digital (0, default)
and DualShock (1) keep ordinary P1 and P2. For games with multitap support,
connect controllers in player order and choose the port before starting.

| Setting | Port 1 | Port 2 |
| --- | --- | --- |
| Tap 1 Digital (2) or DualShock (3) | A–D = P1–P4 | Empty |
| Tap 2 Digital (4) or DualShock (5) | P1 | A–C = P2–P4, D empty |

Physical controller routing takes priority on the selected port. P1 is
always present. P3 and P4 use P2's button positions. Analog pads start
in analog mode. Use L3 + R3 + Down or Up for digital or analog reporting
unless the game has locked the pad. Changing layout resets tap state.
Disconnecting an extra pad clears its queued command and configuration.
Motor maps are emulated without Dock rumble. The single virtual card
stays on port 1, slot A. Tap state is volatile across save-state loads.

The benches exercise button and stick handoff, addressed and 35-byte
polls, slot configuration, hotplug, physical routing, SIO interrupts and
card transactions. To add a serial log, append
`--replay digital 1 trace.txt pads.txt` (also `analog` and port 2).
Each trace line gives start-of-selection (0/1), port, hex TX and RX bytes
and ACK (0/1). Each selection has one pads line with a frame number and
four active-low hex button words. For analog pads append four hex
32-bit stick words (low byte first axis, `80808080` centered).
Both files may be gzip-compressed with a `.gz` suffix.

Run `python3 -B scripts/run_pocket_multitap.py build/tap --card-switch`
for the longer memory card tests. They vary controller layout and P3/P4
attachment during a sector write, abort a partial write, check a complete
readback and switch ports during the card ACK delay. Each of the four tap
routes runs twice. This exercises the serial and memory interfaces using
synthetic data. It does not test persistence on an SD card.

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
