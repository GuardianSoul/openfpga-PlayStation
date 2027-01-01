<!-- SPDX-License-Identifier: GPL-2.0-only -->
# Register Pocket SDRAM readiness before crossing to the APF clock

Use the **source archive** from [PlayStation 0.6.5](https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5).
The archive's `project/save-states/core_top.sv` uses a 19-bit LFSR
with a combinational terminal decode. The older `prepare_pocket_early.py`
in this repository uses a binary counter with a registered flag already.
The new script applies only to the LFSR implementation.

## Run the regression

Use Python 3.10+, Yosys with SAT support and Icarus Verilog 12. From the
repository root, point `SRC` at the uncompiled directory containing
`project/` and `repo/`. The tests need no BIOS or game data.

```sh
SRC=/path/to/GuardianSoul.PlayStation_0.6.5_2026-12-25_source
python3 -B sim/pocket/sdram-ready/verify.py "$SRC"
python3 -B scripts/prepare_pocket_ready.py "$SRC" /tmp/registered-ready
```

The second command copies the archive into a **new** directory outside
the input. It changes only `project/save-states/core_top.sv` by default.
Optional `--seed 3 --jobs 1` overrides the fitter seed and processor count.
Open the copy's `project/apf_top.qpf` with Quartus Prime Lite 25.1 for
Cyclone V. The SDC and the two-flop `mem_ready74` synchronizer stay intact.
After fitting, check that the first stage is driven solely by the new
flag and that the flag's feedback and the second stage meet timing.

## What changes

The flag becomes bit 19 of `native_init_count`. The old 19 bits still
shift on the same clocks and hold at `0x74c58`. On `clk3x`, the flag
register samples a comparison with the unique predecessor `0x3a62c`,
so the first assertion stays on locked edge 262,144. Loss of lock clears
all 20 bits at the next source edge. The source no longer asks an
asynchronous receiver to sample the combinational equality of many
independently changing bits.

## What the test covers

* Yosys proves induction of equal state and ready over a step with either
  value of `cpu_locked`, including hold and reset. Both reset values at
  power-up are zero. Three deliberately faulty versions change the flag
  one clock early, one clock late or reset to a different state. All three
  must fail the proof. Use `--proof-only` to run just this check.
* Icarus checks the complete startup sequence on `clk3x` and models an
  APF host issuing status (`0x0000`) and BIOS slot (`0x0082`) commands.
  It uses the release command bridge, boot gate and BIOS loader, plus
  stand-ins for unused data table reads, counting and FIFO storage.
  The test stops at the first BIOS word, before draining to SDRAM.
* A stress case assigns each LFSR bit a relative transport delay derived
  from one GTE test fit's slow 85 °C setup paths. It uses a zero-delay
  comparator and ideal sampling. The 101.6064 MHz source, 33.8688 MHz CPU
  and 74.25 MHz host clocks accumulate fractional remainders to keep
  timing drift below 1 fs. The host poll at tick 94,430 and two phase
  offsets are deliberately selected to exercise early captures.

| Early captures in the original version | Original version | Registered version |
| --- | --- | --- |
| 0, no skew | Accepts word 1 | Accepts word 1 |
| 1, 5.650000 ns offset | Status advances early. `FREEZE` waits for actual readiness and word 1 succeeds. | Accepts word 1 |
| 2, 5.944291 ns offset | The second capture advances `FREEZE` to `ACK_SLOT`. Ready then falls. The slot reports success, but `failed` sticks and word 1 is rejected. | Accepts word 1 |

This is a constructed CDC stress test. It does not establish pulse
propagation through fitted logic, a real host's poll schedule, the
probability of failure or the cause of any hardware boot report. It
omits inertial filtering, PLL jitter and metastability. It assumes
`cpu_locked` is sampled synchronously, as in the original logic.
