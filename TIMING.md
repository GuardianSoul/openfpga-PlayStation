# Timing: the Pocket core against a real PlayStation (0.6.4)

## Which build each number comes from

| Disc group | Measured on | The released 0.6.4 core |
|---|---|---|
| Public | 0.6.4 | yes |
| Extended | 0.6.4 | yes |
| Deep | 0.6.3 (kept from the 0.6.3 tables) | no |
| Deep 2 | 0.6.3 (kept from the 0.6.3 tables) | no |

**What the scores mean**: the share of the measured test rows whose Pocket result is within 2, 5 or 10 % of the PlayStation's. They are not a measure of the core's overall cycle accuracy.

The timing disc runs the same test programs on the Pocket and on a real PlayStation and compares the results. The reference console is a PAL PlayStation (SCPH-5502); it is the reference for every row, including where another console or emulator disagrees. Disc `6d9e2541, d74bb49d`, profiles extended, public, deep, deep2.

How to read the scores:
- **Timing rows**: a cycle count measured with the console's own timer. The ratio is Pocket / PlayStation (1.00 = equal, above 1 the Pocket is slower). The tables give the share of rows within 2 %, 5 % and 10 %. Video-clock rows are scaled to the PAL GPU clock first; there the Pocket value is shown scaled, with the raw count in brackets.
- **Exact checks**: results that must equal the PlayStation's (register values, pixels, checksums, decoded data): matching / total.
- **Information only**: the program ran and its values are recorded, but there is no PlayStation verdict for them yet.
- **Suite values only**: programs run on the Pocket but not yet on the reference console. Their columns compare the Pocket with the suite's own expected values and are not part of the scored totals.
- Rows whose PlayStation result itself changes from run to run are not scored.
- Where the reference console disagrees with a public suite's own expected value, the console's value is the reference. Each such row is listed under its suite and marked †, so a result that looks like a fail when you run the suite yourself can be checked against real hardware. Rows whose Pocket result varies between runs or builds are listed and marked † the same way.
- CD rows use clean reads: CD-R read retries and the wear of the test console's drive are not copied.
- **0.6.3 columns**: the same disc and scoring on 0.6.3, from its extended, deep, deep2 cards, against the same PlayStation runs. Row counts can differ slightly where a build left a row unmeasured.

## Public test suites

Well-known test programs anyone can run. Only rows the reference console also ran are scored.

### [Peip's PSX timing tests](https://github.com/RobertPeip/PSX)

Cycle counts for the CPU, memory, DMA, timers and GPU, by Robert Peip (author of the MiSTer PSX core).

| Timing rows | within 2 % | 0.6.3 within 2 % | within 5 % | within 10 % |
|---:|---:|---:|---:|---:|
| 329 | 89% | 89% | 96% | 99% |

Exact checks: 47 of 49 match (0.6.3: 47 of 49).

| Program | Timing rows (within 10 %) | Exact checks | Status |
|---|---:|---:|---|
| DMAAlign | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMABLOCKGPU | 16 (62%) | - | suite values only (no PS1 run yet) |
| DMACD | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMACPUStall | 16 (75%) | - | suite values only (no PS1 run yet) |
| DMAGPU | 18 (94%) | - | scored † |
| DMALINKEDLIST | 16 (69%) | - | suite values only (no PS1 run yet) |
| DMAMDECIN | 14 (100%) | - | suite values only (no PS1 run yet) |
| DMAMDECOUT | 14 (100%) | - | suite values only (no PS1 run yet); run separately on the final build: 12 of 14 rows at the suite's value (from a photo, not in the card totals) |
| DMAOTCData | 18 (100%) | - | scored † |
| DMAPARALLEL | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMASPU | 18 (100%) | - | suite values only (no PS1 run yet) |
| DMASPUDELAY | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMATimingToDevice | 4 (100%) | - | suite values only (no PS1 run yet) |
| ExtBusBusWidth | 54 (100%) | - | scored † |
| GTETiming | 23 (100%) | - | scored |
| Load816Unalign | - | 7 of 7 | scored |
| LoadStoreReg | - | 7 of 7 | scored † |
| LoadStoreRegUnalign16Bit | - | 6 of 7 | scored † |
| LoadStoreRegUnalign8Bit | - | 6 of 7 | scored † |
| PipelineCD | 20 (100%) | - | scored † |
| PipelineCPULoadDelay | - | - | information only (no PS1 verdict) |
| PipelineInstructionBIOS | 5 (100%) | - | scored |
| PipelineInstructionCache | 18 (94%) | - | scored † |
| PipelineInstructionNoCache | 10 (100%) | - | suite values only (no PS1 run yet) |
| PipelineInternalRegs | 14 (100%) | - | scored † |
| PipelineRAMread | 14 (100%) | - | suite values only (no PS1 run yet) |
| PipelineRAMwrite | 16 (81%) | - | suite values only (no PS1 run yet) |
| TimerCalib | 10 (100%) | 8 of 8 | scored † |
| TimerHBlank | 9 (100%) | - | suite values only (no PS1 run yet) |
| TimerSet | 15 (100%) | 4 of 4 | scored † |
| TimerWrap | 7 (100%) | 9 of 9 | scored † |
| TimingCPU | 16 (100%) | - | scored |
| TimingGPUSTAT_Vsync240p | - | - | information only (no PS1 verdict) |
| TimingLoadRAM | 15 (100%) | - | scored † |
| TimingLoadReg | 54 (100%) | - | scored |
| TimingStoreRAM | 19 (100%) | - | suite values only (no PS1 run yet) |
| TimingStoreReg | 42 (100%) | - | scored |

#### Where results differ from the suite's own expected values

On these rows the reference PAL PlayStation (SCPH-5502) does not give the value the suite expects. The console's value is the reference here; the Pocket is scored against it.

| Program | Row | Suite expects | PlayStation | Backed by | Pocket | Note |
|---|---|---|---|---|---|---|
| LoadStoreReg | SIO | 12240078 | 12240078 | 1 PS1 run (provisional) | 12240078 | The suite contradicts itself here: its own Load816Unalign program expects 12240078 from the same SIO register. The Pocket returns the console's value. |
| LoadStoreRegUnalign8Bit | SIO | 12240000 | 12240000 | 1 PS1 run (provisional) | 18000000 | Same register as LoadStoreReg SIO (see there). The Pocket returns the console's value. |
| LoadStoreRegUnalign16Bit | SIO | 18000078 | 18000078 | 1 PS1 run (provisional) | 00000078 | Same register as LoadStoreReg SIO (see there). The Pocket returns the console's value. |

A row marked provisional rests on one run of the reference console. Until more runs or the disc's 5-sample mode confirm it, the console value it uses may still change.

#### Rows that vary between runs or builds

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| TimingLoadRAM | LW2X | 28 | 29 | 29 | \* |
| TimingLoadRAM | LW3X1 | 32 | 33 | 33 | \*\* |
| TimingLoadRAM | LW3X2 | 34 | 34 | 34 | \*\* |
| PipelineInstructionCache | 7 CACHED 1 NOT | 22 | 23 | 23 | \*\* |
| PipelineInstructionCache | 6 CACHED 2 NOT | 22 | 23 | 23 | \*\* |
| PipelineInstructionCache | 5 CACHED 3 NOT | 22 | 23 | 24 | \*\* |
| PipelineInstructionCache | 2 CACHED 6 NOT | 27 | 29 | 29 | \* |
| PipelineInstructionCache | 0 CACHED 8 NOT | 27 | 29 | 29 | \* |
| PipelineInstructionCache | 3 NOT 4 CACHED | 21 | 23 | 22 | \* |
| PipelineInstructionCache | 7 NOT 0 CACHED | 26 | 28 | 28 | \*\* |
| PipelineInstructionCache | 2 NOT 4 CACHED | 20 | 22 | 21 | \*\* |
| PipelineInstructionCache | 6 NOT 0 CACHED | 26 | 28 | 28 | \*\* |
| PipelineInstructionCache | 1 NOT 4 CACHED | 19 | 20 | 20 | \* |
| PipelineInternalRegs | 2SH LH NOP MOVE | 14 | 14 | 14 | \* |
| PipelineInternalRegs | 4SH LH NOP MOVE | 16 | 16 | 16 | \* |
| ExtBusBusWidth | OFF S 3 16B | 19 | 19 | 19 | \* |
| ExtBusBusWidth | OFF S 4 8B | 18 | 18 | 18 | \* |
| ExtBusBusWidth | OFF L 2 8B | 18 | 18 | 18 | \* |
| ExtBusBusWidth | OFF L 4 16B | 38 | 38 | 38 | \* |
| ExtBusBusWidth | OFF L 4 32B | 54 | 54 | 54 | \* |
| ExtBusBusWidth | OFF SL 32B | 27 | 27 | 27 | \*\*\* |
| ExtBusBusWidth | OFF S 2 16B | 12 | 12 | 14 | \* |
| ExtBusBusWidth | OFF S 3 32B | 19 | 19 | 27 | \* |
| ExtBusBusWidth | OFF L 1 8B | 12 | 12 | 12 | \* |
| ExtBusBusWidth | OFF L 2 8B | 18 | 18 | 18 | \* |
| ExtBusBusWidth | OFF L 2 32B | 22 | 22 | 30 | \* |
| ExtBusBusWidth | OFF L 3 16B | 24 | 24 | 30 | \* |
| ExtBusBusWidth | OFF L 4 16B | 30 | 30 | 38 | \*\* |
| ExtBusBusWidth | OFF L 4 32B | 38 | 38 | 54 | \* |
| TimerSet | TARGET 7 CURRENT 9 2 | 10 | 10 | 10 | \* |
| TimerSet | TARGET 7 CURRENT 9 3 | 11 | 11 | 11 | \* |
| DMAGPU | SETUP 00 | 22 | 22 | 22 | \* |
| DMAGPU | DMA IN LEN 05 | 39 | 39 | 39 | \* |
| DMAGPU | DMA IN LEN 10 | 44 | 44 | 44 | \* |
| DMAGPU | DMA IN LEN 16 | 60 | 50 | 50 | \*\* |
| DMAGPU | DMA IN LEN 02 | 40 | 40 | 36 | \* |
| DMAGPU | DMA OUT LEN 03 | 42 | 42 | 42 | \* |
| DMAOTCData | OTC LEN 02 | 41 | 41 | 41 | \* |
| DMAOTCData | OTC LEN 16 | 55.50 | 55 | 55 | \* |
| DMAOTCData | OTC LEN 0511 | 577.50 | 580 | 580 | \*\* |
| DMAOTCData | OTC LEN 02 | 36 | 36 | 41 | \* |
| PipelineCD | 2SB | 15 | 15 | 15 | \* |
| PipelineCD | 3SH | 64 | 64 | 64 | \* |
| PipelineCD | 1LB | 16 | 16 | 16 | \* |
| PipelineCD | 2LB | 34 | 34 | 34 | \* |
| TimerCalib | 0 NOP KUSEG | 0 | 0 | 0 | \*\*\*\* |
| TimerCalib | 0 NOP KSEG0 | 0 | 0 | 0 | \* |
| TimerCalib | 0 NOP KSEG1 | 0 | 0 | 0 | \*\*\*\* |
| TimerCalib | 1 NOP KUSEG | 0 | 0 | 0 | \*\*\*\* |
| TimerCalib | 1 NOP KSEG1 | 0 | 0 | 0 | \*\*\*\* |
| TimerWrap | TIMERWRAP1 1 | 0 | 0 | 0 | \* |
| TimerWrap | TIMERWRAP6 9 | 0 | 0 | 0 | \* |

\* unstable (1/5 off)  
\*\* unstable (2/5 off)  
\*\*\* unstable (3/5 off)  
\*\*\*\* The timer is read right after the store that resets it. With 0 or 1 instructions between them the Pocket result has changed between builds; with 2 or more it always equals the console. In about 2 % of start phases, the core's timer write passes a memory refresh that is already running while the following read waits for it, so the read comes a few cycles late. On the PlayStation the write waits too. A fix is being tested.

### [AmiDog's psxtest](https://psx.amidog.se/doku.php?id=psx:download:cpu)

Exact results of every CPU, GTE and GPU operation and of CPU exceptions, checked on the PlayStation itself.

| Program | Pocket |
|---|---|
| CPU | pass (every check green) |
| GPU | not run on the Pocket yet |
| GTE | pass (every check green, including all 22 official timing checks) |
| CPX (exceptions) | basic and delay-slot checks pass; stops in the breakpoint test (exceptions the core does not raise yet) |

### [ps1-tests (JaCzekanski)](https://github.com/JaCzekanski/ps1-tests)

Behaviour and timing checks for GPU, DMA, CPU, timers and GTE, from the Avocado emulator's author.

| Timing rows | within 2 % | 0.6.3 within 2 % | within 5 % | within 10 % |
|---:|---:|---:|---:|---:|
| 16 | 100% | 100% | 100% | 100% |

Exact checks: 32 of 32 match (0.6.3: 32 of 32).

| Program | Timing rows (within 10 %) | Exact checks | Status |
|---|---:|---:|---|
| 4bit | - | 14 of 14 | scored |
| 8bit | - | 14 of 14 | scored |
| access-time | 36 (78%) | - | suite values only (no PS1 run yet) |
| bandwidth | 14 (71%) | - | suite values only (no PS1 run yet) |
| chain-looping | - | - | skipped in this run |
| chopping | - | - | skipped: stopped the Pocket in this run |
| code-in-io | - | 5 of 5 | suite values only (no PS1 run yet) |
| cop | - | 17 of 17 | suite values only (no PS1 run yet) |
| dpcr | - | 12 of 12 | suite values only (no PS1 run yet) |
| gp0-e1 | - | 10 of 10 | suite values only (no PS1 run yet) |
| io-access-bitwidth | - | - | left out: its 16- and 8-bit rows match the 32-bit section's lines on this disc (a rule problem, not a result); fixed for the next disc |
| mask-bit | - | 5 of 5 | suite values only (no PS1 run yet) |
| memory-transfer | - | 8 of 8 | suite values only (no PS1 run yet) |
| otc-test | - | 13 of 13 | suite values only (no PS1 run yet) |
| test-all | - | 3 of 3 | suite values only (no PS1 run yet) |
| timers | 16 (100%) | 4 of 4 | scored |

## Our own tests (PSXWISH)

Written for this core to cover what the public suites leave out: bus and store-buffer timing, DMA under load, the CD drive, MDEC, SPU, controllers. Source: `tools/ps1-hwtest/` and `tools/timing-disc/`.

| Area | Timing rows | within 2 % | 0.6.3 within 2 % | within 5 % | within 10 % | Exact checks | 0.6.3 exact checks |
|---|---:|---:|---:|---:|---:|---:|---:|
| CPU and memory | 811 | 80% | 81% | 88% | 96% | 263 of 437 | 262 of 437 |
| GPU | 151 | 55% | 48% | 89% | 97% | 46 of 47 | 47 of 47 |
| Geometry (GTE) | - | - | - | - | - | 37 of 37 | 37 of 37 |
| Video decoder (MDEC) | - | - | - | - | - | 445 of 456 | 445 of 456 |
| Sound (SPU) | 23 | 61% | 61% | 65% | 74% | 154 of 157 | 154 of 157 |
| CD drive | 21 | 67% | 67% | 67% | 71% | 124 of 124 | 124 of 124 |
| DMA | 212 | 63% | 63% | 82% | 96% | 14 of 14 | 14 of 14 |
| Timers and interrupts | 61 | 77% | 82% | 89% | 92% | 75 of 75 | 75 of 75 |
| Controllers and memory cards | 18 | 56% | 61% | 100% | 100% | 2 of 2 | 2 of 2 |
| **All** | 1297 | 73% | 73% | 87% | 95% | 1160 of 1349 | 1160 of 1349 |

### Tests new on disc d74bb49d

Programs added for the drive model and the open timing rows (the disc's New and CD re-measure groups), run on 0.6.4 and on the reference console. They have no earlier Pocket release to compare with. Rows with several trials compare their medians.

| Area | Rows with a PlayStation value | Match exactly | Timing within 2 % | within 10 % | further | Exact checks that differ | Exact or within 2 % |
|---|---:|---:|---:|---:|---:|---:|---:|
| CPU, memory and DMA | 1,594 | 1,260 | 2 | 93 | 72 | 167 | 79% |
| GPU | 219 | 18 | 59 | 99 | 43 | 0 | 35% |
| Geometry (GTE) and video decoder (MDEC) | 1,218 | 440 | 14 | 38 | 193 | 533 | 37% |
| Sound (SPU) and controllers (SIO) | 582 | 119 | 135 | 116 | 170 | 42 | 44% |
| CD drive | 2,391 | 1,357 | 163 | 139 | 552 | 180 | 64% |
| **All** | 6,004 | 3,194 | 373 | 485 | 1,030 | 922 | 59% |

### CPU and memory

#### CPU/mem: external bus under disc delays

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| base G4 | 44 | 44 | 1.000 |
| base G64 | 524 | 524 | 1.000 |
| CD 8 G4 | 143 | 140 | 0.979 |
| CD 8 G64 | 542 | 541 | 0.998 |
| CD 16 G0 | 277 | 276 | 0.996 |
| CD 16 G4 | 279 | 276 | 0.989 |
| CD 16 G64 | 542 | 541 | 0.998 |
| CD 32 G0 | 549 | 548 | 0.998 |
| CD 32 G64 | 571 | 573 | 1.004 |
| EXP2 8 G64 | 552 | 552 | 1.000 |
| BIOS 32 G0 | 269 | 271 | 1.007 |
| SPU 16 G0 | 221 | 220 | 0.995 |
| CD 16 isolated | 135 | 135 | 1.000 |
| BIOS 32 isolated | 135 | 135 | 1.000 |
| CD16>RAM K4 | 386 | 377 | 0.977 |
| CD16>ISTAT K0 | 378 | 377 | 0.997 |
| EXP2b>BIOSb K0 | 332 | 335 | 1.009 |
| RAM>CD16 K0 | 298 | 301 | 1.010 |
| ISTAT>CD16 K0 | 290 | 294 | 1.014 |
| C0 CD 8 G64 | 552 | 552 | 1.000 |
| C0 CD 16 G0 | 133 | 132 | 0.992 |
| *S spacing: 8 x (read; G nops); base = the read as a nop* | | | |
| base G0 | 12 | 12 | 1.000 |
| base G2 | 28 | 28 | 1.000 |
| base G4 | 44 | 44 | 1.000 |
| base G8 | 76 | 76 | 1.000 |
| base G16 | 140 | 140 | 1.000 |
| base G32 | 278 | 279 | 1.004 |
| base G64 | 524 | 524 | 1.000 |
| CD 8 G0 | 141 | 140 | 0.993 |
| CD 8 G2 | 143 | 140 | 0.979 |
| CD 8 G4 | 143 | 140 | 0.979 |
| CD 8 G8 | 143 | 140 | 0.979 |
| CD 8 G16 | 158 | 157 | 0.994 |
| CD 8 G32 | 296 | 296 | 1.000 |
| CD 8 G64 | 542 | 541 | 0.998 |
| CD 16 G0 | 277 | 276 | 0.996 |
| CD 16 G2 | 279 | 276 | 0.989 |
| CD 16 G4 | 279 | 276 | 0.989 |
| CD 16 G8 | 279 | 276 | 0.989 |
| CD 16 G16 | 288 | 289 | 1.003 |
| CD 16 G32 | 286 | 285 | 0.997 |
| CD 16 G64 | 542 | 541 | 0.998 |
| CD 32 G0 | 549 | 548 | 0.998 |
| CD 32 G2 | 551 | 548 | 0.995 |
| CD 32 G4 | 551 | 548 | 0.995 |
| CD 32 G8 | 552 | 551 | 0.998 |
| CD 32 G16 | 551 | 548 | 0.995 |
| CD 32 G32 | 551 | 548 | 0.995 |
| CD 32 G64 | 571 | 573 | 1.004 |
| EXP2 8 G0 | 186 | 185 | 0.995 |
| EXP2 8 G2 | 188 | 185 | 0.984 |
| EXP2 8 G4 | 188 | 185 | 0.984 |
| EXP2 8 G8 | 188 | 185 | 0.984 |
| EXP2 8 G16 | 188 | 185 | 0.984 |
| EXP2 8 G32 | 286 | 285 | 0.997 |
| EXP2 8 G64 | 552 | 552 | 1.000 |
| EXP2 16 G0 | 378 | 377 | 0.997 |
| EXP2 16 G2 | 380 | 377 | 0.992 |
| EXP2 16 G4 | 380 | 377 | 0.992 |
| EXP2 16 G8 | 380 | 377 | 0.992 |
| EXP2 16 G16 | 380 | 377 | 0.992 |
| EXP2 16 G32 | 380 | 377 | 0.992 |
| EXP2 16 G64 | 552 | 553 | 1.002 |
| EXP2 32 G0 | 762 | 761 | 0.999 |
| EXP2 32 G2 | 764 | 761 | 0.996 |
| EXP2 32 G4 | 764 | 761 | 0.996 |
| EXP2 32 G8 | 764 | 761 | 0.996 |
| EXP2 32 G16 | 764 | 761 | 0.996 |
| EXP2 32 G32 | 764 | 761 | 0.996 |
| EXP2 32 G64 | 798 | 800 | 1.003 |
| BIOS 8 G0 | 77 | 79 | 1.026 |
| BIOS 8 G4 | 93 | 93 | 1.000 |
| BIOS 8 G16 | 158 | 157 | 0.994 |
| BIOS 8 G64 | 552 | 554 | 1.004 |
| BIOS 16 G0 | 141 | 143 | 1.014 |
| BIOS 16 G4 | 157 | 157 | 1.000 |
| BIOS 16 G16 | 158 | 157 | 0.994 |
| BIOS 16 G64 | 552 | 553 | 1.002 |
| BIOS 32 G0 | 269 | 271 | 1.007 |
| BIOS 32 G4 | 285 | 285 | 1.000 |
| BIOS 32 G16 | 285 | 285 | 1.000 |
| BIOS 32 G64 | 542 | 541 | 0.998 |
| SPU 8 G0 | 221 | 220 | 0.995 |
| SPU 8 G4 | 223 | 220 | 0.987 |
| SPU 8 G16 | 231 | 232 | 1.004 |
| SPU 8 G64 | 542 | 541 | 0.998 |
| SPU 16 G0 | 221 | 220 | 0.995 |
| SPU 16 G4 | 223 | 220 | 0.987 |
| SPU 16 G16 | 223 | 220 | 0.987 |
| SPU 16 G64 | 552 | 553 | 1.002 |
| SPU 32 G0 | 437 | 436 | 0.998 |
| SPU 32 G4 | 439 | 436 | 0.993 |
| SPU 32 G16 | 439 | 436 | 0.993 |
| SPU 32 G64 | 564 | 567 | 1.005 |
| *I isolated: 64 nops, one read, 64 nops* | | | |
| base | 133 | 133 | 1.000 |
| CD 8 isolated | 135 | 135 | 1.000 |
| CD 16 isolated | 135 | 135 | 1.000 |
| CD 32 isolated | 135 | 135 | 1.000 |
| EXP2 8 isolated | 135 | 135 | 1.000 |
| EXP2 16 isolated | 135 | 135 | 1.000 |
| EXP2 32 isolated | 164 | 163 | 0.994 |
| BIOS 8 isolated | 135 | 135 | 1.000 |
| BIOS 16 isolated | 135 | 135 | 1.000 |
| BIOS 32 isolated | 135 | 135 | 1.000 |
| SPU 8 isolated | 145 | 147 | 1.014 |
| SPU 16 isolated | 135 | 135 | 1.000 |
| SPU 32 isolated | 135 | 135 | 1.000 |
| *M mixed pairs: 4 x (A; K nops; B; 64 nops)* | | | |
| base K0 | 268 | 268 | 1.000 |
| base K2 | 276 | 276 | 1.000 |
| base K4 | 294 | 295 | 1.003 |
| base K8 | 300 | 300 | 1.000 |
| base K16 | 332 | 332 | 1.000 |
| CD16>RAM K0 | 388 | 387 | 0.997 |
| CD16>RAM K2 | 386 | 377 | 0.977 |
| CD16>RAM K4 | 386 | 377 | 0.977 |
| CD16>RAM K8 | 386 | 377 | 0.977 |
| CD16>RAM K16 | 396 | 388 | 0.980 |
| CD16>ISTAT K0 | 378 | 377 | 0.997 |
| CD16>ISTAT K2 | 386 | 377 | 0.977 |
| CD16>ISTAT K4 | 396 | 388 | 0.980 |
| CD16>ISTAT K8 | 386 | 377 | 0.977 |
| CD16>ISTAT K16 | 386 | 377 | 0.977 |
| EXP2b>BIOSb K0 | 332 | 335 | 1.009 |
| EXP2b>BIOSb K2 | 330 | 324 | 0.982 |
| EXP2b>BIOSb K4 | 330 | 324 | 0.982 |
| EXP2b>BIOSb K8 | 330 | 324 | 0.982 |
| EXP2b>BIOSb K16 | 362 | 362 | 1.000 |
| RAM>CD16 K0 | 298 | 301 | 1.010 |
| RAM>CD16 K2 | 306 | 301 | 0.984 |
| RAM>CD16 K4 | 319 | 312 | 0.978 |
| RAM>CD16 K8 | 318 | 317 | 0.997 |
| RAM>CD16 K16 | 350 | 349 | 0.997 |
| ISTAT>CD16 K0 | 290 | 294 | 1.014 |
| ISTAT>CD16 K2 | 308 | 305 | 0.990 |
| ISTAT>CD16 K4 | 302 | 301 | 0.997 |
| ISTAT>CD16 K8 | 318 | 317 | 0.997 |
| ISTAT>CD16 K16 | 360 | 360 | 1.000 |
| LOADMIX seq base | 328 | 312 | 0.951 |
| LOADMIX seq | 422 | 410 | 0.972 |
| *Z spacing with COM_DELAY = 0* | | | |
| C0 base G0 | 12 | 12 | 1.000 |
| C0 base G4 | 44 | 44 | 1.000 |
| C0 base G16 | 150 | 150 | 1.000 |
| C0 base G64 | 524 | 524 | 1.000 |
| C0 CD 8 G0 | 85 | 84 | 0.988 |
| C0 CD 8 G4 | 101 | 98 | 0.970 |
| C0 CD 8 G16 | 158 | 157 | 0.994 |
| C0 CD 8 G64 | 552 | 552 | 1.000 |
| C0 CD 16 G0 | 133 | 132 | 0.992 |
| C0 CD 16 G4 | 149 | 146 | 0.980 |
| C0 CD 16 G16 | 158 | 157 | 0.994 |
| C0 CD 16 G64 | 552 | 551 | 0.998 |
| C0 CD 32 G0 | 229 | 228 | 0.996 |
| C0 CD 32 G4 | 245 | 242 | 0.988 |
| C0 CD 32 G16 | 245 | 242 | 0.988 |
| C0 CD 32 G64 | 542 | 541 | 0.998 |
| C0 EXP2 8 G0 | 109 | 108 | 0.991 |
| C0 EXP2 8 G4 | 125 | 122 | 0.976 |
| C0 EXP2 8 G16 | 158 | 157 | 0.994 |
| C0 EXP2 8 G64 | 552 | 552 | 1.000 |
| C0 EXP2 16 G0 | 181 | 188 | 1.039 |
| C0 EXP2 16 G4 | 197 | 202 | 1.025 |
| C0 EXP2 16 G16 | 197 | 202 | 1.025 |
| C0 EXP2 16 G64 | 552 | 552 | 1.000 |
| C0 EXP2 32 G0 | 325 | 348 | 1.071 |
| C0 EXP2 32 G4 | 341 | 362 | 1.062 |
| C0 EXP2 32 G16 | 341 | 362 | 1.062 |
| C0 EXP2 32 G64 | 542 | 541 | 0.998 |

#### CPU/mem: store-burst stride sweep

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 2SW 64K | 9 | 9 | 1.000 |
| 2SW 64K, 4 nop | 15 | 15 | 1.000 |
| 2SW 64K, lw RAM | 20 | 21 | 1.050 |
| *STRIDE rows (sysclock, one pass)* | | | |
| base (2 timer reads) | 6 | 6 | 1.000 |
| base, lw RAM | 12 | 12 | 1.000 |
| base, 4 nop | 8 | 8 | 1.000 |
| 2SW same | 11 | 11 | 1.000 |
| 3SW same | 13 | 13 | 1.000 |
| 4SW same | 15 | 15 | 1.000 |
| 2SW 4B | 11 | 11 | 1.000 |
| 3SW 4B | 13 | 13 | 1.000 |
| 4SW 4B | 15 | 15 | 1.000 |
| 2SW 8B | 11 | 11 | 1.000 |
| 3SW 8B | 13 | 13 | 1.000 |
| 4SW 8B | 15 | 15 | 1.000 |
| 2SW 16B | 11 | 11 | 1.000 |
| 3SW 16B | 13 | 13 | 1.000 |
| 4SW 16B | 15 | 15 | 1.000 |
| 2SW 32B | 11 | 11 | 1.000 |
| 3SW 32B | 13 | 13 | 1.000 |
| 4SW 32B | 15 | 15 | 1.000 |
| 2SW 64B | 11 | 11 | 1.000 |
| 3SW 64B | 13 | 13 | 1.000 |
| 4SW 64B | 15 | 15 | 1.000 |
| 2SW 128B | 11 | 11 | 1.000 |
| 3SW 128B | 13 | 13 | 1.000 |
| 4SW 128B | 15 | 15 | 1.000 |
| 2SW 256B | 11 | 11 | 1.000 |
| 3SW 256B | 13 | 16 | 1.231 |
| 4SW 256B | 15 | 15 | 1.000 |
| 2SW 512B | 11 | 11 | 1.000 |
| 3SW 512B | 11 | 11 | 1.000 |
| 4SW 512B | 11 | 11 | 1.000 |
| 2SW 1K | 9 | 9 | 1.000 |
| 3SW 1K | 9 | 9 | 1.000 |
| 4SW 1K | 15 | 15 | 1.000 |
| 2SW 2K | 9 | 9 | 1.000 |
| 3SW 2K | 9 | 9 | 1.000 |
| 4SW 2K | 15 | 15 | 1.000 |
| 2SW 4K | 9 | 9 | 1.000 |
| 3SW 4K | 9 | 9 | 1.000 |
| 4SW 4K | 15 | 15 | 1.000 |
| 2SW 8K | 9 | 9 | 1.000 |
| 3SW 8K | 9 | 9 | 1.000 |
| 4SW 8K | 15 | 15 | 1.000 |
| 2SW 16K | 9 | 9 | 1.000 |
| 3SW 16K | 9 | 9 | 1.000 |
| 4SW 16K | 15 | 15 | 1.000 |
| 2SW 32K | 9 | 9 | 1.000 |
| 3SW 32K | 9 | 9 | 1.000 |
| 4SW 32K | 15 | 15 | 1.000 |
| 2SW 64K | 9 | 9 | 1.000 |
| 3SW 64K | 9 | 9 | 1.000 |
| 4SW 64K | 15 | 15 | 1.000 |
| 2SW 128K | 9 | 9 | 1.000 |
| 3SW 128K | 9 | 9 | 1.000 |
| 4SW 128K | 15 | 15 | 1.000 |
| 2SW 256K | 9 | 9 | 1.000 |
| 3SW 256K | 9 | 9 | 1.000 |
| 4SW 256K | 15 | 15 | 1.000 |
| 2SW 512K | 9 | 9 | 1.000 |
| 2SW same, 4 nop | 12 | 11 | 0.917 |
| 2SW same, lw RAM | 20 | 19 | 0.950 |
| 2SW 4B, 4 nop | 12 | 11 | 0.917 |
| 2SW 4B, lw RAM | 20 | 19 | 0.950 |
| 2SW 8B, 4 nop | 12 | 11 | 0.917 |
| 2SW 8B, lw RAM | 20 | 19 | 0.950 |
| 2SW 16B, 4 nop | 12 | 11 | 0.917 |
| 2SW 16B, lw RAM | 20 | 19 | 0.950 |
| 2SW 32B, 4 nop | 12 | 11 | 0.917 |
| 2SW 32B, lw RAM | 20 | 19 | 0.950 |
| 2SW 64B, 4 nop | 12 | 11 | 0.917 |
| 2SW 64B, lw RAM | 20 | 19 | 0.950 |
| 2SW 128B, 4 nop | 12 | 11 | 0.917 |
| 2SW 128B, lw RAM | 20 | 19 | 0.950 |
| 2SW 256B, 4 nop | 12 | 11 | 0.917 |
| 2SW 256B, lw RAM | 20 | 19 | 0.950 |
| 2SW 512B, 4 nop | 12 | 11 | 0.917 |
| 2SW 512B, lw RAM | 20 | 19 | 0.950 |
| 2SW 1K, 4 nop | 15 | 15 | 1.000 |
| 2SW 1K, lw RAM | 20 | 21 | 1.050 |
| 2SW 2K, 4 nop | 15 | 15 | 1.000 |
| 2SW 2K, lw RAM | 20 | 21 | 1.050 |
| 2SW 4K, 4 nop | 15 | 15 | 1.000 |
| 2SW 4K, lw RAM | 20 | 21 | 1.050 |
| 2SW 8K, 4 nop | 15 | 15 | 1.000 |
| 2SW 8K, lw RAM | 20 | 21 | 1.050 |
| 2SW 16K, 4 nop | 15 | 15 | 1.000 |
| 2SW 16K, lw RAM | 20 | 21 | 1.050 |
| 2SW 32K, 4 nop | 15 | 15 | 1.000 |
| 2SW 32K, lw RAM | 20 | 21 | 1.050 |
| 2SW 64K, 4 nop | 15 | 15 | 1.000 |
| 2SW 64K, lw RAM | 20 | 21 | 1.050 |
| 2SW 128K, 4 nop | 15 | 15 | 1.000 |
| 2SW 128K, lw RAM | 20 | 21 | 1.050 |
| 2SW 256K, 4 nop | 15 | 15 | 1.000 |
| 2SW 256K, lw RAM | 20 | 21 | 1.050 |
| 2SW 512K, 4 nop | 15 | 15 | 1.000 |
| 2SW 512K, lw RAM | 20 | 21 | 1.050 |
| *L latency split: refills and data reads, apart and interleaved (one pass)* | | | |
| IF8K: 2048 nops (8 KB, every line a refill) | 4683 | 4676 | 0.999 |
| LWHIT: 128 x (lw same; 3 nop) | 1183 | 1171 | 0.990 |
| LWMISS: 128 x (lw +1028 B; 3 nop) | 1173 | 1165 | 0.993 |
| BIG: 512 x (lw +68 B; 3 ALU), 8 KB | 8330 | 8121 | 0.975 |

#### ACCDLY  Disc-boot bus access (8/16/32-bit)

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| RAM 8-bit † | 5.10 | 4.95 | 0.971 |
| RAM 16-bit † | 5.12 | 5.04 | 0.984 |
| RAM 32-bit † | 5.08 | 5.02 | 0.988 |
| BIOS 8-bit † | 7.02 | 7.02 | 1.000 |
| BIOS 16-bit † | 15.02 | 15.02 | 1.000 |
| BIOS 32-bit † | 31.02 | 31.05 | 1.001 |
| SCRATCHPAD 8-bit | 1.02 | 1.01 | 0.990 |
| SCRATCHPAD 16-bit | 1.02 | 1.01 | 0.990 |
| SCRATCHPAD 32-bit † | 1.02 | 1.01 | 0.990 |
| EXPANSION1 8-bit † | 7.02 | 6.99 | 0.996 |
| EXPANSION1 16-bit † | 15.02 | 14.99 | 0.998 |
| EXPANSION1 32-bit | 31.02 | 30.99 | 0.999 |
| EXPANSION2 8-bit | 19.93 | 19.90 | 0.998 |
| EXPANSION2 16-bit | 43.93 | 43.90 | 0.999 |
| EXPANSION2 32-bit † | 91.93 | 91.90 | 1.000 |
| EXPANSION3 8-bit | 6.02 | 5.99 | 0.995 |
| EXPANSION3 16-bit † | 6.02 | 5.99 | 0.995 |
| EXPANSION3 32-bit | 10.02 | 9.99 | 0.997 |
| DMAC_CTRL 8-bit † | 3.02 | 3.12 | 1.033 |
| DMAC_CTRL 16-bit † | 3.02 | 3.05 | 1.010 |
| DMAC_CTRL 32-bit † | 3.02 | 3.10 | 1.026 |
| JOY_STAT 8-bit † | 3.02 | 3.05 | 1.010 |
| JOY_STAT 16-bit † | 3.02 | 3.12 | 1.033 |
| JOY_STAT 32-bit † | 3.02 | 3.11 | 1.030 |
| SIO_STAT 8-bit † | 3.02 | 3.12 | 1.033 |
| SIO_STAT 16-bit † | 3.02 | 3.08 | 1.020 |
| SIO_STAT 32-bit † | 3.02 | 3.11 | 1.030 |
| RAM_SIZE 8-bit † | 3.16 | 3.09 | 0.978 |
| RAM_SIZE 16-bit | 3.07 | 3.08 | 1.003 |
| RAM_SIZE 32-bit † | 3.15 | 3.11 | 0.987 |
| I_STAT 8-bit † | 3.02 | 3.12 | 1.033 |
| I_STAT 16-bit † | 3.02 | 3.09 | 1.023 |
| I_STAT 32-bit † | 3.02 | 3.11 | 1.030 |
| TIMER0_VAL 8-bit † | 3.02 | 3.08 | 1.020 |
| TIMER0_VAL 16-bit † | 3.02 | 3.09 | 1.023 |
| TIMER0_VAL 32-bit † | 3.02 | 3.14 | 1.040 |
| CDROM_STAT 8-bit | 13.96 | 13.93 | 0.998 |
| CDROM_STAT 16-bit | 30.96 | 30.93 | 0.999 |
| CDROM_STAT 32-bit | 64.96 | 64.93 | 1.000 |
| GPUSTAT 8-bit † | 3.02 | 3.12 | 1.033 |
| GPUSTAT 16-bit † | 3.02 | 3.08 | 1.020 |
| GPUSTAT 32-bit † | 3.02 | 3.11 | 1.030 |
| MDECSTAT 8-bit † | 3.02 | 3.08 | 1.020 |
| MDECSTAT 16-bit † | 3.02 | 3.12 | 1.033 |
| MDECSTAT 32-bit † | 3.02 | 3.11 | 1.030 |
| CACHECTRL 8-bit | 1.02 | 1.01 | 0.990 |
| CACHECTRL 16-bit | 1.02 | 1.01 | 0.990 |
| CACHECTRL 32-bit | 1.02 | 1.01 | 0.990 |
| SPUCNT 8-bit | 23.96 | 23.93 | 0.999 |
| SPUCNT 16-bit | 23.96 | 23.93 | 0.999 |
| SPUCNT 32-bit † | 51.96 | 51.93 | 0.999 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| hw-access | RAM 8-bit | 5.10 | 4.95 | 4.98 | \* |
| hw-access | RAM 16-bit | 5.12 | 5.04 | 5.03 | \*\* |
| hw-access | RAM 32-bit | 5.08 | 5.02 | 5.03 | \*\* |
| hw-access | BIOS 8-bit | 7.02 | 7.02 | 7.01 | \*\*\* |
| hw-access | BIOS 16-bit | 15.02 | 15.02 | 15.07 | \*\*\* |
| hw-access | BIOS 32-bit | 31.02 | 31.05 | 31.08 | \*\* |
| hw-access | SCRATCHPAD 32-bit | 1.02 | 1.01 | 1.01 | \* |
| hw-access | EXPANSION1 8-bit | 7.02 | 6.99 | 6.99 | \*\*\*\* |
| hw-access | EXPANSION1 16-bit | 15.02 | 14.99 | 14.99 | \*\*\*\* |
| hw-access | EXPANSION2 32-bit | 91.93 | 91.90 | 91.90 | \*\*\*\* |
| hw-access | EXPANSION3 16-bit | 6.02 | 5.99 | 5.99 | \* |
| hw-access | DMAC_CTRL 8-bit | 3.02 | 3.12 | 3.12 | \*\*\*\* |
| hw-access | DMAC_CTRL 16-bit | 3.02 | 3.05 | 3.12 | \*\* |
| hw-access | DMAC_CTRL 32-bit | 3.02 | 3.10 | 3.07 | \* |
| hw-access | JOY_STAT 8-bit | 3.02 | 3.05 | 3.12 | \*\*\* |
| hw-access | JOY_STAT 16-bit | 3.02 | 3.12 | 3.12 | \*\* |
| hw-access | JOY_STAT 32-bit | 3.02 | 3.11 | 3.11 | \*\*\*\* |
| hw-access | SIO_STAT 8-bit | 3.02 | 3.12 | 3.08 | \*\*\*\* |
| hw-access | SIO_STAT 16-bit | 3.02 | 3.08 | 3.08 | \*\* |
| hw-access | SIO_STAT 32-bit | 3.02 | 3.11 | 3.11 | \*\* |
| hw-access | RAM_SIZE 8-bit | 3.16 | 3.09 | 3.12 | \*\* |
| hw-access | RAM_SIZE 32-bit | 3.15 | 3.11 | 3.05 | \*\* |
| hw-access | I_STAT 8-bit | 3.02 | 3.12 | 3.12 | \* |
| hw-access | I_STAT 16-bit | 3.02 | 3.09 | 3.08 | \*\* |
| hw-access | I_STAT 32-bit | 3.02 | 3.11 | 3.05 | \*\*\*\* |
| hw-access | TIMER0_VAL 8-bit | 3.02 | 3.08 | 3.12 | \*\* |
| hw-access | TIMER0_VAL 16-bit | 3.02 | 3.09 | 3.08 | \*\* |
| hw-access | TIMER0_VAL 32-bit | 3.02 | 3.14 | 3.07 | \* |
| hw-access | GPUSTAT 8-bit | 3.02 | 3.12 | 3.08 | \* |
| hw-access | GPUSTAT 16-bit | 3.02 | 3.08 | 3.08 | \*\* |
| hw-access | GPUSTAT 32-bit | 3.02 | 3.11 | 3.11 | \*\* |
| hw-access | MDECSTAT 8-bit | 3.02 | 3.08 | 3.08 | \*\*\*\* |
| hw-access | MDECSTAT 16-bit | 3.02 | 3.12 | 3.08 | \* |
| hw-access | MDECSTAT 32-bit | 3.02 | 3.11 | 3.11 | \*\* |
| hw-access | SPUCNT 32-bit | 51.96 | 51.93 | 51.93 | \*\*\*\* |

\* unstable (2/5 off)  
\*\* unstable (3/5 off)  
\*\*\* unstable (4/5 off)  
\*\*\*\* unstable (1/5 off)

#### CPUGTE  Cached CPU and GTE timings

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| GPUSTAT lw (cyc/iter) † | 6.18 | 6.18 | 1.000 |
| GTE RTPS (op + mfc2, cycles) | 546 | 546 | 1.000 |
| RAM lw same row (cyc/iter) † | 8.37 | 8.21 | 0.981 |
| GTE RTPT (op + mfc2, cycles) | 802 | 802 | 1.000 |
| RAM lw 2 rows 2KB (cyc/iter) † | 8.25 | 8.28 | 1.004 |
| GTE NCLIP (op + mfc2, cycles) | 322 | 322 | 1.000 |
| RAM lw stride 4KB (cyc/iter) † | 9.56 | 9.12 | 0.954 |
| GTE AVSZ3 (op + mfc2, cycles) † | 226 | 226 | 1.000 |
| GTE AVSZ4 (op + mfc2, cycles) | 258 | 258 | 1.000 |
| MULT small + mflo (cyc/iter) † | 11.06 | 11.06 | 1.000 |
| GTE NCDS (op + mfc2, cycles) | 674 | 674 | 1.000 |
| DIV + mflo (cyc/iter) | 39.06 | 39.06 | 1.000 |
| GTE NCDT (op + mfc2, cycles) | 1474 | 1474 | 1.000 |
| GTE NCCS (op + mfc2, cycles) † | 610 | 610 | 1.000 |
| GTE NCCT (op + mfc2, cycles) | 1314 | 1314 | 1.000 |
| GTE NCS (op + mfc2, cycles) † | 514 | 514 | 1.000 |
| GTE NCT (op + mfc2, cycles) † | 1026 | 1026 | 1.000 |
| GTE MVMVA (op + mfc2, cycles) † | 322 | 321 | 0.997 |
| GTE DPCS (op + mfc2, cycles) | 322 | 322 | 1.000 |
| GTE DPCT (op + mfc2, cycles) | 610 | 610 | 1.000 |
| GTE SQR (op + mfc2, cycles) † | 226 | 226 | 1.000 |
| GTE OP (op + mfc2, cycles) | 258 | 258 | 1.000 |
| GTE GPF (op + mfc2, cycles) † | 226 | 226 | 1.000 |
| GTE GPL (op + mfc2, cycles) | 226 | 226 | 1.000 |
| GTE CC (op + mfc2, cycles) | 418 | 418 | 1.000 |
| GTE CDP (op + mfc2, cycles) | 482 | 482 | 1.000 |
| GTE INTPL (op + mfc2, cycles) | 322 | 322 | 1.000 |
| GTE DCPL (op + mfc2, cycles) † | 322 | 322 | 1.000 |
| RAM sw x32 seq (cyc/iter) † | 2.21 | 2.78 | 1.258 |
| RAM sw same addr (cyc/iter) † | 2.22 | 2.21 | 0.995 |
| RAM lw, use next (cyc/iter) † | 8.25 | 8.21 | 0.995 |
| RAM lw + nop (cyc/iter) † | 8.25 | 8.12 | 0.984 |
| SPAD sw (cyc/iter) † | 2.18 | 2.15 | 0.986 |
| SPAD lw, use next (cyc/iter) | 2.18 | 2.15 | 0.986 |
| SPU sh 1F801DA4 (cyc/iter) | 13.03 | 13.46 | 1.033 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| hw-cpu | GPUSTAT lw (cyc/iter) | 6.18 | 6.18 | 6.31 | \* |
| hw-cpu | RAM lw same row (cyc/iter) | 8.37 | 8.21 | 8.28 | \*\* |
| hw-cpu | RAM lw 2 rows 2KB (cyc/iter) | 8.25 | 8.28 | 8.18 | \* |
| hw-cpu | RAM lw stride 4KB (cyc/iter) | 9.56 | 9.12 | 9.12 | \*\*\* |
| hw-cpu | GTE AVSZ3 (op + mfc2, cycles) | 226 | 226 | 226 | \*\*\* |
| hw-cpu | MULT small + mflo (cyc/iter) | 11.06 | 11.06 | 11.06 | \*\*\* |
| hw-cpu | GTE NCCS (op + mfc2, cycles) | 610 | 610 | 610 | \* |
| hw-cpu | GTE NCS (op + mfc2, cycles) | 514 | 514 | 514 | \*\*\* |
| hw-cpu | GTE NCT (op + mfc2, cycles) | 1026 | 1026 | 1026 | \*\*\* |
| hw-cpu | GTE MVMVA (op + mfc2, cycles) | 322 | 321 | 322 | \*\*\* |
| hw-cpu | GTE SQR (op + mfc2, cycles) | 226 | 226 | 226 | \*\*\* |
| hw-cpu | GTE GPF (op + mfc2, cycles) | 226 | 226 | 226 | \*\*\* |
| hw-cpu | GTE DCPL (op + mfc2, cycles) | 322 | 322 | 322 | \*\*\* |
| hw-cpu | RAM sw x32 seq (cyc/iter) | 2.21 | 2.78 | 2.78 | \*\*\* |
| hw-cpu | RAM sw same addr (cyc/iter) | 2.22 | 2.21 | 2.21 | \*\*\*\* |
| hw-cpu | RAM lw, use next (cyc/iter) | 8.25 | 8.21 | 8.21 | \* |
| hw-cpu | RAM lw + nop (cyc/iter) | 8.25 | 8.12 | 8.18 | \*\* |
| hw-cpu | SPAD sw (cyc/iter) | 2.18 | 2.15 | 2.15 | \*\*\* |

\* unstable (3/5 off)  
\*\* unstable (4/5 off)  
\*\*\* unstable (1/5 off)  
\*\*\*\* unstable (2/5 off)

#### WBUF  Store buffer and load spacing

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| nop only x1 | 1.09 | 1.09 | 1.000 |
| nop only x2 † | 2.09 | 2.10 | 1.005 |
| nop only x4 | 4.09 | 4.09 | 1.000 |
| nop only x8 | 8.09 | 8.09 | 1.000 |
| sw same +0nop † | 2.09 | 2.10 | 1.005 |
| sw same +1nop † | 2.19 | 2.17 | 0.991 |
| sw same +2nop † | 3.11 | 3.14 | 1.010 |
| sw same +4nop | 5.09 | 5.09 | 1.000 |
| sw same +8nop | 9.09 | 9.11 | 1.002 |
| sw seq 4B +0nop † | 2.09 | 2.15 | 1.029 |
| sw seq 4B +1nop † | 2.17 | 2.20 | 1.014 |
| sw seq 4B +2nop † | 3.11 | 3.15 | 1.013 |
| sw seq 4B +4nop | 5.10 | 5.09 | 0.998 |
| sw page 1K +0nop | 6.20 | 6.22 | 1.003 |
| sw page 1K +1nop † | 6.22 | 6.23 | 1.002 |
| sw page 1K +2nop | 6.21 | 6.23 | 1.003 |
| sw page 1K +4nop † | 6.21 | 6.23 | 1.003 |
| sw page 1K +8nop | 9.09 | 9.11 | 1.002 |
| lw same +1nop † | 8.13 | 8.17 | 1.005 |
| lw same +2nop † | 9.14 | 9.02 | 0.987 |
| lw page 1K +1nop † | 8.13 | 8.18 | 1.006 |
| lw page 1K +2nop † | 9.15 | 9.03 | 0.987 |
| sw,lw same † | 14.23 | 14.27 | 1.003 |
| sw,lw page 1K † | 14.22 | 14.34 | 1.008 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| hw-wbuf | nop only x2 | 2.09 | 2.10 | 2.10 | \* |
| hw-wbuf | sw same +0nop | 2.09 | 2.10 | 2.10 | \*\* |
| hw-wbuf | sw same +1nop | 2.19 | 2.17 | 2.16 | \*\* |
| hw-wbuf | sw same +2nop | 3.11 | 3.14 | 3.12 | \*\*\* |
| hw-wbuf | sw seq 4B +0nop | 2.09 | 2.15 | 2.08 | \*\* |
| hw-wbuf | sw seq 4B +1nop | 2.17 | 2.20 | 2.15 | \*\* |
| hw-wbuf | sw seq 4B +2nop | 3.11 | 3.15 | 3.12 | \*\*\* |
| hw-wbuf | sw page 1K +1nop | 6.22 | 6.23 | 6.23 | \* |
| hw-wbuf | sw page 1K +4nop | 6.21 | 6.23 | 6.23 | \*\*\* |
| hw-wbuf | lw same +1nop | 8.13 | 8.17 | 8.20 | \*\*\*\* |
| hw-wbuf | lw same +2nop | 9.14 | 9.02 | 9.02 | \* |
| hw-wbuf | lw page 1K +1nop | 8.13 | 8.18 | 8.21 | \*\*\*\* |
| hw-wbuf | lw page 1K +2nop | 9.15 | 9.03 | 9.03 | \*\* |
| hw-wbuf | sw,lw same | 14.23 | 14.27 | 14.35 | \*\* |
| hw-wbuf | sw,lw page 1K | 14.22 | 14.34 | 14.36 | \*\*\*\* |

\* unstable (1/5 off)  
\*\* unstable (3/5 off)  
\*\*\* unstable (2/5 off)  
\*\*\*\* unstable (4/5 off)

#### WBUF2  Store bursts and write queue

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 1SW same addr | 3 | 3 | 1.000 |
| 2SW same addr | 5 | 5 | 1.000 |
| 3SW same addr | 7 | 7 | 1.000 |
| 4SW same addr | 9 | 9 | 1.000 |
| 5SW same addr | 11 | 11 | 1.000 |
| 6SW same addr | 13 | 13 | 1.000 |
| 7SW same addr | 15 | 15 | 1.000 |
| 8SW same addr | 17 | 17 | 1.000 |
| 9SW same addr | 19 | 19 | 1.000 |
| 10SW same addr | 21 | 21 | 1.000 |
| 8SW same, 1 nop gap | 17 | 17 | 1.000 |
| 8SW same, 2 nop gap | 25 | 25 | 1.000 |
| 8SW same, 3 nop gap | 32 | 31 | 0.969 |
| 8SW same, 4 nop gap | 41 | 40 | 0.976 |
| 4SW +4 seq (1 page) | 9 | 9 | 1.000 |
| 6SW +4 seq (1 page) | 13 | 13 | 1.000 |
| 8SW +4 seq (1 page) | 17 | 17 | 1.000 |
| 9SW +4 seq (1 page) | 19 | 19 | 1.000 |
| 2SW 1KB stride | 3 | 3 | 1.000 |
| 3SW 1KB stride | 3 | 3 | 1.000 |
| 4SW 1KB stride | 5 | 9 | 1.800 |
| 6SW 1KB stride | 15 | 15 | 1.000 |
| 0SW then lw+use | 8 | 8 | 1.000 |
| 1SW then lw+use | 14 | 12 | 0.857 |
| 2SW then lw+use | 16 | 14 | 0.875 |
| 4SW then lw+use | 20 | 18 | 0.900 |
| 6SW then lw+use | 24 | 22 | 0.917 |
| 0SW then KSEG1 lw+use | 8 | 8 | 1.000 |
| 1SW then KSEG1 lw+use | 14 | 12 | 0.857 |
| 2SW then KSEG1 lw+use | 16 | 14 | 0.875 |
| 4SW then KSEG1 lw+use | 20 | 18 | 0.900 |
| 6SW then KSEG1 lw+use | 24 | 22 | 0.917 |
| 1SW KSEG1 same addr | 3 | 3 | 1.000 |
| 4SW KSEG1 same addr | 9 | 9 | 1.000 |
| 6SW KSEG1 same addr | 13 | 13 | 1.000 |
| 8SW KSEG1 same addr | 17 | 17 | 1.000 |
| 1SW, 4 nop, lw+use | 14 | 11 | 0.786 |
| 1x chain-looping body | 13 | 13 | 1.000 |
| 4x chain-looping body | 61 | 61 | 1.000 |
| 1x body, no sw | 11 | 10 | 0.909 |
| 4x body, no sw | 44 | 43 | 0.977 |

#### WBUF3  Store bursts and page changes

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 1SW 1K, lw RAM | 12 | 12 | 1.000 |
| 2SW 1K, lw RAM | 14 | 14 | 1.000 |
| 3SW 1K, lw RAM | 14 | 15 | 1.071 |
| 4SW 1K, lw RAM | 20 | 21 | 1.050 |
| 6SW 1K, lw RAM | 26 | 27 | 1.038 |
| 2SW 1K, 4 nop † | 9 | 9 | 1.000 |
| 3SW 1K, 4 nop | 9 | 9 | 1.000 |
| 4SW 1K, 4 nop | 9 | 9 | 1.000 |
| 6SW 1K, 4 nop | 21 | 21 | 1.000 |
| 2SW 1K, 8 nop | 10 | 10 | 1.000 |
| 4SW 1K, 8 nop † | 15 | 15 | 1.000 |
| 6SW 1K, 8 nop | 21 | 21 | 1.000 |
| 2SW same, 4 nop | 6 | 5 | 0.833 |
| 3SW same, 4 nop | 7 | 7 | 1.000 |
| 4SW same, 4 nop | 9 | 9 | 1.000 |
| 6SW same, 4 nop | 13 | 13 | 1.000 |
| 2SW same, 8 nop | 10 | 10 | 1.000 |
| 4SW same, 8 nop | 12 | 12 | 1.000 |
| 6SW same, 8 nop | 16 | 16 | 1.000 |
| 1SW same, lw RAM | 12 | 12 | 1.000 |
| 2SW same, lw RAM | 14 | 14 | 1.000 |
| 4SW same, lw RAM | 18 | 18 | 1.000 |
| 6SW same, lw RAM | 22 | 22 | 1.000 |
| 2SW 2K stride | 3 | 3 | 1.000 |
| 3SW 2K stride | 3 | 3 | 1.000 |
| 4SW 2K stride | 9 | 9 | 1.000 |
| 6SW 2K stride | 15 | 15 | 1.000 |
| 2SW 64K stride | 9 | 9 | 1.000 |
| 3SW 64K stride | 9 | 9 | 1.000 |
| 4SW 64K stride | 15 | 15 | 1.000 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| hw-wbuf3 | 2SW 1K, 4 nop | 9 | 9 | 9 | \* |
| hw-wbuf3 | 4SW 1K, 8 nop | 15 | 15 | 15 | \* |

\* unstable (1/5 off)

#### CPUMEM2  Uncached CPU and RAM timings

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| lw a2, no use † | 3 | 3 | 1.000 |
| lw a2, use at d1 | 5 | 3 | 0.600 |
| lw a2, use at d2 | 5 | 3 | 0.600 |
| lw a2, use at d3 | 3 | 3 | 1.000 |
| lw KSEG0 RAM, no use | 3 | 4 | 1.333 |
| lw KSEG0 RAM, use d2 | 5 | 4 | 0.800 |
| lw scratchpad, no use | -1 | -2 | 2.000 |
| lw scratchpad, use d2 | -1 | -2 | 2.000 |
| lw I_STAT, no use | -1 | -2 | 2.000 |
| lw I_STAT, use d2 | 2 | 1 | 0.500 |
| lw; lw a2, no use | 8 | 8 | 1.000 |
| sw a2 † | 4 | 3 | 0.750 |
| sw a2, 0 nop, sw a2 | 6 | 8 | 1.333 |
| sw a2, 1 nop, sw a2 | 9 | 8 | 0.889 |
| sw a2, 2 nop, sw a2 | 4 | 4 | 1.000 |
| sw KSEG0 RAM | 4 | 4 | 1.000 |
| sw scratchpad | -1 | -2 | 2.000 |
| sw I_STAT | -1 | 0 | 0.000 |
| sw a2, lw a2 | 8 | 8 | 1.000 |
| lbu RAM +0 nop † | 6.12 | 6.01 | 0.982 |
| lbu RAM +1 nop † | 5.12 | 5.01 | 0.979 |
| lbu RAM +2 nop † | 4.12 | 4.07 | 0.988 |
| lbu RAM +3 nop † | 3.12 | 3.01 | 0.965 |
| lbu RAM +4 nop † | 3.06 | 3.01 | 0.984 |
| lbu RAM +5 nop † | 3.05 | 3.01 | 0.987 |
| lbu RAM +6 nop † | 3.02 | 3.01 | 0.997 |
| lbu RAM +7 nop † | 3.02 | 3.01 | 0.997 |
| lbu RAM +8 nop † | 3.02 | 3.01 | 0.997 |
| lw RAM +0 nop † | 6.07 | 6.01 | 0.990 |
| lw RAM +2 nop | 4.08 | 4.01 | 0.983 |
| lw RAM +4 nop | 3.06 | 3.01 | 0.984 |
| lbu scratch +0 nop † | 1.01 | 1.02 | 1.010 |
| lbu scratch +2 nop | 1.01 | 1 | 0.990 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.4 | 0.6.3 | Note |
|---|---|---|---|---|---|
| hw-cpumem2 | lw a2, no use | 3 | 3 | 3 | \* |
| hw-cpumem2 | sw a2 | 4 | 3 | 3 | \* |
| hw-cpumem2 | lbu RAM +0 nop | 6.12 | 6.01 | 6.01 | \*\* |
| hw-cpumem2 | lbu RAM +1 nop | 5.12 | 5.01 | 5.01 | \* |
| hw-cpumem2 | lbu RAM +2 nop | 4.12 | 4.07 | 4.01 | \*\*\* |
| hw-cpumem2 | lbu RAM +3 nop | 3.12 | 3.01 | 3.01 | \*\* |
| hw-cpumem2 | lbu RAM +4 nop | 3.06 | 3.01 | 3.01 | \*\* |
| hw-cpumem2 | lbu RAM +5 nop | 3.05 | 3.01 | 3.01 | \*\*\* |
| hw-cpumem2 | lbu RAM +6 nop | 3.02 | 3.01 | 2.97 | \*\*\* |
| hw-cpumem2 | lbu RAM +7 nop | 3.02 | 3.01 | 3.01 | \*\* |
| hw-cpumem2 | lbu RAM +8 nop | 3.02 | 3.01 | 3.01 | \* |
| hw-cpumem2 | lw RAM +0 nop | 6.07 | 6.01 | 6.01 | \*\*\* |
| hw-cpumem2 | lbu scratch +0 nop | 1.01 | 1.02 | 1.02 | \*\* |

\* unstable (1/5 off)  
\*\* unstable (2/5 off)  
\*\*\* unstable (3/5 off)

#### CPUMEM3  Store, load and external bus sweep

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| A store bursts: base | 6 | 6 | 1.000 |
| 1SW 1K, lw RAM | 18 | 18 | 1.000 |
| 2SW 1K, lw RAM | 20 | 20 | 1.000 |
| 3SW 1K, lw RAM | 20 | 21 | 1.050 |
| 4SW 1K, lw RAM | 26 | 27 | 1.038 |
| 6SW 1K, lw RAM | 32 | 33 | 1.031 |
| 2SW 1K, 4 nop | 15 | 15 | 1.000 |
| 3SW 1K, 4 nop | 15 | 15 | 1.000 |
| 4SW 1K, 4 nop | 15 | 15 | 1.000 |
| 6SW 1K, 4 nop | 27 | 27 | 1.000 |
| 2SW 1K, 8 nop | 16 | 16 | 1.000 |
| 4SW 1K, 8 nop | 21 | 21 | 1.000 |
| 6SW 1K, 8 nop | 27 | 27 | 1.000 |
| 2SW same, 4 nop | 12 | 11 | 0.917 |
| 3SW same, 4 nop | 13 | 13 | 1.000 |
| 4SW same, 4 nop | 15 | 15 | 1.000 |
| 6SW same, 4 nop | 19 | 19 | 1.000 |
| 2SW same, 8 nop | 16 | 16 | 1.000 |
| 4SW same, 8 nop | 18 | 18 | 1.000 |
| 6SW same, 8 nop | 22 | 22 | 1.000 |
| 1SW same, lw RAM | 18 | 18 | 1.000 |
| 2SW same, lw RAM | 20 | 20 | 1.000 |
| 4SW same, lw RAM | 24 | 24 | 1.000 |
| 6SW same, lw RAM | 28 | 28 | 1.000 |
| 2SW 2K stride | 9 | 9 | 1.000 |
| 3SW 2K stride | 9 | 9 | 1.000 |
| 4SW 2K stride | 15 | 15 | 1.000 |
| 6SW 2K stride | 21 | 21 | 1.000 |
| 2SW 64K stride | 15 | 15 | 1.000 |
| 3SW 64K stride | 15 | 15 | 1.000 |
| 4SW 64K stride | 21 | 21 | 1.000 |
| B RAM load spacing: base | 6 | 6 | 1.000 |
| lw a; 0 nop; lw b | 18 | 18 | 1.000 |
| lw a; 1 nop; lw b | 20 | 19 | 0.950 |
| lw a; 2 nop; lw b | 20 | 21 | 1.050 |
| lw a; 3 nop; lw b | 20 | 21 | 1.050 |
| lw a; 4 nop; lw b | 20 | 21 | 1.050 |
| lw a; 5 nop; lw b | 20 | 21 | 1.050 |
| lw a; 6 nop; lw b | 21 | 21 | 1.000 |
| lw a; 0 nop; lw a (same reg) | 19 | 19 | 1.000 |
| lw a; 1 nop; lw a (same reg) | 20 | 20 | 1.000 |
| lw a; 2 nop; lw a (same reg) | 21 | 22 | 1.048 |
| lw a; 3 nop; lw a (same reg) | 21 | 22 | 1.048 |
| lw a; 4 nop; lw a (same reg) | 21 | 22 | 1.048 |
| lw a; 5 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw a; 6 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw; 0 nop; lw other row | 18 | 18 | 1.000 |
| lw; 3 nop; lw other row | 20 | 21 | 1.050 |
| lw; 6 nop; lw other row | 21 | 21 | 1.000 |
| lw; 0 nop; lw; use | 20 | 18 | 0.900 |
| lw; 2 nop; lw; use | 22 | 21 | 0.955 |
| lw; 4 nop; lw; use | 22 | 21 | 0.955 |
| 3x (lw; 0 nop) | 26 | 26 | 1.000 |
| 3x (lw; 1 nop) | 30 | 28 | 0.933 |
| 3x (lw; 2 nop) | 32 | 31 | 0.969 |
| 3x (lw; 3 nop) | 32 | 31 | 0.969 |
| C load, then use base | 6 | 6 | 1.000 |
| RAM lw, no use | 14 | 14 | 1.000 |
| RAM lw, use d1 | 14 | 14 | 1.000 |
| RAM lw, use d2 | 17 | 16 | 0.941 |
| RAM lw, use d3 | 17 | 16 | 0.941 |
| RAM lw, use d4 | 16 | 15 | 0.938 |
| I_STAT lw, no use | 13 | 12 | 0.923 |
| I_STAT lw, use d1 | 13 | 12 | 0.923 |
| I_STAT lw, use d2 | 15 | 15 | 1.000 |
| I_STAT lw, use d3 | 15 | 15 | 1.000 |
| I_STAT lw, use d4 | 14 | 14 | 1.000 |
| CD stat lbu, no use | 17 | 14 | 0.824 |
| CD stat lbu, use d1 | 17 | 14 | 0.824 |
| CD stat lbu, use d2 | 20 | 18 | 0.900 |
| CD stat lbu, use d3 | 20 | 18 | 0.900 |
| CD stat lbu, use d4 | 19 | 17 | 0.895 |
| GPUSTAT lw, no use | 13 | 12 | 0.923 |
| GPUSTAT lw, use d1 | 13 | 12 | 0.923 |
| GPUSTAT lw, use d2 | 15 | 15 | 1.000 |
| GPUSTAT lw, use d3 | 15 | 15 | 1.000 |
| GPUSTAT lw, use d4 | 14 | 14 | 1.000 |
| SPAD lw, no use | 11 | 10 | 0.909 |
| SPAD lw, use d1 | 11 | 10 | 0.909 |
| SPAD lw, use d2 | 11 | 10 | 0.909 |
| SPAD lw, use d3 | 11 | 10 | 0.909 |
| SPAD lw, use d4 | 11 | 10 | 0.909 |
| F CPUGTE CPU rows base | 6 | 6 | 1.000 |
| RAM sw x32 seq | 71 | 71 | 1.000 |
| RAM sw same x32 | 71 | 71 | 1.000 |
| RAM lw+nop x32 | 264 | 266 | 1.008 |
| RAM lw, use next x32 | 264 | 265 | 1.004 |
| RAM lw stride 4KB x32 | 264 | 265 | 1.004 |
| SPAD sw x32 | 70 | 69 | 0.986 |
| SPAD lw, use next x32 | 70 | 69 | 0.986 |
| SPU sh 1F801DA4 x32 | 427 | 431 | 1.009 |
| GPUSTAT lw x32 | 198 | 210 | 1.061 |
| 32 sw then lw+use | 82 | 81 | 0.988 |
| NTSC scanlines per frame | 263 | 263 | 1.000 |
| NTSC sysclk per scanline x100 | 217248 | 217271 (215288) | 1.000 |
| PAL scanlines per frame | 314 | 314 | 1.000 |
| PAL sysclk per scanline x100 | 216760 | 218805 (216808) | 1.009 |
| 0132C BIOS r1 8-bit | 502 | 509 | 1.014 |
| 0132C BIOS r1 16-bit | 802 | 808 | 1.007 |
| 0132C BIOS r1 32-bit | 1402 | 1407 | 1.004 |
| 0132C BIOS r3 8-bit | 702 | 702 | 1.000 |
| 0132C BIOS r3 16-bit | 1202 | 1204 | 1.002 |
| 0132C BIOS r3 32-bit | 2202 | 2206 | 1.002 |
| 0132C BIOS r7 8-bit | 1102 | 1107 | 1.005 |
| 0132C BIOS r7 16-bit | 2002 | 2009 | 1.003 |
| 0132C BIOS r7 32-bit | 3802 | 3807 | 1.001 |
| 0132C BIOS r15 8-bit | 1902 | 1907 | 1.003 |
| 0132C BIOS r15 16-bit | 3602 | 3606 | 1.001 |
| 0132C BIOS r15 32-bit | 7002 | 7008 | 1.001 |
| 0132C BIOS r3 rec 8-bit | 1296 | 1299 | 1.002 |
| 0132C BIOS r3 rec 16-bit | 2896 | 2901 | 1.002 |
| 0132C BIOS r3 rec 32-bit | 6096 | 6103 | 1.001 |
| 0132C BIOS r3 hold 8-bit | 702 | 705 | 1.004 |
| 0132C BIOS r3 hold 16-bit | 1202 | 1208 | 1.005 |
| 0132C BIOS r3 hold 32-bit | 2202 | 2205 | 1.001 |
| 0132C BIOS r3 float 8-bit | 702 | 704 | 1.003 |
| 0132C BIOS r3 float 16-bit | 1502 | 1507 | 1.003 |
| 0132C BIOS r3 float 32-bit | 3102 | 3106 | 1.001 |
| 0132C BIOS r3 pre 8-bit | 702 | 705 | 1.004 |
| 0132C BIOS r3 pre 16-bit | 1202 | 1209 | 1.006 |
| 0132C BIOS r3 pre 32-bit | 2202 | 2207 | 1.002 |
| 0132C BIOS r3 rec+pre 8-bit | 1296 | 1303 | 1.005 |
| 0132C BIOS r3 rec+pre 16-bit | 2896 | 2900 | 1.001 |
| 0132C BIOS r3 rec+pre 32-bit | 6096 | 6101 | 1.001 |
| 0132C BIOS r3 all 8-bit | 1593 | 1596 | 1.002 |
| 0132C BIOS r3 all 16-bit | 3593 | 3598 | 1.001 |
| 0132C BIOS r3 all 32-bit | 7593 | 7599 | 1.001 |
| 0132C BIOS r3 8bit 8-bit | 702 | 705 | 1.004 |
| 0132C BIOS r3 8bit 16-bit | 1202 | 1204 | 1.002 |
| 0132C BIOS r3 8bit 32-bit | 2202 | 2208 | 1.003 |
| 0132C BIOS r3 16bit 8-bit | 702 | 704 | 1.003 |
| 0132C BIOS r3 16bit 16-bit | 702 | 706 | 1.006 |
| 0132C BIOS r3 16bit 32-bit | 1202 | 1207 | 1.004 |
| 0132C EXP1 r1 8-bit | 502 | 500 | 0.996 |
| 0132C EXP1 r1 16-bit | 802 | 799 | 0.996 |
| 0132C EXP1 r1 32-bit | 1402 | 1399 | 0.998 |
| 0132C EXP1 r3 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP1 r3 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP1 r7 8-bit | 1102 | 1099 | 0.997 |
| 0132C EXP1 r7 16-bit | 2002 | 1999 | 0.999 |
| 0132C EXP1 r7 32-bit | 3802 | 3799 | 0.999 |
| 0132C EXP1 r15 8-bit | 1902 | 1899 | 0.998 |
| 0132C EXP1 r15 16-bit | 3602 | 3599 | 0.999 |
| 0132C EXP1 r15 32-bit | 7002 | 6999 | 1.000 |
| 0132C EXP1 r3 rec 8-bit | 1296 | 1293 | 0.998 |
| 0132C EXP1 r3 rec 16-bit | 2896 | 2893 | 0.999 |
| 0132C EXP1 r3 rec 32-bit | 6096 | 6093 | 1.000 |
| 0132C EXP1 r3 hold 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP1 r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP1 r3 float 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 float 16-bit | 1502 | 1499 | 0.998 |
| 0132C EXP1 r3 float 32-bit | 3102 | 3099 | 0.999 |
| 0132C EXP1 r3 pre 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP1 r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP1 r3 rec+pre 8-bit | 1296 | 1293 | 0.998 |
| 0132C EXP1 r3 rec+pre 16-bit | 2896 | 2893 | 0.999 |
| 0132C EXP1 r3 rec+pre 32-bit | 6096 | 6098 | 1.000 |
| 0132C EXP1 r3 all 8-bit | 1593 | 1590 | 0.998 |
| 0132C EXP1 r3 all 16-bit | 3593 | 3590 | 0.999 |
| 0132C EXP1 r3 all 32-bit | 7593 | 7590 | 1.000 |
| 0132C EXP1 r3 8bit 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 8bit 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP1 r3 8bit 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP1 r3 16bit 8-bit | 702 | 697 | 0.993 |
| 0132C EXP1 r3 16bit 16-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 16bit 32-bit | 1202 | 1199 | 0.998 |
| 0132C EXP2 r1 8-bit | 502 | 500 | 0.996 |
| 0132C EXP2 r1 16-bit | 802 | 799 | 0.996 |
| 0132C EXP2 r1 32-bit | 1402 | 1399 | 0.998 |
| 0132C EXP2 r3 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP2 r3 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP2 r7 8-bit | 1102 | 1099 | 0.997 |
| 0132C EXP2 r7 16-bit | 2002 | 1999 | 0.999 |
| 0132C EXP2 r7 32-bit | 3802 | 3799 | 0.999 |
| 0132C EXP2 r15 8-bit | 1902 | 1899 | 0.998 |
| 0132C EXP2 r15 16-bit | 3602 | 3599 | 0.999 |
| 0132C EXP2 r15 32-bit | 7002 | 6999 | 1.000 |
| 0132C EXP2 r3 rec 8-bit | 1296 | 1293 | 0.998 |
| 0132C EXP2 r3 rec 16-bit | 2896 | 2893 | 0.999 |
| 0132C EXP2 r3 rec 32-bit | 6096 | 6093 | 1.000 |
| 0132C EXP2 r3 hold 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP2 r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP2 r3 float 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 float 16-bit | 1502 | 1499 | 0.998 |
| 0132C EXP2 r3 float 32-bit | 3102 | 3099 | 0.999 |
| 0132C EXP2 r3 pre 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP2 r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP2 r3 rec+pre 8-bit | 1296 | 1293 | 0.998 |
| 0132C EXP2 r3 rec+pre 16-bit | 2896 | 2893 | 0.999 |
| 0132C EXP2 r3 rec+pre 32-bit | 6096 | 6093 | 1.000 |
| 0132C EXP2 r3 all 8-bit | 1593 | 1590 | 0.998 |
| 0132C EXP2 r3 all 16-bit | 3593 | 3590 | 0.999 |
| 0132C EXP2 r3 all 32-bit | 7593 | 7590 | 1.000 |
| 0132C EXP2 r3 8bit 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 8bit 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP2 r3 8bit 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP2 r3 16bit 8-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 16bit 16-bit | 702 | 699 | 0.996 |
| 0132C EXP2 r3 16bit 32-bit | 1202 | 1199 | 0.998 |
| 0132C CD r1 8-bit | 502 | 500 | 0.996 |
| 0132C CD r1 16-bit | 802 | 799 | 0.996 |
| 0132C CD r1 32-bit | 1402 | 1399 | 0.998 |
| 0132C CD r3 8-bit | 702 | 699 | 0.996 |
| 0132C CD r3 16-bit | 1202 | 1199 | 0.998 |
| 0132C CD r3 32-bit | 2202 | 2199 | 0.999 |
| 0132C CD r7 8-bit | 1102 | 1099 | 0.997 |
| 0132C CD r7 16-bit | 2002 | 1999 | 0.999 |
| 0132C CD r7 32-bit | 3802 | 3799 | 0.999 |
| 0132C CD r15 8-bit | 1902 | 1899 | 0.998 |
| 0132C CD r15 16-bit | 3602 | 3599 | 0.999 |
| 0132C CD r15 32-bit | 7002 | 6999 | 1.000 |
| 0132C CD r3 rec 8-bit | 1296 | 1293 | 0.998 |
| 0132C CD r3 rec 16-bit | 2896 | 2893 | 0.999 |
| 0132C CD r3 rec 32-bit | 6096 | 6093 | 1.000 |
| 0132C CD r3 hold 8-bit | 702 | 699 | 0.996 |
| 0132C CD r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 0132C CD r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 0132C CD r3 float 8-bit | 702 | 699 | 0.996 |
| 0132C CD r3 float 16-bit | 1502 | 1499 | 0.998 |
| 0132C CD r3 float 32-bit | 3102 | 3099 | 0.999 |
| 0132C CD r3 pre 8-bit | 702 | 699 | 0.996 |
| 0132C CD r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 0132C CD r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 0132C CD r3 rec+pre 8-bit | 1296 | 1293 | 0.998 |
| 0132C CD r3 rec+pre 16-bit | 2896 | 2893 | 0.999 |
| 0132C CD r3 rec+pre 32-bit | 6096 | 6093 | 1.000 |
| 0132C CD r3 all 8-bit | 1593 | 1590 | 0.998 |
| 0132C CD r3 all 16-bit | 3593 | 3590 | 0.999 |
| 0132C CD r3 all 32-bit | 7593 | 7590 | 1.000 |
| 31125 BIOS r3 rec 8-bit | 702 | 704 | 1.003 |
| 31125 BIOS r3 rec 16-bit | 1602 | 1605 | 1.002 |
| 31125 BIOS r3 rec 32-bit | 3402 | 3406 | 1.001 |
| 31125 BIOS r3 hold 8-bit | 702 | 706 | 1.006 |
| 31125 BIOS r3 hold 16-bit | 1202 | 1205 | 1.002 |
| 31125 BIOS r3 hold 32-bit | 2202 | 2206 | 1.002 |
| 31125 BIOS r3 float 8-bit | 702 | 707 | 1.007 |
| 31125 BIOS r3 float 16-bit | 1302 | 1308 | 1.005 |
| 31125 BIOS r3 float 32-bit | 2502 | 2506 | 1.002 |
| 31125 BIOS r3 pre 8-bit | 702 | 705 | 1.004 |
| 31125 BIOS r3 pre 16-bit | 1202 | 1207 | 1.004 |
| 31125 BIOS r3 pre 32-bit | 2202 | 2209 | 1.003 |
| 31125 BIOS r3 rec+pre 8-bit | 702 | 704 | 1.003 |
| 31125 BIOS r3 rec+pre 16-bit | 1602 | 1604 | 1.001 |
| 31125 BIOS r3 rec+pre 32-bit | 3402 | 3408 | 1.002 |
| 31125 BIOS r3 all 8-bit | 702 | 705 | 1.004 |
| 31125 BIOS r3 all 16-bit | 1802 | 1805 | 1.002 |
| 31125 BIOS r3 all 32-bit | 4002 | 4008 | 1.001 |
| 31125 EXP1 r3 rec 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 rec 16-bit | 1602 | 1599 | 0.998 |
| 31125 EXP1 r3 rec 32-bit | 3402 | 3399 | 0.999 |
| 31125 EXP1 r3 hold 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 31125 EXP1 r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 31125 EXP1 r3 float 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 float 16-bit | 1302 | 1299 | 0.998 |
| 31125 EXP1 r3 float 32-bit | 2502 | 2499 | 0.999 |
| 31125 EXP1 r3 pre 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 31125 EXP1 r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 31125 EXP1 r3 rec+pre 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 rec+pre 16-bit | 1602 | 1599 | 0.998 |
| 31125 EXP1 r3 rec+pre 32-bit | 3402 | 3399 | 0.999 |
| 31125 EXP1 r3 all 8-bit | 702 | 699 | 0.996 |
| 31125 EXP1 r3 all 16-bit | 1802 | 1799 | 0.998 |
| 31125 EXP1 r3 all 32-bit | 4002 | 3999 | 0.999 |
| 31125 EXP2 r3 rec 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 rec 16-bit | 1602 | 1599 | 0.998 |
| 31125 EXP2 r3 rec 32-bit | 3402 | 3399 | 0.999 |
| 31125 EXP2 r3 hold 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 31125 EXP2 r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 31125 EXP2 r3 float 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 float 16-bit | 1302 | 1299 | 0.998 |
| 31125 EXP2 r3 float 32-bit | 2502 | 2499 | 0.999 |
| 31125 EXP2 r3 pre 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 31125 EXP2 r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 31125 EXP2 r3 rec+pre 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 rec+pre 16-bit | 1602 | 1599 | 0.998 |
| 31125 EXP2 r3 rec+pre 32-bit | 3402 | 3399 | 0.999 |
| 31125 EXP2 r3 all 8-bit | 702 | 699 | 0.996 |
| 31125 EXP2 r3 all 16-bit | 1802 | 1799 | 0.998 |
| 31125 EXP2 r3 all 32-bit | 4002 | 3999 | 0.999 |
| 31125 CD r3 rec 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 rec 16-bit | 1602 | 1599 | 0.998 |
| 31125 CD r3 rec 32-bit | 3402 | 3399 | 0.999 |
| 31125 CD r3 hold 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 hold 16-bit | 1202 | 1199 | 0.998 |
| 31125 CD r3 hold 32-bit | 2202 | 2199 | 0.999 |
| 31125 CD r3 float 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 float 16-bit | 1302 | 1299 | 0.998 |
| 31125 CD r3 float 32-bit | 2502 | 2499 | 0.999 |
| 31125 CD r3 pre 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 pre 16-bit | 1202 | 1199 | 0.998 |
| 31125 CD r3 pre 32-bit | 2202 | 2199 | 0.999 |
| 31125 CD r3 rec+pre 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 rec+pre 16-bit | 1602 | 1599 | 0.998 |
| 31125 CD r3 rec+pre 32-bit | 3402 | 3399 | 0.999 |
| 31125 CD r3 all 8-bit | 702 | 699 | 0.996 |
| 31125 CD r3 all 16-bit | 1802 | 1799 | 0.998 |
| 31125 CD r3 all 32-bit | 4002 | 3999 | 0.999 |

#### GTECOLD  GTE registers before any GTE write

| Exact check | Pocket |
|---|---|
| data 0 at cold start | **differs** |
| data 1 at cold start | **differs** |
| data 2 at cold start | matches |
| data 3 at cold start | matches |
| data 4 at cold start | matches |
| data 5 at cold start | matches |
| data 6 at cold start | matches |
| data 7 at cold start | matches |
| data 8 at cold start | matches |
| data 9 at cold start | **differs** |
| data 10 at cold start | **differs** |
| data 11 at cold start | **differs** |
| data 12 at cold start | **differs** |
| data 13 at cold start | **differs** |
| data 14 at cold start | **differs** |
| data 15 at cold start | **differs** |
| data 16 at cold start | **differs** |
| data 17 at cold start | **differs** |
| data 18 at cold start | **differs** |
| data 19 at cold start | **differs** |
| data 20 at cold start | matches |
| data 21 at cold start | matches |
| data 22 at cold start | matches |
| data 23 at cold start | matches |
| data 24 at cold start | **differs** |
| data 25 at cold start | **differs** |
| data 26 at cold start | **differs** |
| data 27 at cold start | **differs** |
| data 28 at cold start | **differs** |
| data 29 at cold start | **differs** |
| data 30 at cold start | matches |
| data 31 at cold start | matches |

#### GTEUNDEF  Undefined COP2 command numbers

| Exact check | Pocket |
|---|---|
| regs (no command): FLAG | matches |
| op00 sf0: FLAG after the last state | **differs** |
| op00 sf1: FLAG after the last state | **differs** |
| op02 sf0: FLAG after the last state | **differs** |
| op02 sf1: FLAG after the last state | **differs** |
| op03 sf0: FLAG after the last state | **differs** |
| op03 sf1: FLAG after the last state | **differs** |
| op04 sf0: FLAG after the last state | **differs** |
| op04 sf1: FLAG after the last state | **differs** |
| op05 sf0: FLAG after the last state | **differs** |
| op05 sf1: FLAG after the last state | **differs** |
| op07 sf0: FLAG after the last state | **differs** |
| op07 sf1: FLAG after the last state | **differs** |
| op08 sf0: FLAG after the last state | **differs** |
| op08 sf1: FLAG after the last state | **differs** |
| op09 sf0: FLAG after the last state | **differs** |
| op09 sf1: FLAG after the last state | **differs** |
| op0a sf0: FLAG after the last state | **differs** |
| op0a sf1: FLAG after the last state | **differs** |
| op0b sf0: FLAG after the last state | **differs** |
| op0b sf1: FLAG after the last state | **differs** |
| op0d sf0: FLAG after the last state | **differs** |
| op0d sf1: FLAG after the last state | **differs** |
| op0e sf0: FLAG after the last state | **differs** |
| op0e sf1: FLAG after the last state | **differs** |
| op0f sf0: FLAG after the last state | **differs** |
| op0f sf1: FLAG after the last state | **differs** |
| op15 sf0: FLAG after the last state | matches |
| op15 sf1: FLAG after the last state | **differs** |
| op17 sf0: FLAG after the last state | matches |
| op17 sf1: FLAG after the last state | **differs** |
| op18 sf0: FLAG after the last state | matches |
| op18 sf1: FLAG after the last state | **differs** |
| op19 sf0: FLAG after the last state | matches |
| op19 sf1: FLAG after the last state | **differs** |
| op1a sf0: FLAG after the last state | matches |
| op1a sf1: FLAG after the last state | **differs** |
| op1d sf0: FLAG after the last state | matches |
| op1d sf1: FLAG after the last state | **differs** |
| op1f sf0: FLAG after the last state | matches |
| op1f sf1: FLAG after the last state | **differs** |
| op21 sf0: FLAG after the last state | matches |
| op21 sf1: FLAG after the last state | **differs** |
| op22 sf0: FLAG after the last state | matches |
| op22 sf1: FLAG after the last state | **differs** |
| op23 sf0: FLAG after the last state | matches |
| op23 sf1: FLAG after the last state | **differs** |
| op24 sf0: FLAG after the last state | matches |
| op24 sf1: FLAG after the last state | **differs** |
| op25 sf0: FLAG after the last state | matches |
| op25 sf1: FLAG after the last state | matches |
| op26 sf0: FLAG after the last state | **differs** |
| op26 sf1: FLAG after the last state | **differs** |
| op27 sf0: FLAG after the last state | **differs** |
| op27 sf1: FLAG after the last state | **differs** |
| op2b sf0: FLAG after the last state | matches |
| op2b sf1: FLAG after the last state | **differs** |
| op2c sf0: FLAG after the last state | matches |
| op2c sf1: FLAG after the last state | **differs** |
| op2f sf0: FLAG after the last state | **differs** |
| op2f sf1: FLAG after the last state | **differs** |
| op31 sf0: FLAG after the last state | **differs** |
| op31 sf1: FLAG after the last state | **differs** |
| op32 sf0: FLAG after the last state | **differs** |
| op32 sf1: FLAG after the last state | **differs** |
| op33 sf0: FLAG after the last state | **differs** |
| op33 sf1: FLAG after the last state | **differs** |
| op34 sf0: FLAG after the last state | **differs** |
| op34 sf1: FLAG after the last state | **differs** |
| op35 sf0: FLAG after the last state | **differs** |
| op35 sf1: FLAG after the last state | **differs** |
| op36 sf0: FLAG after the last state | **differs** |
| op36 sf1: FLAG after the last state | **differs** |
| op37 sf0: FLAG after the last state | **differs** |
| op37 sf1: FLAG after the last state | **differs** |
| op38 sf0: FLAG after the last state | **differs** |
| op38 sf1: FLAG after the last state | **differs** |
| op39 sf0: FLAG after the last state | **differs** |
| op39 sf1: FLAG after the last state | **differs** |
| op3a sf0: FLAG after the last state | **differs** |
| op3a sf1: FLAG after the last state | **differs** |
| op3b sf0: FLAG after the last state | **differs** |
| op3b sf1: FLAG after the last state | **differs** |
| op3c sf0: FLAG after the last state | **differs** |
| op3c sf1: FLAG after the last state | **differs** |

#### MDECZQ  Zero quant entries and AC saturation

| Exact check | Pocket |
|---|---|
| a3 ref q=1 DC+16: first output byte | matches |
| z1 q0=0 DC+64: first output byte | matches |
| z2 q0=1 DC+64: first output byte | matches |
| z3 q1=0 AC+16 qs1: first output byte | matches |
| z4 q1=0 AC+16 qs16: first output byte | matches |
| z5 q1=1 AC+16 qs16: first output byte | matches |
| s1 q1=231 AC+9 qs63: first output byte | matches |
| s2 q1=231 AC-9 qs63: first output byte | matches |
| s3 q1=232 AC+9 qs63: first output byte | matches |
| s4 q1=232 AC-9 qs63: first output byte | matches |

#### LOADCHK  subsystems at once, data checked

| Exact check | Pocket |
|---|---|
| L1 (MDEC 16 macroblocks DMA0/DMA1 under GPU DMA2, SPU DMA4 and CD DMA3): loaded runs equal to the run alone (of 8) | matches |
| L1: DMA1 words of the run alone | matches |
| L1 load: CD error interrupts | matches |
| L1 load: DMA timeouts | matches |
| L1 load: start flags | matches |
| L3 (SPU DMA4 upload + readback under CD-XA, voices and pad/card polling): loaded runs equal to the run alone (of 8) | matches |
| L3: flags (XA start, DMA4 timeout, SPU mode timeout) | matches |
| L2 (GPU DMA2 linked list while the CPU reads I/O): loaded runs equal to the run alone (of 8) | matches |
| L4 (OT clear DMA6 + VRAM upload DMA2 under VBlank and Timer1 IRQs): loaded runs equal to the run alone (of 8) | matches |
| L4: non-interrupt exceptions | matches |
| L4: IRQ entries with nothing pending | matches |
| L4: IRQ storm breaker fired | matches |

#### MDECODD  MDEC output after an odd macroblock count

| Exact check | Pocket |
|---|---|
| 1: status before | matches |
| 1: status after | matches |
| 1: ok / HANG | matches |
| 1 chunk 0: status | matches |
| 1 chunk 0: word 0 | matches |
| 1 chunk 0: word 1 | matches |
| 1 chunk 0: word 2 | matches |
| 1 chunk 0: uniform U/N | matches |
| 1 chunk 1: status | matches |
| 1 chunk 1: word 0 | matches |
| 1 chunk 1: word 1 | matches |
| 1 chunk 1: word 2 | matches |
| 1 chunk 1: uniform U/N | matches |
| 1 chunk 2: status | **differs** |
| 1 chunk 2: word 0 | matches |
| 1 chunk 2: word 1 | matches |
| 1 chunk 2: word 2 | matches |
| 1 chunk 2: uniform U/N | matches |
| 1 chunk 3: status | **differs** |
| 1 chunk 3: word 0 | matches |
| 1 chunk 3: word 1 | matches |
| 1 chunk 3: word 2 | matches |
| 1 chunk 3: uniform U/N | matches |
| 2: status before | matches |
| 2: status after | matches |
| 2: ok / HANG | matches |
| 2 chunk 0: status | matches |
| 2 chunk 0: word 0 | matches |
| 2 chunk 0: word 1 | matches |
| 2 chunk 0: word 2 | matches |
| 2 chunk 0: uniform U/N | matches |
| 2 chunk 1: status | matches |
| 2 chunk 1: word 0 | matches |
| 2 chunk 1: word 1 | matches |
| 2 chunk 1: word 2 | matches |
| 2 chunk 1: uniform U/N | matches |
| 2 chunk 2: status | matches |
| 2 chunk 2: word 0 | matches |
| 2 chunk 2: word 1 | matches |
| 2 chunk 2: word 2 | matches |
| 2 chunk 2: uniform U/N | matches |
| 2 chunk 3: status | **differs** |
| 2 chunk 3: word 0 | matches |
| 2 chunk 3: word 1 | matches |
| 2 chunk 3: word 2 | matches |
| 2 chunk 3: uniform U/N | matches |
| 2 chunk 4: status | **differs** |
| 2 chunk 4: word 0 | matches |
| 2 chunk 4: word 1 | matches |
| 2 chunk 4: word 2 | matches |
| 2 chunk 4: uniform U/N | matches |
| 2 chunk 5: status | **differs** |
| 2 chunk 5: word 0 | matches |
| 2 chunk 5: word 1 | matches |
| 2 chunk 5: word 2 | matches |
| 2 chunk 5: uniform U/N | matches |
| 3: status before | matches |
| 3: status after | matches |
| 3: ok / HANG | matches |
| 3 chunk 0: status | matches |
| 3 chunk 0: word 0 | matches |
| 3 chunk 0: word 1 | matches |
| 3 chunk 0: word 2 | matches |
| 3 chunk 0: uniform U/N | matches |
| 3 chunk 1: status | matches |
| 3 chunk 1: word 0 | matches |
| 3 chunk 1: word 1 | matches |
| 3 chunk 1: word 2 | matches |
| 3 chunk 1: uniform U/N | matches |
| 3 chunk 2: status | matches |
| 3 chunk 2: word 0 | matches |
| 3 chunk 2: word 1 | matches |
| 3 chunk 2: word 2 | matches |
| 3 chunk 2: uniform U/N | matches |
| 3 chunk 3: status | matches |
| 3 chunk 3: word 0 | matches |
| 3 chunk 3: word 1 | matches |
| 3 chunk 3: word 2 | matches |
| 3 chunk 3: uniform U/N | matches |
| 3 chunk 4: status | matches |
| 3 chunk 4: word 0 | matches |
| 3 chunk 4: word 1 | matches |
| 3 chunk 4: word 2 | matches |
| 3 chunk 4: uniform U/N | matches |
| 3 chunk 5: status | matches |
| 3 chunk 5: word 0 | matches |
| 3 chunk 5: word 1 | matches |
| 3 chunk 5: word 2 | matches |
| 3 chunk 5: uniform U/N | matches |
| 3 chunk 6: status | matches |
| 3 chunk 6: word 0 | matches |
| 3 chunk 6: word 1 | matches |
| 3 chunk 6: word 2 | matches |
| 3 chunk 6: uniform U/N | matches |
| 3 chunk 7: status | matches |
| 3 chunk 7: word 0 | matches |
| 3 chunk 7: word 1 | matches |
| 3 chunk 7: word 2 | matches |
| 3 chunk 7: uniform U/N | matches |
| 3 chunk 8: status | matches |
| 3 chunk 8: word 0 | matches |
| 3 chunk 8: word 1 | matches |
| 3 chunk 8: word 2 | matches |
| 3 chunk 8: uniform U/N | matches |
| 3 chunk 9: status | matches |
| 3 chunk 9: word 0 | matches |
| 3 chunk 9: word 1 | matches |
| 3 chunk 9: word 2 | matches |
| 3 chunk 9: uniform U/N | matches |
| 3 chunk 10: status | matches |
| 3 chunk 10: word 0 | matches |
| 3 chunk 10: word 1 | matches |
| 3 chunk 10: word 2 | matches |
| 3 chunk 10: uniform U/N | matches |
| 3 chunk 11: status | matches |
| 3 chunk 11: word 0 | matches |
| 3 chunk 11: word 1 | matches |
| 3 chunk 11: word 2 | matches |
| 3 chunk 11: uniform U/N | matches |
| R: status before | **differs** |
| R: status after | matches |
| R: ok / HANG | matches |
| R chunk 0: status | matches |
| R chunk 0: word 0 | matches |
| R chunk 0: word 1 | matches |
| R chunk 0: word 2 | matches |
| R chunk 0: uniform U/N | matches |
| R chunk 1: status | matches |
| R chunk 1: word 0 | matches |
| R chunk 1: word 1 | matches |
| R chunk 1: word 2 | matches |
| R chunk 1: uniform U/N | matches |
| R chunk 2: status | **differs** |
| R chunk 2: word 0 | matches |
| R chunk 2: word 1 | matches |
| R chunk 2: word 2 | matches |
| R chunk 2: uniform U/N | matches |
| R chunk 3: status | **differs** |
| R chunk 3: word 0 | matches |
| R chunk 3: word 1 | matches |
| R chunk 3: word 2 | matches |
| R chunk 3: uniform U/N | matches |
| K7: status before | matches |
| K7: status after | **differs** |
| K7: ok / HANG | matches |
| K7 chunk 0: status | matches |
| K7 chunk 0: word 0 | matches |
| K7 chunk 0: word 1 | matches |
| K7 chunk 0: word 2 | matches |
| K7 chunk 0: uniform U/N | matches |
| K7 chunk 1: status | matches |
| K7 chunk 1: word 0 | matches |
| K7 chunk 1: word 1 | matches |
| K7 chunk 1: word 2 | matches |
| K7 chunk 1: uniform U/N | matches |
| K7 chunk 2: status | **differs** |
| K7 chunk 2: word 0 | matches |
| K7 chunk 2: word 1 | matches |
| K7 chunk 2: word 2 | matches |
| K7 chunk 2: uniform U/N | matches |
| K7 chunk 3: status | **differs** |
| K7 chunk 3: word 0 | matches |
| K7 chunk 3: word 1 | matches |
| K7 chunk 3: word 2 | matches |
| K7 chunk 3: uniform U/N | matches |
| K12: status before | **differs** |
| K12: status after | **differs** |
| K12: ok / HANG | matches |
| K12 chunk 0: status | **differs** |
| K12 chunk 0: word 0 | **differs** |
| K12 chunk 0: word 1 | **differs** |
| K12 chunk 0: word 2 | **differs** |
| K12 chunk 0: uniform U/N | **differs** |
| K12 chunk 1: status | **differs** |
| K12 chunk 1: word 0 | matches |
| K12 chunk 1: word 1 | matches |
| K12 chunk 1: word 2 | matches |
| K12 chunk 1: uniform U/N | **differs** |
| K12 chunk 2: status | **differs** |
| K12 chunk 2: word 0 | matches |
| K12 chunk 2: word 1 | matches |
| K12 chunk 2: word 2 | matches |
| K12 chunk 2: uniform U/N | **differs** |
| K12 chunk 3: status | **differs** |
| K12 chunk 3: word 0 | **differs** |
| K12 chunk 3: word 1 | **differs** |
| K12 chunk 3: word 2 | **differs** |
| K12 chunk 3: uniform U/N | **differs** |
| K12 chunk 4: status | **differs** |
| K12 chunk 4: word 0 | **differs** |
| K12 chunk 4: word 1 | **differs** |
| K12 chunk 4: word 2 | **differs** |
| K12 chunk 4: uniform U/N | matches |
| K12 chunk 5: status | **differs** |
| K12 chunk 5: word 0 | matches |
| K12 chunk 5: word 1 | matches |
| K12 chunk 5: word 2 | matches |
| K12 chunk 5: uniform U/N | **differs** |
| K12 chunk 6: status | **differs** |
| K12 chunk 6: word 0 | matches |
| K12 chunk 6: word 1 | matches |
| K12 chunk 6: word 2 | matches |
| K12 chunk 6: uniform U/N | **differs** |
| K12 chunk 7: status | **differs** |
| K12 chunk 7: word 0 | **differs** |
| K12 chunk 7: word 1 | **differs** |
| K12 chunk 7: word 2 | **differs** |
| K12 chunk 7: uniform U/N | **differs** |
| D: status before | **differs** |
| D: status after | **differs** |
| D: ok / HANG | matches |
| D chunk 0: status | **differs** |
| D chunk 0: word 0 | **differs** |
| D chunk 0: word 1 | **differs** |
| D chunk 0: word 2 | **differs** |
| D chunk 0: uniform U/N | **differs** |
| D chunk 1: status | matches |
| D chunk 1: word 0 | **differs** |
| D chunk 1: word 1 | **differs** |
| D chunk 1: word 2 | **differs** |
| D chunk 1: uniform U/N | **differs** |
| D chunk 2: status | matches |
| D chunk 2: word 0 | matches |
| D chunk 2: word 1 | matches |
| D chunk 2: word 2 | matches |
| D chunk 2: uniform U/N | **differs** |
| D chunk 3: status | matches |
| D chunk 3: word 0 | **differs** |
| D chunk 3: word 1 | **differs** |
| D chunk 3: word 2 | **differs** |
| D chunk 3: uniform U/N | matches |
| M4: status before | **differs** |
| M4: status after | **differs** |
| M4: ok / HANG | matches |
| M4 chunk 0: status | **differs** |
| M4 chunk 0: word 0 | **differs** |
| M4 chunk 0: word 1 | **differs** |
| M4 chunk 0: word 2 | **differs** |
| M4 chunk 0: uniform U/N | **differs** |
| M8: status before | **differs** |
| M8: status after | **differs** |
| M8: ok / HANG | matches |
| M8 chunk 0: status | **differs** |
| M8 chunk 0: word 0 | **differs** |
| M8 chunk 0: word 1 | **differs** |
| M8 chunk 0: word 2 | **differs** |
| M8 chunk 0: uniform U/N | **differs** |

#### SIOCTL  SIO0 IRQ sources, RX FIFO, MODE, CTRL

| Exact check | Pocket |
|---|---|
| empty JOY_DATA read: 8-bit | matches |
| empty JOY_DATA read: 16-bit | matches |
| empty JOY_DATA read: 32-bit | matches |
| empty JOY_DATA read: 16-bit at 1F801042 | matches |
| empty JOY_DATA read: JOY_STAT | **differs** |
| FIFO, first read 8: first read | matches |
| FIFO, first read 8: JOY_STAT before | **differs** |
| FIFO, first read 8: next byte 1 | matches |
| FIFO, first read 8: next byte 2 | **differs** |
| FIFO, first read 8: next byte 3 | matches |
| FIFO, first read 8: bytes left | matches |
| FIFO, first read 8: bytes sent | matches |
| FIFO, first read 16: first read | matches |
| FIFO, first read 16: JOY_STAT before | **differs** |
| FIFO, first read 16: next byte 1 | matches |
| FIFO, first read 16: next byte 2 | **differs** |
| FIFO, first read 16: next byte 3 | matches |
| FIFO, first read 16: bytes left | matches |
| FIFO, first read 16: bytes sent | matches |
| FIFO, first read 32: first read | **differs** |
| FIFO, first read 32: JOY_STAT before | **differs** |
| FIFO, first read 32: next byte 1 | matches |
| FIFO, first read 32: next byte 2 | matches |
| FIFO, first read 32: next byte 3 | matches |
| FIFO, first read 32: bytes left | matches |
| FIFO, first read 32: bytes sent | matches |
| FIFO, first read 42: first read | **differs** |
| FIFO, first read 42: JOY_STAT before | **differs** |
| FIFO, first read 42: next byte 1 | matches |
| FIFO, first read 42: next byte 2 | **differs** |
| FIFO, first read 42: next byte 3 | matches |
| FIFO, first read 42: bytes left | matches |
| FIFO, first read 42: bytes sent | matches |
| IRQ P2 none: JOY_STAT | **differs** |
| IRQ P2 tx: JOY_STAT | matches |
| IRQ P2 rx1: JOY_STAT | **differs** |
| IRQ P2 rx2: JOY_STAT | **differs** |
| IRQ P1 none: JOY_STAT | **differs** |
| IRQ P1 tx: JOY_STAT | **differs** |
| IRQ P1 rx1: JOY_STAT | **differs** |
| IRQ P1 ack: JOY_STAT | **differs** |
| MODE 000D BAUD 0088: value | matches |
| MODE 000E BAUD 0010: value | matches |
| MODE 000F BAUD 0010: value | matches |
| MODE 000C BAUD 0088: value | matches |
| MODE 0001 BAUD 0088: value | matches |
| MODE 0005 BAUD 0088: value | matches |
| MODE 0009 BAUD 0088: value | matches |
| MODE 001D BAUD 0088: value | matches |
| CTRL 2003 readback before | matches |
| CTRL 2003 readback after a byte | matches |

#### EXP1W  EXP1 reads: forced width, delays, after stores and DMA2

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| BOOT base median | 4 | 6 | 1.500 |
| BOOT lb EXP1 median | 14 | 13 | 0.929 |
| BOOT lh EXP1 median | 22 | 21 | 0.955 |
| BOOT lw EXP1 median | 38 | 37 | 0.974 |
| BOOT G0 8x lw EXP1 median | 269 | 268 | 0.996 |
| WTOG base median | 4 | 6 | 1.500 |
| WTOG lb EXP1 median | 14 | 13 | 0.929 |
| WTOG lh EXP1 median | 14 | 13 | 0.929 |
| WTOG lw EXP1 median | 22 | 21 | 0.955 |
| WTOG G0 8x lw EXP1 median | 141 | 140 | 0.993 |
| W8D0 base median | 4 | 6 | 1.500 |
| W8D0 lb EXP1 median | 11 | 10 | 0.909 |
| W8D0 lh EXP1 median | 16 | 15 | 0.938 |
| W8D0 lw EXP1 median | 26 | 25 | 0.962 |
| W8D0 G0 8x lw EXP1 median | 173 | 172 | 0.994 |
| W8D15 base median | 4 | 6 | 1.500 |
| W8D15 lb EXP1 median | 26 | 25 | 0.962 |
| W8D15 lh EXP1 median | 46 | 45 | 0.978 |
| W8D15 lw EXP1 median | 86 | 85 | 0.988 |
| W8D15 G0 8x lw EXP1 median | 653 | 652 | 0.998 |

### GPU

#### GPU G13: 4/8-bit textured triangles

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| *G13 textured triangle, legs L, O texels, per call* | | | |
| tri 4b 8x8 opaque | 460 | 471 (467) | 1.025 |
| tri 4b 16x16 opaque | 591 | 574 (569) | 0.972 |
| tri 4b 32x32 opaque | 1000 | 968 (959) | 0.968 |
| tri 4b 64x64 opaque | 2628 | 2674 (2650) | 1.018 |
| tri 4b 8x8 semi0 | 454 | 460 (456) | 1.014 |
| tri 4b 16x16 semi0 | 589 | 614 (608) | 1.042 |
| tri 4b 32x32 semi0 | 1048 | 1006 (997) | 0.960 |
| tri 4b 64x64 semi0 | 2795 | 2621 (2597) | 0.938 |
| tri 8b 8x8 opaque | 459 | 475 (471) | 1.036 |
| tri 8b 16x16 opaque | 589 | 571 (566) | 0.970 |
| tri 8b 32x32 opaque | 1000 | 966 (957) | 0.966 |
| tri 8b 64x64 opaque | 3986 | 3950 (3914) | 0.991 |
| tri 8b 8x8 semi0 | 454 | 468 (464) | 1.031 |
| tri 8b 16x16 semi0 | 589 | 617 (611) | 1.047 |
| tri 8b 32x32 semi0 | 1049 | 1010 (1001) | 0.963 |
| tri 8b 64x64 semi0 | 3716 | 3237 (3207) | 0.871 |
| *G13 textured triangle batches: per-prim x100 (median), batch min/med/max, K* | | | |
| tri 4b 8x8 opaque K | 378.75 | 377 (373.87) | 0.996 |
| tri 4b 16x16 opaque K | 487.87 | 501 (496.75) | 1.028 |
| tri 4b 32x32 opaque K | 927.62 | 922 (913.37) | 0.994 |
| tri 4b 64x64 opaque K | 2559 | 2556 (2533) | 0.999 |
| tri 4b 8x8 semi0 K | 401.25 | 387 (383.87) | 0.965 |
| tri 4b 16x16 semi0 K | 537 | 522 (517.37) | 0.972 |
| tri 4b 32x32 semi0 K | 1003 | 1051 (1042) | 1.048 |
| tri 4b 64x64 semi0 K | 2758 | 2754 (2729) | 0.999 |
| tri 8b 8x8 opaque K | 378.75 | 375 (372) | 0.991 |
| tri 8b 16x16 opaque K | 488.12 | 501 (496.87) | 1.027 |
| tri 8b 32x32 opaque K | 931.25 | 920 (911.87) | 0.988 |
| tri 8b 64x64 opaque K | 4114 | 4047 (4010) | 0.984 |
| tri 8b 8x8 semi0 K | 401.12 | 414 (410.50) | 1.033 |
| tri 8b 16x16 semi0 K | 533.87 | 583 (577.50) | 1.092 |
| tri 8b 32x32 semi0 K | 1000 | 1055 (1045) | 1.055 |
| tri 8b 64x64 semi0 K | 4564 | 4572 (4530) | 1.002 |
| sprite 4b O opaque K | 2525 | 2526 (2502) | 1.000 |
| sprite 4b O semi0 K | 3999 | 3974 (3938) | 0.994 |
| quad 4b O opaque K | 4805 | 4861 (4816) | 1.012 |
| quad 4b O semi0 K | 5142 | 5265 (5217) | 1.024 |
| sprite 8b O opaque K | 8153 | 8027 (7953) | 0.984 |
| sprite 8b O semi0 K | 10070 | 10098 (10006) | 1.003 |
| quad 8b O opaque K | 9980 | 10451 (10356) | 1.047 |
| quad 8b O semi0 K | 11443 | 11910 (11802) | 1.041 |
| *G13L semi / checked lines (K back to back)* | | | |
| line semi h 10 rows | 198.40 | 201 (199.65) | 1.016 |
| line flat h 10 rows | 198.25 | 204 (201.87) | 1.028 |
| line semi gour h 100 | 339.15 | 347 (344.31) | 1.025 |
| line semi gour h 300 | 552.53 | 561 (556.34) | 1.016 |
| line semi gour v 100 | 1017 | 1112 (1102) | 1.094 |
| line chk v 100 | 955.03 | 1098 (1088) | 1.150 |
| line chk h 100 | 281.40 | 313 (310.37) | 1.113 |
| sprite 15b 8x8 K64 | 200.43 | 200 (198.26) | 0.998 |
| sprite 15b 16x16 K64 | 321.29 | 317 (313.73) | 0.985 |
| sprite 15b 32x32 K64 | 779.21 | 755 (747.85) | 0.969 |

#### GPU correctness: VRAM CRCs (semi, raster, tex...)

| Exact check | Pocket |
|---|---|
| semi flat tri | matches |
| semi gour tri | matches |
| semi tex15 tri | matches |
| semi tex8 tri | matches |
| semi tex4 tri | matches |
| semi rect/sprite | matches |
| semi lines | matches |
| raster fan | matches |
| raster thin | matches |
| raster quads | matches |
| clip offset | matches |
| max size | matches |
| tex window | matches |
| uv wrap/pages | matches |
| tex modulate | matches |
| dither | matches |
| mask set/check | matches |
| mask fill/copy | matches |
| lines | matches |
| fill round | matches |
| copy overlap | matches |
| rect sizes | matches |
| gpustat fields | matches |
| gp0 fifo depth | matches |

#### GPU26: GPUSTAT bit 26 around one primitive

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| base: GP0 NOP poll-26 med | 38 | 39 | 1.026 |
| base: E1 draw mode poll-26 med | 38 | 39 | 1.026 |
| rect 1x1 (68) poll-26 med | 75 | 79 (78) | 1.050 |
| rect 1x1 (68) bit-26 low | 16 | 16 | 1.009 |
| rect 1x1 (68) bit-26 high | 89 | 95 (94) | 1.066 |
| rect 8x8 (70) poll-26 med | 123 | 115 (114) | 0.935 |
| rect 8x8 (70) bit-26 low | 16 | 16 | 1.009 |
| rect 8x8 (70) bit-26 high | 137 | 131 (130) | 0.958 |
| rect 16x16 (78) poll-26 med | 237 | 242 (240) | 1.022 |
| rect 16x16 (78) bit-26 low | 16 | 16 | 1.009 |
| rect 16x16 (78) bit-26 high | 249 | 258 (256) | 1.038 |
| rect var 16x16 (60) poll-26 med | 256 | 263 (261) | 1.029 |
| rect var 16x16 (60) bit-26 low | 16 | 16 | 1.009 |
| rect var 16x16 (60) bit-26 high | 286 | 280 (277) | 0.977 |
| sprite 16x16 4-bit (7C) poll-26 med | 272 | 263 (261) | 0.968 |
| sprite 16x16 4-bit (7C) bit-26 low | 16 | 16 | 1.009 |
| sprite 16x16 4-bit (7C) bit-26 high | 271 | 280 (277) | 1.032 |
| sprite 16x16 15-bit (7C) poll-26 med | 256 | 248 (246) | 0.970 |
| sprite 16x16 15-bit (7C) bit-26 low | 16 | 16 | 1.009 |
| sprite 16x16 15-bit (7C) bit-26 high | 270 | 264 (262) | 0.979 |
| tri 3px flat (20) poll-26 med | 133 | 139 (138) | 1.047 |
| tri 3px flat (20) bit-26 low | 16 | 16 | 1.009 |
| tri 3px flat (20) bit-26 high | 147 | 155 (154) | 1.057 |
| tri 3px tex 4-bit (24) poll-26 med | 292 | 295 (292) | 1.009 |
| tri 3px tex 4-bit (24) bit-26 low | 16 | 16 | 1.009 |
| tri 3px tex 4-bit (24) bit-26 high | 306 | 310 (307) | 1.013 |
| tri 3px tex 15-bit (24) poll-26 med | 292 | 294 (291) | 1.006 |
| tri 3px tex 15-bit (24) bit-26 low | 16 | 16 | 1.009 |
| tri 3px tex 15-bit (24) bit-26 high | 306 | 310 (307) | 1.013 |
| fill 16x16 (02) poll-26 med | 176 | 191 (189) | 1.084 |
| fill 16x16 (02) bit-26 low | 16 | 16 | 1.009 |
| fill 16x16 (02) bit-26 high | 190 | 210 (208) | 1.105 |

#### GPUPRIM  Primitive timing by size and format

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| Sprite 4-bit 16x16 | 220.68 | 242.21 | 1.098 |
| Sprite 4-bit 64x64 | 2323 | 2304 | 0.992 |
| Sprite 4-bit 256x240 | 72718 | 72502 | 0.997 |
| Sprite 4-bit 64x64 semi | 3692 | 3664 | 0.992 |
| Quad tex 4-bit 128 | 38122 | 37814 | 0.992 |
| Quad tex 4-bit 128 semi | 43641 | 43799 | 1.004 |
| Sprite 8-bit 16x16 | 220.14 | 213.68 | 0.971 |
| Sprite 8-bit 64x64 | 7671 | 7572 | 0.987 |
| Sprite 8-bit 256x240 | 113732 | 111256 | 0.978 |
| Sprite 8-bit 64x64 semi | 9510 | 9549 | 1.004 |
| Quad tex 8-bit 128 | 57435 | 57471 | 1.001 |
| Quad tex 8-bit 128 semi | 64554 | 64468 | 0.999 |
| Sprite 15-bit 16x16 | 220.14 | 214.22 | 0.973 |
| Sprite 15-bit 64x64 | 12446 | 12171 | 0.978 |
| Sprite 15-bit 256x240 | 183920 | 180421 | 0.981 |
| Sprite 15-bit 64x64 semi | 14554 | 14229 | 0.978 |
| Quad tex 15-bit 128 | 93347 | 93160 | 0.998 |
| Quad tex 15-bit 128 semi | 101607 | 100933 | 0.993 |
| Tri flat 3px | 69.32 | 67.92 | 0.980 |
| Tri tex 15-bit 3px | 165.45 | 164.59 | 0.995 |
| Tri gouraud 64x64 | 2420 | 2419 | 1.000 |
| Rect flat 1x1 | 67.17 | 59.53 | 0.886 |
| Rect flat 8x8 | 93.33 | 90.85 | 0.973 |
| Rect flat 16x16 | 214.22 | 214.86 | 1.003 |
| Fill 16x16 (02h) | 142.95 | 142.95 | 1.000 |
| Line flat 100 horiz | 157.38 | 155.44 | 0.988 |
| Line flat 100 diag | 535.23 | 534.37 | 0.998 |
| Line gouraud 100 | 429.09 | 411.43 | 0.959 |
| Line semi 100 | 489.16 | 514.99 | 1.053 |
| Polyline 8 points | 1137 | 1104 | 0.972 |

#### LINESWEEP  GPU line cost by length and angle (flat, gouraud, semi)

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| flat dx 10 dy 0: CPU cycles per primitive | 89.78 | 92 (90.85) | 1.021 |
| flat dx 25 dy 0: CPU cycles per primitive | 107.65 | 110 (108.51) | 1.017 |
| flat dx 50 dy 0: CPU cycles per primitive | 126.81 | 129 (128.10) | 1.019 |
| flat dx 100 dy 0: CPU cycles per primitive | 179.34 | 180 (178.05) | 1.002 |
| flat dx 200 dy 0: CPU cycles per primitive | 280.75 | 278 (275.58) | 0.991 |
| flat dx 0 dy 10: CPU cycles per primitive | 127.78 | 129 (127.99) | 1.011 |
| flat dx 0 dy 25: CPU cycles per primitive | 198.07 | 201 (199.26) | 1.015 |
| flat dx 0 dy 50: CPU cycles per primitive | 321.44 | 323 (320.15) | 1.005 |
| flat dx 0 dy 100: CPU cycles per primitive | 559.13 | 562 (556.55) | 1.005 |
| flat dx 0 dy 200: CPU cycles per primitive | 1037 | 1033 (1024) | 0.996 |
| flat dx 100 dy 10: CPU cycles per primitive | 296.68 | 294 (291.51) | 0.992 |
| flat dx 100 dy 25: CPU cycles per primitive | 330.27 | 330 (327.04) | 0.999 |
| flat dx 100 dy 50: CPU cycles per primitive | 383.66 | 388 (384.09) | 1.010 |
| flat dx 100 dy 75: CPU cycles per primitive | 446.96 | 438 (434.47) | 0.981 |
| flat dx 100 dy 100: CPU cycles per primitive | 558.91 | 562 (556.55) | 1.005 |
| gouraud dx 100 dy 0: CPU cycles per primitive | 253.62 | 240 (237.69) | 0.946 |
| gouraud dx 100 dy 10: CPU cycles per primitive | 359.98 | 360 (356.53) | 1.000 |
| gouraud dx 100 dy 25: CPU cycles per primitive | 399.16 | 392 (388.83) | 0.983 |
| gouraud dx 100 dy 50: CPU cycles per primitive | 455.79 | 446 (442.22) | 0.979 |
| gouraud dx 100 dy 75: CPU cycles per primitive | 522.31 | 500 (495.62) | 0.958 |
| gouraud dx 100 dy 100: CPU cycles per primitive | 629.75 | 624 (618.77) | 0.992 |
| semi dx 100 dy 0: CPU cycles per primitive | 195.06 | 194 (192.04) | 0.994 |
| semi dx 100 dy 10: CPU cycles per primitive | 301.63 | 310 (306.80) | 1.027 |
| semi dx 100 dy 25: CPU cycles per primitive | 342.97 | 348 (344.91) | 1.015 |
| semi dx 100 dy 50: CPU cycles per primitive | 504.87 | 540 (535.23) | 1.070 |
| semi dx 100 dy 75: CPU cycles per primitive | 695.84 | 722 (715.87) | 1.038 |
| semi dx 100 dy 100: CPU cycles per primitive | 881.22 | 908 (900.16) | 1.031 |

#### SPRSIZE  GPU sprite cost by size, 4-bit CLUT

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 4-bit sprite 8x8: CPU cycles per primitive | 93.11 | 93 (92.47) | 1.002 |
| 4-bit sprite 16x16: CPU cycles per primitive | 214.22 | 211 (209.27) | 0.986 |
| 4-bit sprite 24x24: CPU cycles per primitive | 390.05 | 395 (391.48) | 1.013 |
| 4-bit sprite 32x32: CPU cycles per primitive | 651.82 | 644 (638.36) | 0.988 |
| 4-bit sprite 48x48: CPU cycles per primitive | 1340 | 1346 (1334) | 1.004 |
| 4-bit sprite 64x64: CPU cycles per primitive | 2321 | 2316 (2295) | 0.998 |

#### SPRSIZE8  GPU sprite cost by size, 8-bit CLUT

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 8-bit sprite 8x8: CPU cycles per primitive | 93.22 | 93 (92.57) | 1.002 |
| 8-bit sprite 16x16: CPU cycles per primitive | 214.22 | 211 (209.27) | 0.986 |
| 8-bit sprite 24x24: CPU cycles per primitive | 390.05 | 395 (391.48) | 1.013 |
| 8-bit sprite 32x32: CPU cycles per primitive | 652.35 | 645 (638.90) | 0.988 |
| 8-bit sprite 48x48: CPU cycles per primitive | 3349 | 3342 (3311) | 0.998 |
| 8-bit sprite 64x64: CPU cycles per primitive | 7663 | 7631 (7561) | 0.996 |

#### GPUINFO  GP1(10h) read-back table

| Exact check | Pocket |
|---|---|
| GP1(10h) index 00h: GPUREAD after the command | matches |
| GP1(10h) index 01h: GPUREAD after the command | matches |
| GP1(10h) index 02h: GPUREAD after the command | matches |
| GP1(10h) index 03h: GPUREAD after the command | matches |
| GP1(10h) index 04h: GPUREAD after the command | matches |
| GP1(10h) index 05h: GPUREAD after the command | matches |
| GP1(10h) index 06h: GPUREAD after the command | matches |
| GP1(10h) index 07h: GPUREAD after the command | matches |
| GP1(10h) index 08h: GPUREAD after the command | matches |
| GP1(10h) index 09h: GPUREAD after the command | matches |
| GP1(10h) index 0Ah: GPUREAD after the command | matches |
| GP1(10h) index 0Bh: GPUREAD after the command | matches |
| GP1(10h) index 0Ch: GPUREAD after the command | matches |
| GP1(10h) index 0Dh: GPUREAD after the command | matches |
| GP1(10h) index 0Eh: GPUREAD after the command | matches |
| GP1(10h) index 0Fh: GPUREAD after the command | matches |

#### GPU07  Texture cache across fill / readback / upload / copy

| Exact check | Pocket |
|---|---|
| D1 after 01h: texel read back, K kept / C cleared | matches |
| D2 after fill: texel read back, K kept / C cleared | matches |
| D3 after C0h: texel read back, K kept / C cleared | matches |
| D4 after A0h: texel read back, K kept / C cleared | matches |
| D5 after 80h: texel read back, K kept / C cleared | matches |
| D6 after E1 page: texel read back, K kept / C cleared | matches |

#### GPUFIFO  GP0 words taken during a fill

| Exact check | Pocket |
|---|---|
| E6 mask 0: final GPUSTAT | **differs** |

### Geometry (GTE)

#### GTE digest: CRC of every command (seeded inputs)

| Exact check | Pocket |
|---|---|
| N | matches |
| regs | matches |
| RTPT | matches |
| OP | matches |
| DPCT | matches |
| *GTECRC: CRC32 of all 64 GTE registers after each command, N random states (seed* | |
| MVMVA | matches |
| MVMVA | matches |
| NCDS | matches |
| NCCS | matches |
| CDP | matches |
| NCT | matches |
| DCPL | matches |
| GPF | matches |
| GPL | matches |

#### GTE: full hardware register replay

| Exact check | Pocket |
|---|---|
| 0x01 RTPS differing registers | matches |
| 0x06 NCLIP differing registers | matches |
| 0x0c OP differing registers | matches |
| 0x10 DPCS differing registers | matches |
| 0x11 INTPL differing registers | matches |
| 0x12 MVMVA differing registers | matches |
| 0x13 NCDS differing registers | matches |
| 0x14 CDP differing registers | matches |
| 0x16 NCDT differing registers | matches |
| 0x1b NCCS differing registers | matches |
| 0x1c CC differing registers | matches |
| 0x1e NCS differing registers | matches |
| 0x20 NCT differing registers | matches |
| 0x28 SQR differing registers | matches |
| 0x29 DCPL differing registers | matches |
| 0x2a DPCT differing registers | matches |
| 0x2d AVSZ3 differing registers | matches |
| 0x2e AVSZ4 differing registers | matches |
| 0x30 RTPT differing registers | matches |
| 0x3d GPF differing registers | matches |
| 0x3e GPL differing registers | matches |
| 0x3f NCCT differing registers | matches |
| 0x40 --- differing registers | matches |

### Video decoder (MDEC)

#### MDEC probe v3: qscale 0, colour cells (hex)

| Exact check | Pocket |
|---|---|
| a2 row 0 | matches |
| a2 row d | matches |
| a3 row 0 | matches |
| a3 row d | matches |
| b2 row 0 | matches |
| b2 row d | matches |
| c2 row 0 | matches |
| c2 row d | matches |
| c3 row 0 | matches |
| c3 row d | matches |
| a1 row 0 | matches |
| a1 row 1 | matches |
| a1 row 2 | matches |
| a1 row 3 | matches |
| a2 row 0 | matches |
| a2 row 1 | matches |
| a2 row 2 | matches |
| a2 row 3 | matches |
| a2 row d | matches |
| a3 row 0 | matches |
| a3 row 1 | matches |
| a3 row 2 | matches |
| a3 row 3 | matches |
| a3 row d | matches |
| b1 row 0 | matches |
| b1 row 1 | matches |
| b1 row 2 | matches |
| b1 row 3 | matches |
| b1 row d | matches |
| b2 row 0 | matches |
| b2 row 1 | matches |
| b2 row 2 | matches |
| b2 row 3 | matches |
| b2 row d | matches |
| c1 row 0 | matches |
| c1 row 1 | matches |
| c1 row 2 | matches |
| c1 row 3 | matches |
| c1 row d | matches |
| c2 row 0 | matches |
| c2 row 1 | matches |
| c2 row 2 | matches |
| c2 row 3 | matches |
| c2 row d | matches |
| c3 row 0 | matches |
| c3 row 1 | matches |
| c3 row 2 | matches |
| c3 row 3 | matches |
| c3 row d | matches |
| Bc0 | matches |
| Bc1 | matches |
| Bc2 | matches |
| Bc3 | matches |
| *colour lines (probe v2 seed 1, 24-bit bytes / F 15-bit channels), d = minus wrap* | |
| Bcd | matches |
| Bf0 | matches |
| Bf1 | matches |
| Bf2 | matches |
| Bf3 | matches |
| Bfd | matches |
| Bk0 | matches |
| Bk1 | matches |
| Bk2 | matches |
| Bk3 | matches |
| Bkd | matches |
| Cc0 | matches |
| Cc1 | matches |
| Cc2 | matches |
| Cc3 | matches |
| Ccd | matches |
| Ce0 | matches |
| Ce1 | matches |
| Ce2 | matches |
| Ce3 | matches |
| Ced | matches |
| Ea0 | matches |
| Ea1 | matches |
| Ea2 | matches |
| Ea3 | matches |
| Ead | matches |
| Fe0 | matches |
| Fe1 | matches |
| Fe2 | matches |
| Fe3 | matches |
| Fed | matches |

#### MDECCOL  MDEC colour: Y Cb Cr DC sweep, 24- and 15-bit

| Exact check | Pocket |
|---|---|
| input 0 (Y 0 Cb 0 Cr 0) 24-bit RGB | matches |
| input 0 (Y 0 Cb 0 Cr 0) 15-bit channels | matches |
| input 0 (Y 0 Cb 0 Cr 0) nonuniform cells 24-bit | matches |
| input 0 (Y 0 Cb 0 Cr 0) nonuniform cells 15-bit | matches |
| input 1 (Y -480 Cb 0 Cr 0) 24-bit RGB | matches |
| input 1 (Y -480 Cb 0 Cr 0) 15-bit channels | matches |
| input 1 (Y -480 Cb 0 Cr 0) nonuniform cells 24-bit | matches |
| input 1 (Y -480 Cb 0 Cr 0) nonuniform cells 15-bit | matches |
| input 2 (Y 480 Cb 0 Cr 0) 24-bit RGB | matches |
| input 2 (Y 480 Cb 0 Cr 0) 15-bit channels | matches |
| input 2 (Y 480 Cb 0 Cr 0) nonuniform cells 24-bit | matches |
| input 2 (Y 480 Cb 0 Cr 0) nonuniform cells 15-bit | matches |
| input 3 (Y 0 Cb -64 Cr 0) 24-bit RGB | matches |
| input 3 (Y 0 Cb -64 Cr 0) 15-bit channels | matches |
| input 3 (Y 0 Cb -64 Cr 0) nonuniform cells 24-bit | matches |
| input 3 (Y 0 Cb -64 Cr 0) nonuniform cells 15-bit | matches |
| input 4 (Y 0 Cb 64 Cr 0) 24-bit RGB | matches |
| input 4 (Y 0 Cb 64 Cr 0) 15-bit channels | matches |
| input 4 (Y 0 Cb 64 Cr 0) nonuniform cells 24-bit | matches |
| input 4 (Y 0 Cb 64 Cr 0) nonuniform cells 15-bit | matches |
| input 5 (Y 0 Cb 0 Cr -64) 24-bit RGB | matches |
| input 5 (Y 0 Cb 0 Cr -64) 15-bit channels | matches |
| input 5 (Y 0 Cb 0 Cr -64) nonuniform cells 24-bit | matches |
| input 5 (Y 0 Cb 0 Cr -64) nonuniform cells 15-bit | matches |
| input 6 (Y 0 Cb 0 Cr 64) 24-bit RGB | matches |
| input 6 (Y 0 Cb 0 Cr 64) 15-bit channels | matches |
| input 6 (Y 0 Cb 0 Cr 64) nonuniform cells 24-bit | matches |
| input 6 (Y 0 Cb 0 Cr 64) nonuniform cells 15-bit | matches |
| input 7 (Y 480 Cb 300 Cr 0) 24-bit RGB | matches |
| input 7 (Y 480 Cb 300 Cr 0) 15-bit channels | matches |
| input 7 (Y 480 Cb 300 Cr 0) nonuniform cells 24-bit | matches |
| input 7 (Y 480 Cb 300 Cr 0) nonuniform cells 15-bit | matches |
| input 8 (Y 480 Cb 308 Cr 0) 24-bit RGB | matches |
| input 8 (Y 480 Cb 308 Cr 0) 15-bit channels | matches |
| input 8 (Y 480 Cb 308 Cr 0) nonuniform cells 24-bit | matches |
| input 8 (Y 480 Cb 308 Cr 0) nonuniform cells 15-bit | matches |
| input 9 (Y 480 Cb 316 Cr 0) 24-bit RGB | matches |
| input 9 (Y 480 Cb 316 Cr 0) 15-bit channels | matches |
| input 9 (Y 480 Cb 316 Cr 0) nonuniform cells 24-bit | matches |
| input 9 (Y 480 Cb 316 Cr 0) nonuniform cells 15-bit | matches |
| input 10 (Y -480 Cb -300 Cr 0) 24-bit RGB | matches |
| input 10 (Y -480 Cb -300 Cr 0) 15-bit channels | matches |
| input 10 (Y -480 Cb -300 Cr 0) nonuniform cells 24-bit | matches |
| input 10 (Y -480 Cb -300 Cr 0) nonuniform cells 15-bit | matches |
| input 11 (Y -480 Cb -308 Cr 0) 24-bit RGB | matches |
| input 11 (Y -480 Cb -308 Cr 0) 15-bit channels | matches |
| input 11 (Y -480 Cb -308 Cr 0) nonuniform cells 24-bit | matches |
| input 11 (Y -480 Cb -308 Cr 0) nonuniform cells 15-bit | matches |
| input 12 (Y -480 Cb -316 Cr 0) 24-bit RGB | matches |
| input 12 (Y -480 Cb -316 Cr 0) 15-bit channels | matches |
| input 12 (Y -480 Cb -316 Cr 0) nonuniform cells 24-bit | matches |
| input 12 (Y -480 Cb -316 Cr 0) nonuniform cells 15-bit | matches |
| input 13 (Y 480 Cb 0 Cr 380) 24-bit RGB | matches |
| input 13 (Y 480 Cb 0 Cr 380) 15-bit channels | matches |
| input 13 (Y 480 Cb 0 Cr 380) nonuniform cells 24-bit | matches |
| input 13 (Y 480 Cb 0 Cr 380) nonuniform cells 15-bit | matches |
| input 14 (Y 480 Cb 0 Cr 388) 24-bit RGB | matches |
| input 14 (Y 480 Cb 0 Cr 388) 15-bit channels | matches |
| input 14 (Y 480 Cb 0 Cr 388) nonuniform cells 24-bit | matches |
| input 14 (Y 480 Cb 0 Cr 388) nonuniform cells 15-bit | matches |
| input 15 (Y 480 Cb 0 Cr 396) 24-bit RGB | matches |
| input 15 (Y 480 Cb 0 Cr 396) 15-bit channels | matches |
| input 15 (Y 480 Cb 0 Cr 396) nonuniform cells 24-bit | matches |
| input 15 (Y 480 Cb 0 Cr 396) nonuniform cells 15-bit | matches |
| input 16 (Y -480 Cb 0 Cr -380) 24-bit RGB | matches |
| input 16 (Y -480 Cb 0 Cr -380) 15-bit channels | matches |
| input 16 (Y -480 Cb 0 Cr -380) nonuniform cells 24-bit | matches |
| input 16 (Y -480 Cb 0 Cr -380) nonuniform cells 15-bit | matches |
| input 17 (Y -480 Cb 0 Cr -388) 24-bit RGB | matches |
| input 17 (Y -480 Cb 0 Cr -388) 15-bit channels | matches |
| input 17 (Y -480 Cb 0 Cr -388) nonuniform cells 24-bit | matches |
| input 17 (Y -480 Cb 0 Cr -388) nonuniform cells 15-bit | matches |
| input 18 (Y -480 Cb 0 Cr -396) 24-bit RGB | matches |
| input 18 (Y -480 Cb 0 Cr -396) 15-bit channels | matches |
| input 18 (Y -480 Cb 0 Cr -396) nonuniform cells 24-bit | matches |
| input 18 (Y -480 Cb 0 Cr -396) nonuniform cells 15-bit | matches |
| input 19 (Y 0 Cb 64 Cr -64) 24-bit RGB | matches |
| input 19 (Y 0 Cb 64 Cr -64) 15-bit channels | matches |
| input 19 (Y 0 Cb 64 Cr -64) nonuniform cells 24-bit | matches |
| input 19 (Y 0 Cb 64 Cr -64) nonuniform cells 15-bit | matches |
| input 20 (Y 0 Cb -64 Cr 64) 24-bit RGB | matches |
| input 20 (Y 0 Cb -64 Cr 64) 15-bit channels | matches |
| input 20 (Y 0 Cb -64 Cr 64) nonuniform cells 24-bit | matches |
| input 20 (Y 0 Cb -64 Cr 64) nonuniform cells 15-bit | matches |

#### MDECDEP  MDEC depth of a pending block after a new command

| Exact check | Pocket |
|---|---|
| B0: status before word 192 | matches |
| B0: end status | matches |
| B0: ok / HANG | matches |
| B0: output words read when B's command went in | **differs** |
| B0: output words read when B's last word went in | **differs** |
| B0 chunk 0: status | matches |
| B0 chunk 0: word 0 | matches |
| B0 chunk 0: word 1 | matches |
| B0 chunk 0: word 2 | matches |
| B0 chunk 0: uniform U/N | matches |
| B0 chunk 1: status | matches |
| B0 chunk 1: word 0 | matches |
| B0 chunk 1: word 1 | matches |
| B0 chunk 1: word 2 | matches |
| B0 chunk 1: uniform U/N | matches |
| B0 chunk 2: status | matches |
| B0 chunk 2: word 0 | matches |
| B0 chunk 2: word 1 | matches |
| B0 chunk 2: word 2 | matches |
| B0 chunk 2: uniform U/N | matches |
| B0 chunk 3: status | matches |
| B0 chunk 3: word 0 | matches |
| B0 chunk 3: word 1 | matches |
| B0 chunk 3: word 2 | matches |
| B0 chunk 3: uniform U/N | matches |
| B0 chunk 4: status | matches |
| B0 chunk 4: word 0 | matches |
| B0 chunk 4: word 1 | matches |
| B0 chunk 4: word 2 | matches |
| B0 chunk 4: uniform U/N | matches |
| B0 chunk 5: status | matches |
| B0 chunk 5: word 0 | matches |
| B0 chunk 5: word 1 | matches |
| B0 chunk 5: word 2 | matches |
| B0 chunk 5: uniform U/N | matches |
| B0 chunk 6: status | matches |
| B0 chunk 6: word 0 | matches |
| B0 chunk 6: word 1 | matches |
| B0 chunk 6: word 2 | matches |
| B0 chunk 6: uniform U/N | matches |
| B0 chunk 7: status | matches |
| B0 chunk 7: word 0 | matches |
| B0 chunk 7: word 1 | matches |
| B0 chunk 7: word 2 | matches |
| B0 chunk 7: uniform U/N | matches |
| B0 chunk 8: status | matches |
| B0 chunk 8: word 0 | matches |
| B0 chunk 8: word 1 | matches |
| B0 chunk 8: word 2 | matches |
| B0 chunk 8: uniform U/N | matches |
| B0 chunk 9: status | **differs** |
| B0 chunk 9: word 0 | matches |
| B0 chunk 9: word 1 | matches |
| B0 chunk 9: word 2 | matches |
| B0 chunk 9: uniform U/N | matches |
| B0 chunk 10: status | matches |
| B0 chunk 10: word 0 | matches |
| B0 chunk 10: word 1 | matches |
| B0 chunk 10: word 2 | matches |
| B0 chunk 10: uniform U/N | matches |
| B0 chunk 11: status | matches |
| B0 chunk 11: word 0 | matches |
| B0 chunk 11: word 1 | matches |
| B0 chunk 11: word 2 | matches |
| B0 chunk 11: uniform U/N | matches |
| B1: status before word 192 | matches |
| B1: end status | matches |
| B1: ok / HANG | matches |
| B1: output words read when B's command went in | **differs** |
| B1: output words read when B's last word went in | **differs** |
| B1 chunk 0: status | matches |
| B1 chunk 0: word 0 | matches |
| B1 chunk 0: word 1 | matches |
| B1 chunk 0: word 2 | matches |
| B1 chunk 0: uniform U/N | matches |
| B1 chunk 1: status | matches |
| B1 chunk 1: word 0 | matches |
| B1 chunk 1: word 1 | matches |
| B1 chunk 1: word 2 | matches |
| B1 chunk 1: uniform U/N | matches |
| B1 chunk 2: status | matches |
| B1 chunk 2: word 0 | matches |
| B1 chunk 2: word 1 | matches |
| B1 chunk 2: word 2 | matches |
| B1 chunk 2: uniform U/N | matches |
| B1 chunk 3: status | **differs** |
| B1 chunk 3: word 0 | matches |
| B1 chunk 3: word 1 | matches |
| B1 chunk 3: word 2 | matches |
| B1 chunk 3: uniform U/N | matches |
| B1 chunk 4: status | matches |
| B1 chunk 4: word 0 | matches |
| B1 chunk 4: word 1 | matches |
| B1 chunk 4: word 2 | matches |
| B1 chunk 4: uniform U/N | matches |
| B1 chunk 5: status | matches |
| B1 chunk 5: word 0 | matches |
| B1 chunk 5: word 1 | matches |
| B1 chunk 5: word 2 | matches |
| B1 chunk 5: uniform U/N | matches |
| B1 chunk 6: status | matches |
| B1 chunk 6: word 0 | matches |
| B1 chunk 6: word 1 | matches |
| B1 chunk 6: word 2 | matches |
| B1 chunk 6: uniform U/N | matches |
| B1 chunk 7: status | matches |
| B1 chunk 7: word 0 | matches |
| B1 chunk 7: word 1 | matches |
| B1 chunk 7: word 2 | matches |
| B1 chunk 7: uniform U/N | matches |
| B1 chunk 8: status | matches |
| B1 chunk 8: word 0 | matches |
| B1 chunk 8: word 1 | matches |
| B1 chunk 8: word 2 | matches |
| B1 chunk 8: uniform U/N | matches |
| B1 chunk 9: status | **differs** |
| B1 chunk 9: word 0 | matches |
| B1 chunk 9: word 1 | matches |
| B1 chunk 9: word 2 | matches |
| B1 chunk 9: uniform U/N | matches |
| B1 chunk 10: status | matches |
| B1 chunk 10: word 0 | matches |
| B1 chunk 10: word 1 | matches |
| B1 chunk 10: word 2 | matches |
| B1 chunk 10: uniform U/N | matches |
| B1 chunk 11: status | matches |
| B1 chunk 11: word 0 | matches |
| B1 chunk 11: word 1 | matches |
| B1 chunk 11: word 2 | matches |
| B1 chunk 11: uniform U/N | matches |
| C: status before word 192 | matches |
| C: end status | matches |
| C: ok / HANG | matches |
| C: output words read when B's command went in | matches |
| C: output words read when B's last word went in | matches |
| C chunk 0: status | matches |
| C chunk 0: word 0 | matches |
| C chunk 0: word 1 | matches |
| C chunk 0: word 2 | matches |
| C chunk 0: uniform U/N | matches |
| C chunk 1: status | matches |
| C chunk 1: word 0 | matches |
| C chunk 1: word 1 | matches |
| C chunk 1: word 2 | matches |
| C chunk 1: uniform U/N | matches |
| C chunk 2: status | matches |
| C chunk 2: word 0 | matches |
| C chunk 2: word 1 | matches |
| C chunk 2: word 2 | matches |
| C chunk 2: uniform U/N | matches |
| C chunk 3: status | **differs** |
| C chunk 3: word 0 | matches |
| C chunk 3: word 1 | matches |
| C chunk 3: word 2 | matches |
| C chunk 3: uniform U/N | matches |
| C chunk 4: status | matches |
| C chunk 4: word 0 | matches |
| C chunk 4: word 1 | matches |
| C chunk 4: word 2 | matches |
| C chunk 4: uniform U/N | matches |
| C chunk 5: status | matches |
| C chunk 5: word 0 | matches |
| C chunk 5: word 1 | matches |
| C chunk 5: word 2 | matches |
| C chunk 5: uniform U/N | matches |
| C chunk 6: status | matches |
| C chunk 6: word 0 | matches |
| C chunk 6: word 1 | matches |
| C chunk 6: word 2 | matches |
| C chunk 6: uniform U/N | matches |
| C chunk 7: status | matches |
| C chunk 7: word 0 | matches |
| C chunk 7: word 1 | matches |
| C chunk 7: word 2 | matches |
| C chunk 7: uniform U/N | matches |
| C chunk 8: status | matches |
| C chunk 8: word 0 | matches |
| C chunk 8: word 1 | matches |
| C chunk 8: word 2 | matches |
| C chunk 8: uniform U/N | matches |
| C chunk 9: status | **differs** |
| C chunk 9: word 0 | matches |
| C chunk 9: word 1 | matches |
| C chunk 9: word 2 | matches |
| C chunk 9: uniform U/N | matches |
| C chunk 10: status | matches |
| C chunk 10: word 0 | matches |
| C chunk 10: word 1 | matches |
| C chunk 10: word 2 | matches |
| C chunk 10: uniform U/N | matches |
| C chunk 11: status | matches |
| C chunk 11: word 0 | matches |
| C chunk 11: word 1 | matches |
| C chunk 11: word 2 | matches |
| C chunk 11: uniform U/N | matches |
| C chunk 12: status | matches |
| C chunk 12: word 0 | matches |
| C chunk 12: word 1 | matches |
| C chunk 12: word 2 | matches |
| C chunk 12: uniform U/N | matches |
| C chunk 13: status | matches |
| C chunk 13: word 0 | matches |
| C chunk 13: word 1 | matches |
| C chunk 13: word 2 | matches |
| C chunk 13: uniform U/N | matches |
| C chunk 14: status | **differs** |
| C chunk 14: word 0 | matches |
| C chunk 14: word 1 | matches |
| C chunk 14: word 2 | matches |
| C chunk 14: uniform U/N | matches |
| C chunk 15: status | **differs** |
| C chunk 15: word 0 | matches |
| C chunk 15: word 1 | matches |
| C chunk 15: word 2 | matches |
| C chunk 15: uniform U/N | matches |

#### MIXLOAD  MDEC DMA decodes under CD + GPU + SPU DMA load

| Exact check | Pocket |
|---|---|
| M0 B 24 u bs32: DMA1 words | matches |
| M0 B 24 u bs32: CRC-32 unloaded | matches |
| M0 B 24 u bs32: loaded decodes that differed | matches |
| M1 B 24 u bs192: DMA1 words | matches |
| M2 B 24 s bs32: DMA1 words | matches |
| M2 B 24 s bs32: loaded decodes that differed | matches |
| M3 B 24 s bs192: DMA1 words | matches |
| M4 B 15 u bs32: DMA1 words | matches |
| M4 B 15 u bs32: CRC-32 unloaded | matches |
| M4 B 15 u bs32: loaded decodes that differed | matches |
| M5 B 15 u bs128: DMA1 words | matches |
| M6 B 15 s bs32: DMA1 words | matches |
| M6 B 15 s bs32: loaded decodes that differed | matches |
| M7 B 15 s bs128: DMA1 words | matches |
| M8 C 24 u bs32: DMA1 words | matches |
| M8 C 24 u bs32: CRC-32 unloaded | matches |
| M8 C 24 u bs32: loaded decodes that differed | matches |
| M9 C 24 u bs192: DMA1 words | matches |
| M10 C 24 s bs32: DMA1 words | matches |
| M10 C 24 s bs32: loaded decodes that differed | matches |
| M11 C 24 s bs192: DMA1 words | matches |
| M12 C 15 u bs32: DMA1 words | matches |
| M12 C 15 u bs32: CRC-32 unloaded | matches |
| M12 C 15 u bs32: loaded decodes that differed | matches |
| M13 C 15 u bs128: DMA1 words | matches |
| M14 C 15 s bs32: DMA1 words | matches |
| M14 C 15 s bs32: loaded decodes that differed | matches |
| M15 C 15 s bs128: DMA1 words | matches |
| M16 E 24 u bs32: DMA1 words | matches |
| M16 E 24 u bs32: CRC-32 unloaded | matches |
| M16 E 24 u bs32: loaded decodes that differed | matches |
| M17 E 24 u bs192: DMA1 words | matches |
| M18 E 24 s bs32: DMA1 words | matches |
| M18 E 24 s bs32: loaded decodes that differed | matches |
| M19 E 24 s bs192: DMA1 words | matches |
| M20 E 15 u bs32: DMA1 words | matches |
| M20 E 15 u bs32: CRC-32 unloaded | matches |
| M20 E 15 u bs32: loaded decodes that differed | matches |
| M21 E 15 u bs128: DMA1 words | matches |
| M22 E 15 s bs32: DMA1 words | matches |
| M22 E 15 s bs32: loaded decodes that differed | matches |
| M23 E 15 s bs128: DMA1 words | matches |
| M24 F 24 u bs32: DMA1 words | matches |
| M24 F 24 u bs32: CRC-32 unloaded | matches |
| M24 F 24 u bs32: loaded decodes that differed | matches |
| M25 F 24 u bs192: DMA1 words | matches |
| M26 F 24 s bs32: DMA1 words | matches |
| M26 F 24 s bs32: loaded decodes that differed | matches |
| M27 F 24 s bs192: DMA1 words | matches |
| M28 F 15 u bs32: DMA1 words | matches |
| M28 F 15 u bs32: CRC-32 unloaded | matches |
| M28 F 15 u bs32: loaded decodes that differed | matches |
| M29 F 15 u bs128: DMA1 words | matches |
| M30 F 15 s bs32: DMA1 words | matches |
| M30 F 15 s bs32: loaded decodes that differed | matches |
| M31 F 15 s bs128: DMA1 words | matches |
| zigzag qscale 0: row 0 pixel 0 | matches |
| zigzag qscale 0: row 0 pixel 1 | matches |
| zigzag qscale 0: row 0 pixel 2 | matches |
| zigzag qscale 0: row 0 pixel 3 | matches |
| zigzag qscale 0: row 0 pixel 4 | matches |
| zigzag qscale 0: row 0 pixel 5 | matches |
| zigzag qscale 0: row 0 pixel 6 | matches |
| zigzag qscale 0: row 0 pixel 7 | matches |
| zigzag qscale 0: column 0 pixel 0 | matches |
| zigzag qscale 0: column 0 pixel 1 | matches |
| zigzag qscale 0: column 0 pixel 2 | matches |
| zigzag qscale 0: column 0 pixel 3 | matches |
| zigzag qscale 0: column 0 pixel 4 | matches |
| zigzag qscale 0: column 0 pixel 5 | matches |
| zigzag qscale 0: column 0 pixel 6 | matches |
| zigzag qscale 0: column 0 pixel 7 | matches |
| zigzag qscale 0: CRC-32 of 16 words | matches |

### Sound (SPU)

#### SPU v3: FIFO, IRQ hit, ENVX, capture period, ENDX

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| *4 capture buffer half flag (SPUSTAT.11): toggle period, sysclk, 4 periods* | | | |
| SPUSTAT.11 toggle period | 196608 | 196608 | 1.000 |
| *5 ENDX: KON -> ENDX bit 0 set, sysclk (x8), min/median/max of 5* | | | |
| blocks 1 end flag 1, pitch | 17568 | 17600 | 1.002 |
| blocks 2 end flag 1, pitch | 39120 | 39104 | 1.000 |
| blocks 4 end flag 1, pitch | 82112 | 82112 | 1.000 |
| *6 PMON: voice 1 (2 blocks, pitch 1000) modulated by voice 0; KON1 -> ENDX bit 1,* | | | |
| PMON off (control) | 39032 | 39064 | 1.001 |
| PMON, voice 0 +0x2000 | 32896 | 32920 | 1.001 |
| PMON, voice 0 -0x2000 | 49784 | 49824 | 1.001 |

| Exact check | Pocket |
|---|---|
| SPU_DELAY | matches |
| *1 FIFO across Stop: 4 halfwords A500-A503, step, Manual Write; SPU RAM 0x2000 re* | |
| FIFO in Stop, Manual Write | matches |
| FIFO, Stop again + address | matches |
| Manual Write 1 hw, Stop, 3 more | matches |

#### SPUNOISE  SPU noise rate, readback self-test and control voice

| Exact check | Pocket |
|---|---|
| readback plain read: offset of 0x4000 | matches |
| readback plain read: halfword sum | **differs** |
| readback plain read: first 8 halfwords | matches |
| readback after 4-word warm-up: offset of 0x4000 | matches |
| readback after 4-word warm-up: first 8 halfwords | matches |

#### SPURD  SPU RAM read path: Read mode, DMA4 reads and restarts

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| mode bits = Read, start delay 0 | 699 | 697 | 0.997 |
| mode bits = Read, start delay 193 | 521 | 550 | 1.056 |
| mode bits = Read, start delay 386 | 329 | 326 | 0.991 |
| mode bits = Read, start delay 579 | 137 | 134 | 0.978 |
| second same address A BA1 BS1: DMA | 37 | 23 | 0.622 |
| second new address B BA1 BS1: DMA | 37 | 23 | 0.622 |
| second same address A BA4 BS1: DMA | 366 | 394 | 1.077 |
| second new address B BA4 BS1: DMA | 372 | 332 | 0.892 |
| read restart after mode #1: mode echo | 718 | 722 | 1.006 |
| read restart after mode #1: DMA | 172 | 208 | 1.209 |
| read restart after idle #1: mode echo | 752 | 749 | 0.996 |
| read restart after idle #1: DMA | 134 | 136 | 1.015 |
| read restart after mode #2: mode echo | 752 | 749 | 0.996 |
| read restart after mode #2: DMA | 175 | 212 | 1.211 |
| read restart after idle #2: mode echo | 752 | 749 | 0.996 |
| read restart after idle #2: DMA | 134 | 174 | 1.299 |

| Exact check | Pocket |
|---|---|
| BUSY high, start delay 0 | matches |
| BUSY high, start delay 193 | matches |
| BUSY high, start delay 386 | matches |
| BUSY high, start delay 579 | matches |
| BUSY low after high, start delay 0 | matches |
| BUSY low after high, start delay 193 | matches |
| BUSY low after high, start delay 386 | matches |
| BUSY low after high, start delay 579 | matches |
| mode echo BA1 BS1: SPUSTAT | matches |
| mode echo BA1 BS1: halfword 1 | matches |
| mode echo BA1 BS1: halfword 2 | matches |
| mode echo BA1 BS1: halfword 3 | matches |
| mode echo BA1 BS1: halfword 4 | matches |
| mode echo BA1 BS1: halfword 5 | matches |
| mode echo BA1 BS1: halfword 6 | matches |
| mode echo BA1 BS1: halfword 7 | matches |
| mode echo BA1 BS1: halfword 8 | matches |
| after BUSY low BA1 BS1: SPUSTAT | matches |
| after BUSY low BA1 BS1: halfword 1 | matches |
| after BUSY low BA1 BS1: halfword 2 | matches |
| after BUSY low BA1 BS1: halfword 3 | matches |
| after BUSY low BA1 BS1: halfword 4 | matches |
| after BUSY low BA1 BS1: halfword 5 | matches |
| after BUSY low BA1 BS1: halfword 6 | matches |
| after BUSY low BA1 BS1: halfword 7 | matches |
| after BUSY low BA1 BS1: halfword 8 | matches |
| second same address A BA1 BS1: SPUSTAT | matches |
| second same address A BA1 BS1: halfword 1 | matches |
| second same address A BA1 BS1: halfword 2 | matches |
| second same address A BA1 BS1: halfword 3 | matches |
| second same address A BA1 BS1: halfword 4 | matches |
| second same address A BA1 BS1: halfword 5 | matches |
| second same address A BA1 BS1: halfword 6 | matches |
| second same address A BA1 BS1: halfword 7 | matches |
| second same address A BA1 BS1: halfword 8 | matches |
| second new address B BA1 BS1: SPUSTAT | matches |
| second new address B BA1 BS1: halfword 1 | matches |
| second new address B BA1 BS1: halfword 2 | matches |
| second new address B BA1 BS1: halfword 3 | matches |
| second new address B BA1 BS1: halfword 4 | matches |
| second new address B BA1 BS1: halfword 5 | matches |
| second new address B BA1 BS1: halfword 6 | matches |
| second new address B BA1 BS1: halfword 7 | matches |
| second new address B BA1 BS1: halfword 8 | matches |
| mode echo BA1 BS16: SPUSTAT | matches |
| mode echo BA1 BS16: halfword 1 | matches |
| mode echo BA1 BS16: halfword 2 | matches |
| mode echo BA1 BS16: halfword 3 | matches |
| mode echo BA1 BS16: halfword 4 | matches |
| mode echo BA1 BS16: halfword 5 | matches |
| mode echo BA1 BS16: halfword 6 | matches |
| mode echo BA1 BS16: halfword 7 | matches |
| mode echo BA1 BS16: halfword 8 | matches |
| mode echo BA4 BS1: SPUSTAT | matches |
| mode echo BA4 BS1: halfword 1 | matches |
| mode echo BA4 BS1: halfword 2 | matches |
| mode echo BA4 BS1: halfword 3 | matches |
| mode echo BA4 BS1: halfword 4 | matches |
| mode echo BA4 BS1: halfword 5 | matches |
| mode echo BA4 BS1: halfword 6 | matches |
| mode echo BA4 BS1: halfword 7 | matches |
| mode echo BA4 BS1: halfword 8 | matches |
| second same address A BA4 BS1: SPUSTAT | matches |
| second same address A BA4 BS1: halfword 1 | matches |
| second same address A BA4 BS1: halfword 2 | matches |
| second same address A BA4 BS1: halfword 3 | matches |
| second same address A BA4 BS1: halfword 4 | matches |
| second same address A BA4 BS1: halfword 5 | matches |
| second same address A BA4 BS1: halfword 6 | matches |
| second same address A BA4 BS1: halfword 7 | matches |
| second same address A BA4 BS1: halfword 8 | **differs** |
| second new address B BA4 BS1: SPUSTAT | matches |
| second new address B BA4 BS1: halfword 1 | matches |
| second new address B BA4 BS1: halfword 2 | matches |
| second new address B BA4 BS1: halfword 3 | matches |
| second new address B BA4 BS1: halfword 4 | matches |
| second new address B BA4 BS1: halfword 5 | matches |
| second new address B BA4 BS1: halfword 6 | matches |
| second new address B BA4 BS1: halfword 7 | matches |
| second new address B BA4 BS1: halfword 8 | **differs** |
| BA1 BS1 0 clocks after the echo: halfword 1 | matches |
| BA1 BS1 0 clocks after the echo: halfword 2 | matches |
| BA1 BS1 0 clocks after the echo: halfword 3 | matches |
| BA1 BS1 0 clocks after the echo: halfword 4 | matches |
| BA1 BS1 0 clocks after the echo: halfword 5 | matches |
| BA1 BS1 0 clocks after the echo: halfword 6 | matches |
| BA1 BS1 0 clocks after the echo: halfword 7 | matches |
| BA1 BS1 0 clocks after the echo: halfword 8 | matches |
| BA1 BS1 96 clocks after the echo: halfword 1 | matches |
| BA1 BS1 96 clocks after the echo: halfword 2 | matches |
| BA1 BS1 96 clocks after the echo: halfword 3 | matches |
| BA1 BS1 96 clocks after the echo: halfword 4 | matches |
| BA1 BS1 96 clocks after the echo: halfword 5 | matches |
| BA1 BS1 96 clocks after the echo: halfword 6 | matches |
| BA1 BS1 96 clocks after the echo: halfword 7 | matches |
| BA1 BS1 96 clocks after the echo: halfword 8 | matches |
| BA1 BS1 768 clocks after the echo: halfword 1 | matches |
| BA1 BS1 768 clocks after the echo: halfword 2 | matches |
| BA1 BS1 768 clocks after the echo: halfword 3 | matches |
| BA1 BS1 768 clocks after the echo: halfword 4 | matches |
| BA1 BS1 768 clocks after the echo: halfword 5 | matches |
| BA1 BS1 768 clocks after the echo: halfword 6 | matches |
| BA1 BS1 768 clocks after the echo: halfword 7 | matches |
| BA1 BS1 768 clocks after the echo: halfword 8 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 1 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 2 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 3 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 4 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 5 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 6 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 7 | matches |
| BA1 BS1 1536 clocks after the echo: halfword 8 | matches |
| BA1 BS16 0 clocks after the echo: halfword 1 | matches |
| BA1 BS16 0 clocks after the echo: halfword 2 | matches |
| BA1 BS16 0 clocks after the echo: halfword 3 | matches |
| BA1 BS16 0 clocks after the echo: halfword 4 | matches |
| BA1 BS16 0 clocks after the echo: halfword 5 | matches |
| BA1 BS16 0 clocks after the echo: halfword 6 | matches |
| BA1 BS16 0 clocks after the echo: halfword 7 | matches |
| BA1 BS16 0 clocks after the echo: halfword 8 | matches |
| BA1 BS16 96 clocks after the echo: halfword 1 | matches |
| BA1 BS16 96 clocks after the echo: halfword 2 | matches |
| BA1 BS16 96 clocks after the echo: halfword 3 | matches |
| BA1 BS16 96 clocks after the echo: halfword 4 | matches |
| BA1 BS16 96 clocks after the echo: halfword 5 | matches |
| BA1 BS16 96 clocks after the echo: halfword 6 | matches |
| BA1 BS16 96 clocks after the echo: halfword 7 | matches |
| BA1 BS16 96 clocks after the echo: halfword 8 | matches |
| BA1 BS16 768 clocks after the echo: halfword 1 | matches |
| BA1 BS16 768 clocks after the echo: halfword 2 | matches |
| BA1 BS16 768 clocks after the echo: halfword 3 | matches |
| BA1 BS16 768 clocks after the echo: halfword 4 | matches |
| BA1 BS16 768 clocks after the echo: halfword 5 | matches |
| BA1 BS16 768 clocks after the echo: halfword 6 | matches |
| BA1 BS16 768 clocks after the echo: halfword 7 | matches |
| BA1 BS16 768 clocks after the echo: halfword 8 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 1 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 2 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 3 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 4 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 5 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 6 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 7 | matches |
| BA1 BS16 1536 clocks after the echo: halfword 8 | matches |
| read restart after mode #1: SPUSTAT first/armed | matches |
| read restart after idle #1: SPUSTAT first/armed | matches |
| read restart after mode #2: SPUSTAT first/armed | matches |
| read restart after idle #2: SPUSTAT first/armed | matches |

### CD drive

#### CDTIME  Command ACK and sector timings

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| Init ACK | 69896 | 69930 | 1.000 |
| Init complete | 4369768 | 5594348 | 1.280 |
| Nop (GetStat) ACK | 39000 | 39084 | 1.002 |
| Mute ACK | 44400 | 44485 | 1.002 |
| Demute ACK | 46800 | 46885 | 1.002 |
| Setloc ACK | 58000 | 58097 | 1.002 |
| Setmode ACK | 44200 | 44299 | 1.002 |
| *2* | | | |
| Setloc ACK | 43864 | 53508 | 1.220 |
| ReadN ACK | 43568 | 34016 | 0.781 |
| First sector | 4030000 | 4459280 | 1.107 |
| Next sectors | 451240 | 451470 | 1.001 |
| Pause ACK | 40200 | 40376 | 1.004 |
| Pause complete | 3790000 | 3755840 | 0.991 |
| *3* | | | |
| Setloc ACK | 38116 | 42084 | 1.104 |
| *2* | | | |
| ReadN ACK | 60024 | 51864 | 0.864 |
| First sector | 19790000 | 18112768 | 0.915 |
| Next sectors | 225510 | 225679 | 1.001 |
| Pause ACK | 40200 | 40336 | 1.003 |
| Pause complete | 1910000 | 1899900 | 0.995 |

#### CDPHASE  Pause IRQ order and seek phase

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| Pause #1 +0 ms INT2 clocks | 3818768 | 3796216 | 0.994 |
| Pause #2 +0 ms INT2 clocks | 3796296 | 3796232 | 1.000 |

| Exact check | Pocket |
|---|---|
| Pause #1 +0 ms INT3 status | matches |
| Pause #1 +0 ms INT2 order | matches |
| Pause #1 +1 ms INT3 status | matches |
| Pause #1 +1 ms GetStat status | matches |
| Pause #1 +1 ms INT2 order | matches |
| Pause #1 +100 ms INT3 status | matches |
| Pause #1 +100 ms GetStat status | matches |
| Pause #1 +100 ms INT2 order | matches |
| Pause #1 +106 ms INT3 status | matches |
| Pause #1 +106 ms GetStat status | matches |
| Pause #1 +106 ms INT2 order | matches |
| Pause #1 +107 ms INT3 status | matches |
| Pause #1 +107 ms GetStat status | matches |
| Pause #1 +107 ms INT2 order | matches |
| Pause #1 +108 ms INT3 status | matches |
| Pause #1 +108 ms GetStat status | matches |
| Pause #1 +109 ms INT3 status | matches |
| Pause #1 +109 ms GetStat status | matches |
| Pause #1 +109 ms INT2 order | matches |
| Pause #1 +110 ms INT3 status | matches |
| Pause #1 +110 ms GetStat status | matches |
| Pause #1 +110 ms INT2 order | matches |
| Pause #1 +111 ms INT3 status | matches |
| Pause #1 +111 ms GetStat status | matches |
| Pause #1 +111 ms INT2 order | matches |
| Pause #1 +112 ms INT3 status | matches |
| Pause #1 +112 ms GetStat status | matches |
| Pause #1 +112 ms INT2 order | matches |
| Pause #2 +112 ms INT3 status | matches |
| Pause #2 +112 ms GetStat status | matches |
| Pause #2 +112 ms INT2 order | matches |
| Pause #2 +111 ms INT3 status | matches |
| Pause #2 +111 ms GetStat status | matches |
| Pause #2 +111 ms INT2 order | matches |
| Pause #2 +110 ms INT3 status | matches |
| Pause #2 +110 ms GetStat status | matches |
| Pause #2 +110 ms INT2 order | matches |
| Pause #2 +109 ms INT3 status | matches |
| Pause #2 +109 ms GetStat status | matches |
| Pause #2 +109 ms INT2 order | matches |
| Pause #2 +108 ms INT3 status | matches |
| Pause #2 +108 ms GetStat status | matches |
| Pause #2 +107 ms INT3 status | matches |
| Pause #2 +107 ms GetStat status | matches |
| Pause #2 +107 ms INT2 order | matches |
| Pause #2 +106 ms INT3 status | matches |
| Pause #2 +106 ms GetStat status | matches |
| Pause #2 +106 ms INT2 order | matches |
| Pause #2 +100 ms INT3 status | matches |
| Pause #2 +100 ms GetStat status | matches |
| Pause #2 +100 ms INT2 order | matches |
| Pause #2 +1 ms INT3 status | matches |
| Pause #2 +1 ms GetStat status | matches |
| Pause #2 +1 ms INT2 order | matches |
| Pause #2 +0 ms INT3 status | matches |
| Pause #2 +0 ms INT2 order | matches |
| Phase 0 R 8 ACK status | matches |
| Phase 0 R 8 done status | matches |
| Phase 0 R 8 sector header | matches |
| Phase 0 R 24 ACK status | matches |
| Phase 0 R 24 done status | matches |
| Phase 0 R 24 sector header | matches |
| Phase 0 R 40 ACK status | matches |
| Phase 0 R 40 done status | matches |
| Phase 0 R 40 sector header | matches |
| Phase 0 R 80 ACK status | matches |
| Phase 0 R 80 done status | matches |
| Phase 0 R 80 sector header | matches |
| Phase 0 R -40 ACK status | matches |
| Phase 0 R -40 done status | matches |
| Phase 0 R -40 sector header | matches |
| Phase 0 S 40 ACK status | matches |
| Phase 0 S 40 done status | matches |
| Phase 1 R 8 ACK status | matches |
| Phase 1 R 8 done status | matches |
| Phase 1 R 8 sector header | matches |
| Phase 1 R 24 ACK status | matches |
| Phase 1 R 24 done status | matches |
| Phase 1 R 24 sector header | matches |
| Phase 1 R 40 ACK status | matches |
| Phase 1 R 40 done status | matches |
| Phase 1 R 40 sector header | matches |
| Phase 1 R 80 ACK status | matches |
| Phase 1 R 80 done status | matches |
| Phase 1 R 80 sector header | matches |
| Phase 1 R -40 ACK status | matches |
| Phase 1 R -40 done status | matches |
| Phase 1 R -40 sector header | matches |
| Phase 1 S 40 ACK status | matches |
| Phase 1 S 40 done status | matches |
| Phase 2 R 8 ACK status | matches |
| Phase 2 R 8 done status | matches |
| Phase 2 R 8 sector header | matches |
| Phase 2 R 24 ACK status | matches |
| Phase 2 R 24 done status | matches |
| Phase 2 R 24 sector header | matches |
| Phase 2 R 40 ACK status | matches |
| Phase 2 R 40 done status | matches |
| Phase 2 R 40 sector header | matches |
| Phase 2 R 80 ACK status | matches |
| Phase 2 R 80 done status | matches |
| Phase 2 R 80 sector header | matches |
| Phase 2 R -40 ACK status | matches |
| Phase 2 R -40 done status | matches |
| Phase 2 R -40 sector header | matches |
| Phase 2 S 40 ACK status | matches |
| Phase 2 S 40 done status | matches |
| Phase 3 R 8 ACK status | matches |
| Phase 3 R 8 done status | matches |
| Phase 3 R 8 sector header | matches |
| Phase 3 R 24 ACK status | matches |
| Phase 3 R 24 done status | matches |
| Phase 3 R 24 sector header | matches |
| Phase 3 R 40 ACK status | matches |
| Phase 3 R 40 done status | matches |
| Phase 3 R 40 sector header | matches |
| Phase 3 R 80 ACK status | matches |
| Phase 3 R 80 done status | matches |
| Phase 3 R 80 sector header | matches |
| Phase 3 R -40 ACK status | matches |
| Phase 3 R -40 done status | matches |
| Phase 3 R -40 sector header | matches |
| Phase 3 S 40 ACK status | matches |
| Phase 3 S 40 done status | matches |

### DMA

#### LOADMIX v1.2: timings under load (MDEC, DMA IRQ fixed)

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| GPU only (no CPU loop) / GPU VSync->DMA2 done | 98873 | 91808 | 0.929 |
| GPU only (no CPU loop) / GPU VSync->idle | 99407 | 92291 | 0.928 |
| GPU only (no CPU loop) / OTC | 1146 | 1156 | 1.009 |
| CPU alone / CPU pass length (sysclk x100) | 39.40 | 38.14 | 0.968 |
| CPU-IO (I_STAT, CD stat) / CPU pass length (sysclk x100) | 64.47 | 63.94 | 0.992 |
| +GPU / CPU pass length (sysclk x100) | 39.90 | 38.82 | 0.973 |
| +GPU / GPU VSync->DMA2 done | 99270 | 91571 | 0.922 |
| +GPU / GPU VSync->idle | 100194 | 92434 | 0.923 |
| +GPU / OTC | 1145 | 1156 | 1.010 |
| +CD 2x / CPU pass length (sysclk x100) | 49.82 | 48.31 | 0.970 |
| +CD 2x / CD INT1 interval | 225792 | 225792 | 1.000 |
| +CD 2x / CD entry->DMA3 done | 46371 | 46532 | 1.003 |
| +CD 2x / CD DMA3 585 words | 46195 | 46378 | 1.004 |
| +SPU / CPU pass length (sysclk x100) | 42.26 | 41.41 | 0.980 |
| +SPU / SPU 4KB block-set | 70778 | 70378 | 0.994 |
| +MDEC / CPU pass length (sysclk x100) | 42.39 | 41.26 | 0.973 |
| +MDEC / MDEC 16 MB in+out | 49855 | 49443 | 0.992 |
| ALL (2x) / CPU pass length (sysclk x100) | 58.17 | 58.22 | 1.001 |
| ALL (2x) / GPU VSync->DMA2 done | 122071 | 111361 | 0.912 |
| ALL (2x) / GPU VSync->idle | 123145 | 112782 | 0.916 |
| ALL (2x) / OTC | 1249 | 1259 | 1.008 |
| ALL (2x) / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL (2x) / CD entry->DMA3 done | 46610 | 46645 | 1.001 |
| ALL (2x) / CD DMA3 585 words | 46410 | 46471 | 1.001 |
| ALL (2x) / SPU 4KB block-set | 90642 | 88663 | 0.978 |
| ALL (2x) / MDEC 16 MB in+out | 61861 | 62038 | 1.003 |
| ALL-GPU / CPU pass length (sysclk x100) | 58.04 | 57.42 | 0.989 |
| ALL-GPU / CD INT1 interval | 225792 | 225791 | 1.000 |
| ALL-GPU / CD entry->DMA3 done | 46485 | 46634 | 1.003 |
| ALL-GPU / CD DMA3 585 words | 46293 | 46467 | 1.004 |
| ALL-GPU / SPU 4KB block-set | 88093 | 88387 | 1.003 |
| ALL-GPU / MDEC 16 MB in+out | 61636 | 61988 | 1.006 |
| ALL-CD / CPU pass length (sysclk x100) | 46.47 | 46.09 | 0.992 |
| ALL-CD / GPU VSync->DMA2 done | 100657 | 94255 | 0.936 |
| ALL-CD / GPU VSync->idle | 101683 | 95256 | 0.937 |
| ALL-CD / OTC | 1250 | 1257 | 1.006 |
| ALL-CD / SPU 4KB block-set | 72684 | 70616 | 0.972 |
| ALL-CD / MDEC 16 MB in+out | 49908 | 49538 | 0.993 |
| ALL-SPU / CPU pass length (sysclk x100) | 54.28 | 53.47 | 0.985 |
| ALL-SPU / GPU VSync->DMA2 done | 121510 | 109365 | 0.900 |
| ALL-SPU / GPU VSync->idle | 122561 | 110640 | 0.903 |
| ALL-SPU / OTC | 1177 | 1185 | 1.007 |
| ALL-SPU / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-SPU / CD entry->DMA3 done | 46572 | 46574 | 1.000 |
| ALL-SPU / CD DMA3 585 words | 46385 | 46416 | 1.001 |
| ALL-SPU / MDEC 16 MB in+out | 61838 | 62019 | 1.003 |
| ALL-MDEC / CPU pass length (sysclk x100) | 54.07 | 54.72 | 1.012 |
| ALL-MDEC / GPU VSync->DMA2 done | 119323 | 112280 | 0.941 |
| ALL-MDEC / GPU VSync->idle | 120368 | 113232 | 0.941 |
| ALL-MDEC / OTC | 1212 | 1228 | 1.013 |
| ALL-MDEC / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-MDEC / CD entry->DMA3 done | 46581 | 46602 | 1.000 |
| ALL-MDEC / CD DMA3 585 words | 46398 | 46446 | 1.001 |
| ALL-MDEC / SPU 4KB block-set | 89982 | 88506 | 0.984 |
| ALL-load (no RAM sw) / CPU pass length (sysclk x100) | 49.91 | 59.82 | 1.199 |
| ALL-load (no RAM sw) / GPU VSync->DMA2 done | 119992 | 114220 | 0.952 |
| ALL-load (no RAM sw) / GPU VSync->idle | 121940 | 115273 | 0.945 |
| ALL-load (no RAM sw) / OTC | 1245 | 1257 | 1.010 |
| ALL-load (no RAM sw) / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-load (no RAM sw) / CD entry->DMA3 done | 46550 | 46646 | 1.002 |
| ALL-load (no RAM sw) / CD DMA3 585 words | 46369 | 46471 | 1.002 |
| ALL-load (no RAM sw) / SPU 4KB block-set | 90033 | 88713 | 0.985 |
| ALL-load (no RAM sw) / MDEC 16 MB in+out | 61502 | 62062 | 1.009 |
| ALL-stores (4 RAM sw) / CPU pass length (sysclk x100) | 31.83 | 31.86 | 1.001 |
| ALL-stores (4 RAM sw) / GPU VSync->DMA2 done | 122305 | 115422 | 0.944 |
| ALL-stores (4 RAM sw) / GPU VSync->idle | 123691 | 116294 | 0.940 |
| ALL-stores (4 RAM sw) / OTC | 1246 | 1257 | 1.009 |
| ALL-stores (4 RAM sw) / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-stores (4 RAM sw) / CD entry->DMA3 done | 46627 | 46650 | 1.000 |
| ALL-stores (4 RAM sw) / CD DMA3 585 words | 46444 | 46474 | 1.001 |
| ALL-stores (4 RAM sw) / SPU 4KB block-set | 90159 | 89378 | 0.991 |
| ALL-stores (4 RAM sw) / MDEC 16 MB in+out | 61491 | 62074 | 1.009 |
| ALL-tie (DPCR 0x0BBBBBBB) / CPU pass length (sysclk x100) | 58.69 | 58.90 | 1.004 |
| ALL-tie (DPCR 0x0BBBBBBB) / GPU VSync->DMA2 done | 121455 | 113872 | 0.938 |
| ALL-tie (DPCR 0x0BBBBBBB) / GPU VSync->idle | 123046 | 114939 | 0.934 |
| ALL-tie (DPCR 0x0BBBBBBB) / OTC | 1242 | 1261 | 1.015 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD INT1 interval | 225792 | 225791 | 1.000 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD entry->DMA3 done | 46504 | 46651 | 1.003 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD DMA3 585 words | 46305 | 46467 | 1.003 |
| ALL-tie (DPCR 0x0BBBBBBB) / SPU 4KB block-set | 88012 | 88501 | 1.006 |
| ALL-tie (DPCR 0x0BBBBBBB) / MDEC 16 MB in+out | 61628 | 62153 | 1.009 |
| +CD 1x / CPU pass length (sysclk x100) | 43.83 | 43.18 | 0.985 |
| +CD 1x / CD INT1 interval | 451550 | 451584 | 1.000 |
| +CD 1x / CD entry->DMA3 done | 46365 | 46525 | 1.003 |
| +CD 1x / CD DMA3 585 words | 46194 | 46377 | 1.004 |
| +CD 1x / LBA steps 1/2/3+/repeat/back: | 163 | 163 (162) | 1.003 |
| ALL (1x) / CPU pass length (sysclk x100) | 52.38 | 52.21 | 0.997 |
| ALL (1x) / GPU VSync->DMA2 done | 111428 | 103201 | 0.926 |
| ALL (1x) / GPU VSync->idle | 112559 | 104636 | 0.930 |
| ALL (1x) / OTC | 1248 | 1262 | 1.011 |
| ALL (1x) / CD INT1 interval | 451495 | 451584 | 1.000 |
| ALL (1x) / CD entry->DMA3 done | 46644 | 46643 | 1.000 |
| ALL (1x) / CD DMA3 585 words | 46439 | 46471 | 1.001 |
| ALL (1x) / LBA steps 1/2/3+/repeat/back: | 164 | 163 (162) | 0.997 |
| ALL (1x) / SPU 4KB block-set | 81035 | 78630 | 0.970 |
| ALL (1x) / MDEC 16 MB in+out | 55482 | 55143 | 0.994 |

| Exact check | Pocket |
|---|---|
| LOADMIX v1.2: timings under load (sysclk; 120 frames per config after 10 warm-up / CD_DELAY | matches |
| LOADMIX v1.2: timings under load (sysclk; 120 frames per config after 10 warm-up / clock check: IRQ entries 15 | matches |
| DICR IRQ edge: 2nd completion while a flag is set (edge rule 1/0/1, core pulse 1 / 1 fresh: | matches |
| DICR IRQ edge: 2nd completion while a flag is set (edge rule 1/0/1, core pulse 1 / 2 flag left set: | matches |
| DICR IRQ edge: 2nd completion while a flag is set (edge rule 1/0/1, core pulse 1 / 3 after the ack: | matches |
| +MDEC / MDEC MD1 before setup | matches |
| ALL (2x) / MDEC MD1 before setup | matches |
| ALL-GPU / MDEC MD1 before setup | matches |
| ALL-CD / MDEC MD1 before setup | matches |
| ALL-SPU / MDEC MD1 before setup | matches |
| ALL-load (no RAM sw) / MDEC MD1 before setup | matches |
| ALL-stores (4 RAM sw) / MDEC MD1 before setup | matches |
| ALL-tie (DPCR 0x0BBBBBBB) / MDEC MD1 before setup | matches |
| ALL (1x) / MDEC MD1 before setup | matches |

#### SPUDMA2  DMA arbitration and sound RAM

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| sw + 0 nops, none | 4006 | 4005 | 1.000 |
| sw + 0 nops, self 0w | 13207 | 13432 | 1.017 |
| sw + 0 nops, self 4w | 11048 | 10706 | 0.969 |
| sw + 2 nops, none | 6004 | 6006 | 1.000 |
| sw + 2 nops, self 0w | 13202 | 13447 | 1.019 |
| sw + 2 nops, self 4w | 11048 | 10695 | 0.968 |
| sw + 4 nops, none | 8004 | 8006 | 1.000 |
| sw + 4 nops, self 0w | 13202 | 13491 | 1.022 |
| sw + 4 nops, self 4w | 11048 | 10704 | 0.969 |
| sw + 8 nops, none | 12004 | 12006 | 1.000 |
| sw + 8 nops, self 0w | 13215 | 14399 | 1.090 |
| sw + 8 nops, self 4w | 12011 | 12008 | 1.000 |
| sw + 12 nops, none | 16004 | 16006 | 1.000 |
| sw + 12 nops, self 0w | 16008 | 16006 | 1.000 |
| sw + 12 nops, self 4w | 16009 | 16014 | 1.000 |
| sw + 16 nops, none | 20004 | 20006 | 1.000 |
| sw + 16 nops, self 0w | 20010 | 20008 | 1.000 |
| sw + 16 nops, self 4w | 20004 | 20006 | 1.000 |
| lw/0 nops/sw, none | 14225 | 14267 | 1.003 |
| lw/0 nops/sw, self 0w | 25595 | 25721 | 1.005 |
| lw/0 nops/sw, self 4w | 25575 | 25628 | 1.002 |
| lw/2 nops/sw, none | 15069 | 15222 | 1.010 |
| lw/2 nops/sw, self 0w | 25607 | 25728 | 1.005 |
| lw/2 nops/sw, self 4w | 25575 | 25627 | 1.002 |
| lw/4 nops/sw, none | 15069 | 15205 | 1.009 |
| lw/4 nops/sw, self 0w | 25608 | 25798 | 1.007 |
| lw/4 nops/sw, self 4w | 25575 | 25621 | 1.002 |
| lw/8 nops/sw, none | 16004 | 17079 | 1.067 |
| lw/8 nops/sw, self 0w | 25607 | 25683 | 1.003 |
| lw/8 nops/sw, self 4w | 25575 | 25606 | 1.001 |
| scratchpad sw, self 4w | 4005 | 4007 | 1.000 |
| scratchpad sw, none | 4004 | 4005 | 1.000 |
| sw, none | 4006 | 4005 | 1.000 |
| sw, SPU BS16 BA16 | 4261 | 4197 | 0.985 |
| sw, GPU NOPs BS16 BA256 | 9323 | 9698 | 1.040 |
| sw, OTC 4096 | 4006 | 4005 | 1.000 |
| lw/sw, none | 14228 | 14249 | 1.001 |
| lw/sw, SPU BS16 BA16 | 15153 | 15346 | 1.013 |
| lw/sw, GPU NOPs BS16 BA256 | 18767 | 19521 | 1.040 |
| lw/sw, OTC 4096 | 14220 | 14264 | 1.003 |
| ALU, none | 4003 | 4003 | 1.000 |
| ALU, SPU BS16 BA16 | 3943 | 3941 | 0.999 |
| ALU, GPU NOPs BS16 BA256 | 4007 | 4008 | 1.000 |
| ALU, OTC 4096 | 6 | 6 | 1.000 |
| BA16 BS 1 tight | 976 | 967 | 0.991 |
| BA16 BS 1 sparse | 992 | 1011 | 1.019 |
| BA16 BS 2 tight | 1912 | 1934 | 1.012 |
| BA16 BS 2 sparse | 1912 | 1952 | 1.021 |
| BA16 BS 4 tight | 4244 | 4144 | 0.976 |
| BA16 BS 4 sparse | 4272 | 4137 | 0.968 |
| BA16 BS 16 tight | 16616 | 16686 | 1.004 |
| BA16 BS 16 sparse | 16615 | 16686 | 1.004 |
| BA1 after mode switch | 276 | 295 | 1.069 |
| BA1 after SPUSTAT busy clear | 198 | 261 | 1.318 |
| BA1 second, no mode switch | 71 | 72 | 1.014 |
| BA4 after mode switch | 422 | 535 | 1.268 |
| BA4 second, no mode switch | 396 | 509 | 1.285 |
| 16 empty nodes tight | 223 | 252 | 1.130 |
| 16 empty nodes sparse | 209 | 218 | 1.043 |
| 16 nodes x 4 NOPs tight | 388 | 358 | 0.923 |
| 16 nodes x 4 NOPs sparse | 397 | 371 | 0.935 |
| OT 1024 tight | 12170 | 12627 | 1.038 |
| OT 1024 sparse | 11734 | 11848 | 1.010 |

#### SPUDMA  SPU and GPU block/list timing

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| BA 1 BS 1 | 31 | 32 | 1.032 |
| BA 1 BS 2 | 35 | 36 | 1.029 |
| BA 1 BS 4 | 43 | 44 | 1.023 |
| BA 1 BS 8 | 59 | 60 | 1.017 |
| BA 1 BS 16 | 91 | 92 | 1.011 |
| BA 4 BS 1 | 184 | 186 | 1.011 |
| BA 4 BS 2 | 324 | 382 | 1.179 |
| BA 4 BS 4 | 867 | 856 | 0.987 |
| BA 4 BS 8 | 1683 | 1686 | 1.002 |
| BA 4 BS 16 | 3368 | 3399 | 1.009 |
| BA 16 BS 1 | 952 | 955 | 1.003 |
| BA 16 BS 2 | 1860 | 1918 | 1.031 |
| BA 16 BS 4 | 4220 | 4118 | 0.976 |
| BA 16 BS 8 | 8088 | 8216 | 1.016 |
| BA 16 BS 16 | 16592 | 16646 | 1.003 |
| read BA 1 BS 1 | 209 | 247 | 1.182 |
| read BA 1 BS 16 | 282 | 289 | 1.025 |
| read BA 16 BS 1 | 1139 | 1358 | 1.192 |
| read BA 16 BS 16 | 17015 | 15803 | 0.929 |
| k 0 N 1 | 43 | 44 | 1.023 |
| k 0 N 2 | 44 | 43 | 0.977 |
| k 0 N 4 | 64 | 61 | 0.953 |
| k 0 N 8 | 104 | 103 | 0.990 |
| k 0 N 16 | 184 | 187 | 1.016 |
| k 1 N 1 | 46 | 45 | 0.978 |
| k 1 N 2 | 50 | 48 | 0.960 |
| k 1 N 4 | 88 | 80 | 0.909 |
| k 1 N 8 | 146 | 144 | 0.986 |
| k 1 N 16 | 280 | 272 | 0.971 |
| k 2 N 1 | 53 | 45 | 0.849 |
| k 2 N 2 | 52 | 50 | 0.962 |
| k 2 N 4 | 86 | 88 | 1.023 |
| k 2 N 8 | 160 | 152 | 0.950 |
| k 2 N 16 | 290 | 292 | 1.007 |
| k 4 N 1 | 49 | 47 | 0.959 |
| k 4 N 2 | 56 | 54 | 0.964 |
| k 4 N 4 | 104 | 97 | 0.933 |
| k 4 N 8 | 170 | 168 | 0.988 |
| k 4 N 16 | 328 | 321 | 0.979 |
| NOPs BS 1 | 3089 | 3111 | 1.007 |
| NOPs BS 2 | 1572 | 1584 | 1.008 |
| NOPs BS 4 | 932 | 934 | 1.002 |
| NOPs BS 16 | 441 | 429 | 0.973 |
| NOPs BS 64 | 312 | 316 | 1.013 |
| A0 image BS 1 | 3089 | 3110 | 1.007 |
| A0 image BS 2 | 1573 | 1633 | 1.038 |
| A0 image BS 4 | 968 | 953 | 0.985 |
| A0 image BS 16 | 471 | 452 | 0.960 |
| A0 image BS 64 | 345 | 320 | 0.928 |
| OTC entries 256 | 294 | 293 | 0.997 |
| OTC entries 1024 | 1107 | 1116 | 1.008 |
| OT list entries 256 | 2646 | 2622 | 0.991 |
| OT list entries 1024 | 10500 | 10361 | 0.987 |

### Timers and interrupts

#### Timers: IRQ modes, flags, sync modes

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| *A IRQ modes: I_STAT rises over 1,500 x spin(64) (min med max of 9), sysclock sou* | | | |
| T0 | 1 | 1 | 1.000 |
| T0 | 1 | 1 | 1.000 |
| T1 | 1 | 1 | 1.000 |
| T1 | 1 | 1 | 1.000 |
| T2 | 1 | 1 | 1.000 |
| T2 | 1 | 1 | 1.000 |
| *T0 sysclock, window spin(4000)* | | | |
| sync mode 0 | 8994 | 8983 | 0.999 |
| sync mode 1 | 709 | 1101 | 1.553 |
| sync mode 3 | 10874 | 10798 | 0.993 |
| no sync | 11999 | 11996 | 1.000 |
| *T1 hblank, window spin(40000)* | | | |
| sync mode 0 | 55 | 55 | 1.000 |
| sync mode 1 | 55 | 56 | 1.018 |
| no sync | 55 | 56 | 1.018 |
| *T2 sysclock/8, window spin(4000)* | | | |
| sync mode 1 | 1500 | 1500 | 1.000 |
| sync mode 2 | 1500 | 1500 | 1.000 |
| no sync | 1500 | 1500 | 1.000 |
| *D counter after the target: reset@target (0x0058) vs free run (0x0050), target 0* | | | |
| T0 reset@tgt at IRQ | 27 | 28 | 1.037 |
| T0 reset@tgt after spin | 451 | 451 | 1.000 |
| T0 free run at IRQ | 1053 | 1054 | 1.001 |
| T0 free run after spin | 1477 | 1477 | 1.000 |
| T1 reset@tgt at IRQ | 27 | 26 | 0.963 |
| T1 reset@tgt after spin | 451 | 446 | 0.989 |
| T1 free run at IRQ | 1053 | 1052 | 0.999 |
| T1 free run after spin | 1477 | 1472 | 0.997 |
| T2 reset@tgt at IRQ | 27 | 26 | 0.963 |
| T2 reset@tgt after spin | 451 | 446 | 0.989 |
| T2 free run at IRQ | 1053 | 1056 | 1.003 |
| T2 free run after spin | 1477 | 1477 | 1.000 |

| Exact check | Pocket |
|---|---|
| T0 0058 target, repeat, pulse, reset@tgt | matches |
| T0 0018 target, one-shot, pulse, reset@tgt | matches |
| T0 00D8 target, repeat, toggle, reset@tgt | matches |
| T0 0020 0xFFFF, one-shot, pulse, free | matches |
| T0 0060 0xFFFF, repeat, pulse, free | matches |
| T0 0078 tgt+FFFF, repeat, pulse, reset@tgt | matches |
| *B mode-register flags after the first IRQ: read 1, read 2 at once, read 3 after* | |
| T0 | matches |
| T1 0058 target, repeat, pulse, reset@tgt | matches |
| T1 0018 target, one-shot, pulse, reset@tgt | matches |
| T1 00D8 target, repeat, toggle, reset@tgt | matches |
| T1 0020 0xFFFF, one-shot, pulse, free | matches |
| T1 0060 0xFFFF, repeat, pulse, free | matches |
| T1 0078 tgt+FFFF, repeat, pulse, reset@tgt | matches |
| T1 | matches |
| T2 0058 target, repeat, pulse, reset@tgt | matches |
| T2 0018 target, one-shot, pulse, reset@tgt | matches |
| T2 00D8 target, repeat, toggle, reset@tgt | matches |
| T2 0020 0xFFFF, one-shot, pulse, free | matches |
| T2 0060 0xFFFF, repeat, pulse, free | matches |
| T2 0078 tgt+FFFF, repeat, pulse, reset@tgt | matches |
| T2 | matches |
| *T0 sysclock, window spin(4000)* | |
| sync mode 2 | matches |
| *T1 hblank, window spin(40000)* | |
| sync mode 2 | matches |
| sync mode 3 | matches |
| *T2 sysclock/8, window spin(4000)* | |
| sync mode 0 | matches |
| sync mode 3 | matches |

#### IRQ latency: I_STAT to handler

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| I_STAT poll, CPU IRQ off (reference) | 20 | 19 | 0.950 |
| cached / cached nop loop | 21 | 24 | 1.143 |
| cached / RAM load loop | 21 | 24 | 1.143 |
| cached / DIV + MFLO loop | 52 | 49 | 0.942 |
| cached / GTE nclip loop | 23 | 24 | 1.043 |
| cached / uncached nop loop | 25 | 24 | 0.960 |
| uncached handler, cached nop loop | 40 | 45 | 1.125 |
| uncached handler, RAM load loop | 45 | 46 | 1.022 |
| uncached handler, DIV + MFLO loop | 76 | 67 | 0.882 |
| uncached handler, GTE nclip loop | 40 | 41 | 1.025 |
| uncached handler, uncached nop loop | 44 | 44 | 1.000 |

#### IRQGTE  IRQ entry against GTE command phase, DIV and MFLO

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| IRQGTE 2 nclip d=1: IRQ to handler | 23 | 23 | 1.000 |
| IRQGTE 2 rtps d=1: IRQ to handler | 23 | 23 | 1.000 |
| IRQGTE 2 rtpt d=1: IRQ to handler | 23 | 23 | 1.000 |
| IRQGTE 4 div d=1: IRQ to handler | 23 | 23 | 1.000 |
| IRQGTE 4 divmflo d=1: IRQ to handler | 23 | 23 | 1.000 |
| IRQGTE 4 divmflo d=13: IRQ to handler | 58 | 58 | 1.000 |
| IRQGTE 4 divmflo d=15: IRQ to handler | 56 | 56 | 1.000 |
| IRQGTE 4 divmflo d=19: IRQ to handler | 52 | 52 | 1.000 |
| IRQGTE 4 divmflo d=21: IRQ to handler | 50 | 50 | 1.000 |
| IRQGTE 4 divmflo d=23: IRQ to handler | 48 | 48 | 1.000 |
| IRQGTE 4 divmflo d=25: IRQ to handler | 46 | 46 | 1.000 |
| IRQGTE 4 divmflo d=27: IRQ to handler | 44 | 44 | 1.000 |
| IRQGTE 4 divmflo d=29: IRQ to handler | 42 | 42 | 1.000 |
| IRQGTE 4 divmflo d=31: IRQ to handler | 40 | 40 | 1.000 |
| IRQGTE 4 divmflo d=33: IRQ to handler | 38 | 38 | 1.000 |
| IRQGTE 4 divmflo d=35: IRQ to handler | 36 | 36 | 1.000 |
| IRQGTE 4 divmflo d=37: IRQ to handler | 34 | 34 | 1.000 |
| IRQGTE 4 divmflo d=39: IRQ to handler | 32 | 32 | 1.000 |
| IRQGTE 4 divmflo d=41: IRQ to handler | 30 | 30 | 1.000 |
| IRQGTE 4 divmflo d=43: IRQ to handler | 28 | 28 | 1.000 |
| IRQGTE 4 divmflo d=45: IRQ to handler | 26 | 26 | 1.000 |
| IRQGTE 4 divmflo d=47: IRQ to handler | 24 | 24 | 1.000 |

| Exact check | Pocket |
|---|---|
| IRQGTE 3 single, BIOS skip: right | matches |
| IRQGTE 3 single, BIOS skip: lost | matches |
| IRQGTE 3 single, BIOS skip: doubled | matches |
| IRQGTE 3 single, BIOS skip: other | matches |
| IRQGTE 3 single, plain EPC: lost | matches |
| IRQGTE 3 single, plain EPC: other | matches |
| IRQGTE 3 pair, BIOS skip: right | matches |
| IRQGTE 3 pair, BIOS skip: lost | matches |
| IRQGTE 3 pair, BIOS skip: doubled | matches |
| IRQGTE 3 pair, BIOS skip: other | matches |
| IRQGTE 3 pair, plain EPC: lost | matches |
| IRQGTE 3 pair, plain EPC: other | matches |
| IRQGTE 3 lwc2/swc2, BIOS skip: right | matches |
| IRQGTE 3 lwc2/swc2, BIOS skip: lost | matches |
| IRQGTE 3 lwc2/swc2, BIOS skip: doubled | matches |
| IRQGTE 3 lwc2/swc2, BIOS skip: other | matches |
| IRQGTE 3 lwc2/swc2, plain EPC: lost | matches |
| IRQGTE 3 lwc2/swc2, plain EPC: other | matches |
| IRQGTE 3 uncached single, BIOS: right | matches |
| IRQGTE 3 uncached single, BIOS: lost | matches |
| IRQGTE 3 uncached single, BIOS: doubled | matches |
| IRQGTE 3 uncached single, BIOS: other | matches |
| IRQGTE 3 uncached pair, BIOS: right | matches |
| IRQGTE 3 uncached pair, BIOS: lost | matches |
| IRQGTE 3 uncached pair, BIOS: doubled | matches |
| IRQGTE 3 uncached pair, BIOS: other | matches |
| IRQGTE 3 uncached ls, BIOS: right | matches |
| IRQGTE 3 uncached ls, BIOS: lost | matches |
| IRQGTE 3 uncached ls, BIOS: doubled | matches |
| IRQGTE 3 uncached ls, BIOS: other | matches |
| IRQGTE 3 uncached single, plain: lost | matches |
| IRQGTE 3 uncached single, plain: other | matches |
| IRQGTE 4 divmflo d=13: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=15: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=19: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=21: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=23: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=25: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=27: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=29: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=31: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=33: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=35: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=37: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=39: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=41: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=43: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=45: EPC - cmd (bytes) | matches |
| IRQGTE 4 divmflo d=47: EPC - cmd (bytes) | matches |

### Controllers and memory cards

#### SIOREAD  Pad and card read timing v1.2

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| pad byte 0 RX median | 1444 | 1417 | 0.981 |
| pad byte 1 RX median | 1456 | 1418 | 0.974 |
| pad byte 2 RX median | 1450 | 1424 | 0.982 |
| pad byte 3 RX median | 1443 | 1423 | 0.986 |
| pad byte 4 RX median | 1438 | 1420 | 0.987 |
| card byte 0 RX median | 1459 | 1437 | 0.985 |
| card byte 0 ACK median | 1732 | 1704 | 0.984 |
| card byte 1 RX median | 1460 | 1420 | 0.973 |
| card byte 1 ACK median | 1794 | 1767 | 0.985 |
| card byte 2 RX median | 1526 | 1483 | 0.972 |
| card byte 2 ACK median | 1708 | 1661 | 0.972 |
| card byte 3 RX median | 1454 | 1421 | 0.977 |
| card byte 3 ACK median | 1633 | 1606 | 0.983 |
| card byte 4 RX median | 1459 | 1431 | 0.981 |
| card byte 4 ACK median | 1638 | 1599 | 0.976 |
| card byte 5 RX median | 1458 | 1421 | 0.975 |
| card byte 5 ACK median | 1726 | 1686 | 0.977 |
| card byte 6 RX median | 1451 | 1424 | 0.981 |

| Exact check | Pocket |
|---|---|
| card read bytes | matches |
| card read valid checksums | matches |
