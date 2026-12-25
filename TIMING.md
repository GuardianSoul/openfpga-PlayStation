# Timing: the Pocket core against a real PlayStation (0.6.5)

## Which build each number comes from

| Disc group | Measured on | The released 0.6.5 core |
|---|---|---|
| Public | 0.6.4 | no |
| Extended | 0.6.5 | yes |
| Deep | 0.6.3 (kept from the 0.6.3 tables) | no |
| Deep 2 | 0.6.3 (kept from the 0.6.3 tables) | no |
| New | 0.6.4 | no |
| CD re-measure | 0.6.4 | no |

**What the scores mean**: the share of the measured test rows whose Pocket result is within 2, 5 or 10 % of the PlayStation's. They are not a measure of the core's overall cycle accuracy.

The timing disc runs the same test programs on the Pocket and on a real PlayStation and compares the results. The reference console is a PAL PlayStation (SCPH-5502); it is the reference for every row, including where another console or emulator disagrees. Disc `42fa845b, 6d9e2541, d74bb49d`, profiles extended, public, deep, deep2.

How to read the scores:
- **Timing rows**: a cycle count measured with the console's own timer. The ratio is Pocket / PlayStation (1.00 = equal, above 1 the Pocket is slower). The tables give the share of rows within 2 %, 5 % and 10 %. Video-clock rows are scaled to the PAL GPU clock first; there the Pocket value is shown scaled, with the raw count in brackets.
- **Exact checks**: results that must equal the PlayStation's (register values, pixels, checksums, decoded data): matching / total.
- **Information only**: the program ran and its values are recorded, but there is no PlayStation verdict for them yet.
- **Suite values only**: programs run on the Pocket but not yet on the reference console. Their columns compare the Pocket with the suite's own expected values and are not part of the scored totals.
- Rows whose PlayStation result itself changes from run to run are not scored.
- Where the reference console disagrees with a public suite's own expected value, the console's value is the reference. Each such row is listed under its suite and marked †, so a result that looks like a fail when you run the suite yourself can be checked against real hardware. Rows whose Pocket result varies between runs or builds are listed and marked † the same way.
- CD rows use clean reads: CD-R read retries and the wear of the test console's drive are not copied.
- **0.6.4 columns**: 0.6.5 and 0.6.4 on the same rows. 0.6.4 ran an earlier version of the disc (its extended card), so only rows that both cards measured the same way are compared: the same program and row, with the same PlayStation value and the same rule. Of 2,742 0.6.5 rows in those profiles, 1,582 timing rows and 1,158 exact checks are in both. A cell gives 0.6.5 / 0.6.4 on those rows; profiles without a 0.6.4 card show "not measured".

## Public test suites

Well-known test programs anyone can run. Only rows the reference console also ran are scored.

### [Peip's PSX timing tests](https://github.com/RobertPeip/PSX)

Cycle counts for the CPU, memory, DMA, timers and GPU, by Robert Peip (author of the MiSTer PSX core).

| Timing rows | within 2 % | 0.6.5 / 0.6.4 within 2 %, rows in both | within 5 % | within 10 % |
|---:|---:|---:|---:|---:|
| 329 | 97% | 97% / 89% of 329 | 99% | 99% |

Exact checks: 49 of 49 match (rows in both, 0.6.5 / 0.6.4: 49 / 47 of 49).

| Program | Timing rows (within 10 %) | Exact checks | Status |
|---|---:|---:|---|
| DMAAlign | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMABLOCKGPU | 16 (62%) | - | suite values only (no PS1 run yet) |
| DMACD | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMACPUStall | 16 (75%) | - | suite values only (no PS1 run yet) |
| DMAGPU | 18 (94%) | - | scored † |
| DMALINKEDLIST | 16 (69%) | - | suite values only (no PS1 run yet) |
| DMAMDECIN | 14 (100%) | - | suite values only (no PS1 run yet) |
| DMAMDECOUT | 14 (100%) | - | suite values only (no PS1 run yet); run separately on 0.6.4: 12 of 14 rows at the suite's value (from a photo, not in the card totals) |
| DMAOTCData | 18 (100%) | - | scored † |
| DMAPARALLEL | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMASPU | 18 (100%) | - | suite values only (no PS1 run yet) |
| DMASPUDELAY | 15 (100%) | - | suite values only (no PS1 run yet) |
| DMATimingToDevice | 4 (100%) | - | suite values only (no PS1 run yet) |
| ExtBusBusWidth | 54 (100%) | - | scored |
| GTETiming | 23 (100%) | - | scored |
| Load816Unalign | - | 7 of 7 | scored |
| LoadStoreReg | - | 7 of 7 | scored † |
| LoadStoreRegUnalign16Bit | - | 7 of 7 | scored † |
| LoadStoreRegUnalign8Bit | - | 7 of 7 | scored † |
| PipelineCD | 20 (100%) | - | scored |
| PipelineCPULoadDelay | - | - | information only (no PS1 verdict) |
| PipelineInstructionBIOS | 5 (80%) | - | scored |
| PipelineInstructionCache | 18 (100%) | - | scored |
| PipelineInstructionNoCache | 10 (100%) | - | suite values only (no PS1 run yet) |
| PipelineInternalRegs | 14 (100%) | - | scored |
| PipelineRAMread | 14 (100%) | - | suite values only (no PS1 run yet) |
| PipelineRAMwrite | 16 (81%) | - | suite values only (no PS1 run yet) |
| TimerCalib | 10 (100%) | 8 of 8 | scored † |
| TimerHBlank | 9 (100%) | - | suite values only (no PS1 run yet) |
| TimerSet | 15 (100%) | 4 of 4 | scored |
| TimerWrap | 7 (100%) | 9 of 9 | scored |
| TimingCPU | 16 (100%) | - | scored |
| TimingGPUSTAT_Vsync240p | - | - | information only (no PS1 verdict) |
| TimingLoadRAM | 15 (100%) | - | scored |
| TimingLoadReg | 54 (100%) | - | scored |
| TimingStoreRAM | 19 (100%) | - | suite values only (no PS1 run yet) |
| TimingStoreReg | 42 (100%) | - | scored |

#### Where results differ from the suite's own expected values

On these rows the reference PAL PlayStation (SCPH-5502) does not give the value the suite expects. The console's value is the reference here; the Pocket is scored against it.

| Program | Row | Suite expects | PlayStation | Backed by | Pocket | Note |
|---|---|---|---|---|---|---|
| DMAGPU | DMA IN LEN 16 | 50 | 60 | 2 of 2 PS1 runs | 50 | Reason not known yet. |
| LoadStoreReg | SIO | 00000078 00000078 00000078 | 12240078 (first width only) | 1 of 2 PS1 runs | 12240078 | The first value read is what the SIO1 control register held before, so it depends on what ran before the program. The suite's own Load816Unalign program expects 12240078 from the same register. The console's own runs differ: 12240078 in one, 00000078 in another, in a different program order. The Pocket returns the value of the console's run in the same disc group. |
| LoadStoreRegUnalign8Bit | SIO | 00000000 00000000 18000000 | 12240000 (first width only) | 1 PS1 run (provisional) | 12240000 | Same register as LoadStoreReg SIO (see there). The Pocket returns the console's value. |
| LoadStoreRegUnalign16Bit | SIO | 00000078 00000000 | 18000078 (first width only) | 1 of 2 PS1 runs | 18000078 | Same register as LoadStoreReg SIO (see there). The console's own runs differ: 18000078 in one, 00000078 in another, in a different program order. The Pocket returns the value of the console's run in the same disc group. |

A row marked provisional rests on one run of the reference console. Until more runs or the disc's 5-sample mode confirm it, the console value it uses may still change.

#### Rows that vary between runs or builds

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| DMAGPU | DMA IN LEN 04 | 38 | 38 | 38 | \* |
| DMAGPU | DMA OUT LEN 01 | 35 | 35 | 35 | \*\* |
| DMAGPU | DMA OUT LEN 16 | 50 | 50 | 50 | \*\* |
| DMAGPU | DMA IN LEN 03 | 41 | 41 | 37 | \* |
| DMAGPU | DMA OUT LEN 03 | 42 | 42 | 42 | \* |
| DMAOTCData | OTC LEN 04 | 44.50 | 43 | 43 | \* |
| DMAOTCData | OTC LEN 10 | 51.50 | 49 | 49 | \* |
| DMAOTCData | OTC LEN 64 | 108 | 103 | 103 | \* |
| DMAOTCData | OTC LEN 0127 | 171 | 176 | 171 | \*\* |
| DMAOTCData | OTC LEN 0256 | 305.50 | 305 | 305 | \* |
| DMAOTCData | OTC LEN 0511 | 577.50 | 575 | 580 | \* |
| TimerCalib | 0 NOP KUSEG | 0 | 0 | 0 | \*\*\* |
| TimerCalib | 0 NOP KSEG0 | 0 | 0 | 0 | \*\*\* |
| TimerCalib | 0 NOP KSEG1 | 0 | 0 | 0 | \*\*\* |
| TimerCalib | 1 NOP KUSEG | 0 | 0 | 0 | \*\*\* |
| TimerCalib | 1 NOP KSEG1 | 0 | 0 | 0 | \*\*\* |

\* unstable (1/5 off)  
\*\* unstable (2/5 off)  
\*\*\* The timer is read right after the store that resets it. With 0 or 1 instructions between them the Pocket result has changed between builds; with 2 or more it always equals the console. In about 2 % of start phases, the core's timer write passes a memory refresh that is already running while the following read waits for it, so the read comes a few cycles late. On the PlayStation the write waits too. A fix is being tested.

### [AmiDog's psxtest](https://psx.amidog.se/doku.php?id=psx:download:cpu)

Exact results of every CPU, GTE and GPU operation and of CPU exceptions, checked on the PlayStation itself.

| Program | Pocket 0.6.4 |
|---|---|
| CPU | pass (every check green) |
| GPU | not run on the Pocket yet |
| GTE | pass (every check green, including all 22 official timing checks) |
| CPX (exceptions) | basic and delay-slot checks pass; stops in the breakpoint test (exceptions the core does not raise yet) |

### [ps1-tests (JaCzekanski)](https://github.com/JaCzekanski/ps1-tests)

Behaviour and timing checks for GPU, DMA, CPU, timers and GTE, from the Avocado emulator's author.

| Timing rows | within 2 % | 0.6.5 / 0.6.4 within 2 %, rows in both | within 5 % | within 10 % |
|---:|---:|---:|---:|---:|
| 16 | 100% | 100% / 100% of 16 | 100% | 100% |

Exact checks: 32 of 32 match (rows in both, 0.6.5 / 0.6.4: 32 / 32 of 32).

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

| Area | Timing rows | within 2 % | 0.6.5 / 0.6.4 within 2 %, rows in both | within 5 % | within 10 % | Exact checks | 0.6.5 / 0.6.4 exact, rows in both |
|---|---:|---:|---:|---:|---:|---:|---:|
| CPU and memory | 810 | 85% | 87% / 81% of 790 | 91% | 97% | 287 of 438 | 287 / 263 of 437 |
| GPU | 151 | 72% | 72% / 55% of 151 | 92% | 98% | 47 of 47 | 47 / 46 of 47 |
| Geometry (GTE) | - | - | - | - | - | 37 of 37 | 37 / 37 of 37 |
| Video decoder (MDEC) | - | - | - | - | - | 453 of 456 | 380 / 372 of 383 |
| Sound (SPU) | 23 | 61% | 100% / 100% of 7 | 65% | 74% | 152 of 155 | 6 / 6 of 7 |
| CD drive | 21 | 62% | 65% / 70% of 20 | 67% | 76% | 124 of 124 | 124 / 124 of 124 |
| DMA | 212 | 63% | 63% / 63% of 212 | 83% | 94% | 14 of 14 | 14 / 14 of 14 |
| Timers and interrupts | 61 | 70% | 54% / 64% of 39 | 82% | 82% | 75 of 75 | 26 / 26 of 26 |
| Controllers and memory cards | 18 | 72% | 72% / 56% of 18 | 100% | 100% | 2 of 2 | 2 / 2 of 2 |
| **All** | 1296 | 78% | 79% / 74% of 1,237 | 89% | 96% | 1191 of 1348 | 923 / 890 of 1,077 |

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
| CD 32 G64 | 571 | 572 | 1.002 |
| EXP2 8 G64 | 552 | 551 | 0.998 |
| BIOS 32 G0 | 269 | 270 | 1.004 |
| SPU 16 G0 | 221 | 220 | 0.995 |
| CD 16 isolated | 135 | 145 | 1.074 |
| BIOS 32 isolated | 135 | 135 | 1.000 |
| CD16>RAM K4 | 386 | 387 | 1.003 |
| CD16>ISTAT K0 | 378 | 387 | 1.024 |
| EXP2b>BIOSb K0 | 332 | 324 | 0.976 |
| RAM>CD16 K0 | 298 | 316 | 1.060 |
| ISTAT>CD16 K0 | 290 | 294 | 1.014 |
| C0 CD 8 G64 | 552 | 541 | 0.980 |
| C0 CD 16 G0 | 133 | 132 | 0.992 |
| *S spacing: 8 x (read; G nops); base = the read as a nop* | | | |
| base G0 | 12 | 12 | 1.000 |
| base G2 | 28 | 28 | 1.000 |
| base G4 | 44 | 44 | 1.000 |
| base G8 | 76 | 76 | 1.000 |
| base G16 | 140 | 140 | 1.000 |
| base G32 | 278 | 278 | 1.000 |
| base G64 | 524 | 524 | 1.000 |
| CD 8 G0 | 141 | 140 | 0.993 |
| CD 8 G2 | 143 | 140 | 0.979 |
| CD 8 G4 | 143 | 140 | 0.979 |
| CD 8 G8 | 143 | 140 | 0.979 |
| CD 8 G16 | 158 | 157 | 0.994 |
| CD 8 G32 | 296 | 295 | 0.997 |
| CD 8 G64 | 542 | 541 | 0.998 |
| CD 16 G0 | 277 | 276 | 0.996 |
| CD 16 G2 | 279 | 276 | 0.989 |
| CD 16 G4 | 279 | 276 | 0.989 |
| CD 16 G8 | 279 | 276 | 0.989 |
| CD 16 G16 | 288 | 288 | 1.000 |
| CD 16 G32 | 286 | 285 | 0.997 |
| CD 16 G64 | 542 | 541 | 0.998 |
| CD 32 G0 | 549 | 548 | 0.998 |
| CD 32 G2 | 551 | 548 | 0.995 |
| CD 32 G4 | 551 | 548 | 0.995 |
| CD 32 G8 | 552 | 551 | 0.998 |
| CD 32 G16 | 551 | 548 | 0.995 |
| CD 32 G32 | 551 | 548 | 0.995 |
| CD 32 G64 | 571 | 572 | 1.002 |
| EXP2 8 G0 | 186 | 185 | 0.995 |
| EXP2 8 G2 | 188 | 185 | 0.984 |
| EXP2 8 G4 | 188 | 185 | 0.984 |
| EXP2 8 G8 | 188 | 185 | 0.984 |
| EXP2 8 G16 | 188 | 185 | 0.984 |
| EXP2 8 G32 | 286 | 285 | 0.997 |
| EXP2 8 G64 | 552 | 551 | 0.998 |
| EXP2 16 G0 | 378 | 377 | 0.997 |
| EXP2 16 G2 | 380 | 377 | 0.992 |
| EXP2 16 G4 | 380 | 377 | 0.992 |
| EXP2 16 G8 | 380 | 377 | 0.992 |
| EXP2 16 G16 | 380 | 377 | 0.992 |
| EXP2 16 G32 | 380 | 377 | 0.992 |
| EXP2 16 G64 | 552 | 551 | 0.998 |
| EXP2 32 G0 | 762 | 761 | 0.999 |
| EXP2 32 G2 | 764 | 761 | 0.996 |
| EXP2 32 G4 | 764 | 761 | 0.996 |
| EXP2 32 G8 | 764 | 761 | 0.996 |
| EXP2 32 G16 | 764 | 761 | 0.996 |
| EXP2 32 G32 | 764 | 761 | 0.996 |
| EXP2 32 G64 | 798 | 798 | 1.000 |
| BIOS 8 G0 | 77 | 78 | 1.013 |
| BIOS 8 G4 | 93 | 92 | 0.989 |
| BIOS 8 G16 | 158 | 157 | 0.994 |
| BIOS 8 G64 | 552 | 551 | 0.998 |
| BIOS 16 G0 | 141 | 142 | 1.007 |
| BIOS 16 G4 | 157 | 156 | 0.994 |
| BIOS 16 G16 | 158 | 157 | 0.994 |
| BIOS 16 G64 | 552 | 551 | 0.998 |
| BIOS 32 G0 | 269 | 270 | 1.004 |
| BIOS 32 G4 | 285 | 284 | 0.996 |
| BIOS 32 G16 | 285 | 284 | 0.996 |
| BIOS 32 G64 | 542 | 541 | 0.998 |
| SPU 8 G0 | 221 | 220 | 0.995 |
| SPU 8 G4 | 223 | 220 | 0.987 |
| SPU 8 G16 | 231 | 231 | 1.000 |
| SPU 8 G64 | 542 | 541 | 0.998 |
| SPU 16 G0 | 221 | 220 | 0.995 |
| SPU 16 G4 | 223 | 220 | 0.987 |
| SPU 16 G16 | 223 | 220 | 0.987 |
| SPU 16 G64 | 552 | 551 | 0.998 |
| SPU 32 G0 | 437 | 436 | 0.998 |
| SPU 32 G4 | 439 | 436 | 0.993 |
| SPU 32 G16 | 439 | 436 | 0.993 |
| SPU 32 G64 | 564 | 566 | 1.004 |
| *I isolated: 64 nops, one read, 64 nops* | | | |
| base | 133 | 133 | 1.000 |
| CD 8 isolated | 135 | 135 | 1.000 |
| CD 16 isolated | 135 | 145 | 1.074 |
| CD 32 isolated | 135 | 135 | 1.000 |
| EXP2 8 isolated | 135 | 135 | 1.000 |
| EXP2 16 isolated | 135 | 135 | 1.000 |
| EXP2 32 isolated | 164 | 152 | 0.927 |
| BIOS 8 isolated | 135 | 135 | 1.000 |
| BIOS 16 isolated | 135 | 135 | 1.000 |
| BIOS 32 isolated | 135 | 135 | 1.000 |
| SPU 8 isolated | 145 | 135 | 0.931 |
| SPU 16 isolated | 135 | 135 | 1.000 |
| SPU 32 isolated | 135 | 135 | 1.000 |
| *M mixed pairs: 4 x (A; K nops; B; 64 nops)* | | | |
| base K0 | 268 | 278 | 1.037 |
| base K2 | 276 | 276 | 1.000 |
| base K4 | 294 | 284 | 0.966 |
| base K8 | 300 | 310 | 1.033 |
| base K16 | 332 | 332 | 1.000 |
| CD16>RAM K0 | 388 | 377 | 0.972 |
| CD16>RAM K2 | 386 | 377 | 0.977 |
| CD16>RAM K4 | 386 | 387 | 1.003 |
| CD16>RAM K8 | 386 | 377 | 0.977 |
| CD16>RAM K16 | 396 | 377 | 0.952 |
| CD16>ISTAT K0 | 378 | 387 | 1.024 |
| CD16>ISTAT K2 | 386 | 377 | 0.977 |
| CD16>ISTAT K4 | 396 | 377 | 0.952 |
| CD16>ISTAT K8 | 386 | 377 | 0.977 |
| CD16>ISTAT K16 | 386 | 388 | 1.005 |
| EXP2b>BIOSb K0 | 332 | 324 | 0.976 |
| EXP2b>BIOSb K2 | 330 | 324 | 0.982 |
| EXP2b>BIOSb K4 | 330 | 334 | 1.012 |
| EXP2b>BIOSb K8 | 330 | 324 | 0.982 |
| EXP2b>BIOSb K16 | 362 | 349 | 0.964 |
| RAM>CD16 K0 | 298 | 316 | 1.060 |
| RAM>CD16 K2 | 306 | 301 | 0.984 |
| RAM>CD16 K4 | 319 | 301 | 0.944 |
| RAM>CD16 K8 | 318 | 317 | 0.997 |
| RAM>CD16 K16 | 350 | 359 | 1.026 |
| ISTAT>CD16 K0 | 290 | 294 | 1.014 |
| ISTAT>CD16 K2 | 308 | 294 | 0.955 |
| ISTAT>CD16 K4 | 302 | 311 | 1.030 |
| ISTAT>CD16 K8 | 318 | 317 | 0.997 |
| ISTAT>CD16 K16 | 360 | 349 | 0.969 |
| LOADMIX seq base | 328 | 322 | 0.982 |
| LOADMIX seq | 422 | 410 | 0.972 |
| *Z spacing with COM_DELAY = 0* | | | |
| C0 base G0 | 12 | 12 | 1.000 |
| C0 base G4 | 44 | 44 | 1.000 |
| C0 base G16 | 150 | 140 | 0.933 |
| C0 base G64 | 524 | 534 | 1.019 |
| C0 CD 8 G0 | 85 | 84 | 0.988 |
| C0 CD 8 G4 | 101 | 98 | 0.970 |
| C0 CD 8 G16 | 158 | 157 | 0.994 |
| C0 CD 8 G64 | 552 | 541 | 0.980 |
| C0 CD 16 G0 | 133 | 132 | 0.992 |
| C0 CD 16 G4 | 149 | 146 | 0.980 |
| C0 CD 16 G16 | 158 | 179 | 1.133 |
| C0 CD 16 G64 | 552 | 541 | 0.980 |
| C0 CD 32 G0 | 229 | 228 | 0.996 |
| C0 CD 32 G4 | 245 | 242 | 0.988 |
| C0 CD 32 G16 | 245 | 242 | 0.988 |
| C0 CD 32 G64 | 542 | 556 | 1.026 |
| C0 EXP2 8 G0 | 109 | 108 | 0.991 |
| C0 EXP2 8 G4 | 125 | 122 | 0.976 |
| C0 EXP2 8 G16 | 158 | 157 | 0.994 |
| C0 EXP2 8 G64 | 552 | 551 | 0.998 |
| C0 EXP2 16 G0 | 181 | 180 | 0.994 |
| C0 EXP2 16 G4 | 197 | 194 | 0.985 |
| C0 EXP2 16 G16 | 197 | 194 | 0.985 |
| C0 EXP2 16 G64 | 552 | 541 | 0.980 |
| C0 EXP2 32 G0 | 325 | 324 | 0.997 |
| C0 EXP2 32 G4 | 341 | 338 | 0.991 |
| C0 EXP2 32 G16 | 341 | 358 | 1.050 |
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
| 3SW 256B | 13 | 13 | 1.000 |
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
| 2SW same, 4 nop | 12 | 12 | 1.000 |
| 2SW same, lw RAM | 20 | 20 | 1.000 |
| 2SW 4B, 4 nop | 12 | 12 | 1.000 |
| 2SW 4B, lw RAM | 20 | 20 | 1.000 |
| 2SW 8B, 4 nop | 12 | 12 | 1.000 |
| 2SW 8B, lw RAM | 20 | 20 | 1.000 |
| 2SW 16B, 4 nop | 12 | 12 | 1.000 |
| 2SW 16B, lw RAM | 20 | 20 | 1.000 |
| 2SW 32B, 4 nop | 12 | 12 | 1.000 |
| 2SW 32B, lw RAM | 20 | 20 | 1.000 |
| 2SW 64B, 4 nop | 12 | 12 | 1.000 |
| 2SW 64B, lw RAM | 20 | 20 | 1.000 |
| 2SW 128B, 4 nop | 12 | 12 | 1.000 |
| 2SW 128B, lw RAM | 20 | 20 | 1.000 |
| 2SW 256B, 4 nop | 12 | 12 | 1.000 |
| 2SW 256B, lw RAM | 20 | 20 | 1.000 |
| 2SW 512B, 4 nop | 12 | 12 | 1.000 |
| 2SW 512B, lw RAM | 20 | 20 | 1.000 |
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
| IF8K: 2048 nops (8 KB, every line a refill) | 4683 | 4622 | 0.987 |
| LWHIT: 128 x (lw same; 3 nop) | 1183 | 1157 | 0.978 |
| LWMISS: 128 x (lw +1028 B; 3 nop) | 1173 | 1169 | 0.997 |
| BIG: 512 x (lw +68 B; 3 ALU), 8 KB | 8330 | 8053 | 0.967 |

#### ACCDLY  Disc-boot bus access (8/16/32-bit)

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| RAM 8-bit † | 5.10 | 4.97 | 0.975 |
| RAM 16-bit † | 5.12 | 5.02 | 0.980 |
| RAM 32-bit † | 5.08 | 5.02 | 0.988 |
| BIOS 8-bit | 7.02 | 7 | 0.997 |
| BIOS 16-bit | 15.02 | 15 | 0.999 |
| BIOS 32-bit † | 31.02 | 31 | 0.999 |
| SCRATCHPAD 8-bit | 1.02 | 1.01 | 0.990 |
| SCRATCHPAD 16-bit | 1.02 | 1.01 | 0.990 |
| SCRATCHPAD 32-bit | 1.02 | 1.01 | 0.990 |
| EXPANSION1 8-bit | 7.02 | 6.99 | 0.996 |
| EXPANSION1 16-bit | 15.02 | 14.99 | 0.998 |
| EXPANSION1 32-bit | 31.02 | 30.99 | 0.999 |
| EXPANSION2 8-bit | 19.93 | 19.90 | 0.998 |
| EXPANSION2 16-bit | 43.93 | 43.90 | 0.999 |
| EXPANSION2 32-bit | 91.93 | 91.90 | 1.000 |
| EXPANSION3 8-bit | 6.02 | 5.99 | 0.995 |
| EXPANSION3 16-bit | 6.02 | 5.99 | 0.995 |
| EXPANSION3 32-bit | 10.02 | 9.99 | 0.997 |
| DMAC_CTRL 8-bit | 3.02 | 3.01 | 0.997 |
| DMAC_CTRL 16-bit | 3.02 | 3.01 | 0.997 |
| DMAC_CTRL 32-bit | 3.02 | 3.01 | 0.997 |
| JOY_STAT 8-bit | 3.02 | 3.01 | 0.997 |
| JOY_STAT 16-bit | 3.02 | 3.01 | 0.997 |
| JOY_STAT 32-bit | 3.02 | 3.01 | 0.997 |
| SIO_STAT 8-bit | 3.02 | 3.01 | 0.997 |
| SIO_STAT 16-bit | 3.02 | 3.01 | 0.997 |
| SIO_STAT 32-bit | 3.02 | 3.01 | 0.997 |
| RAM_SIZE 8-bit † | 3.16 | 3.09 | 0.978 |
| RAM_SIZE 16-bit † | 3.07 | 3.13 | 1.020 |
| RAM_SIZE 32-bit † | 3.15 | 3.12 | 0.990 |
| I_STAT 8-bit | 3.02 | 3.01 | 0.997 |
| I_STAT 16-bit | 3.02 | 3.01 | 0.997 |
| I_STAT 32-bit | 3.02 | 3.01 | 0.997 |
| TIMER0_VAL 8-bit | 3.02 | 3.01 | 0.997 |
| TIMER0_VAL 16-bit | 3.02 | 3.01 | 0.997 |
| TIMER0_VAL 32-bit | 3.02 | 3.01 | 0.997 |
| CDROM_STAT 8-bit | 13.96 | 13.93 | 0.998 |
| CDROM_STAT 16-bit | 30.96 | 30.93 | 0.999 |
| CDROM_STAT 32-bit | 64.96 | 64.93 | 1.000 |
| GPUSTAT 8-bit | 3.02 | 3.01 | 0.997 |
| GPUSTAT 16-bit | 3.02 | 3.01 | 0.997 |
| GPUSTAT 32-bit | 3.02 | 3.01 | 0.997 |
| MDECSTAT 8-bit | 3.02 | 3.01 | 0.997 |
| MDECSTAT 16-bit | 3.02 | 3.01 | 0.997 |
| MDECSTAT 32-bit | 3.02 | 3.01 | 0.997 |
| CACHECTRL 8-bit | 1.02 | 1.01 | 0.990 |
| CACHECTRL 16-bit | 1.02 | 1.01 | 0.990 |
| CACHECTRL 32-bit | 1.02 | 1.01 | 0.990 |
| SPUCNT 8-bit | 23.96 | 23.93 | 0.999 |
| SPUCNT 16-bit | 23.96 | 23.93 | 0.999 |
| SPUCNT 32-bit | 51.96 | 51.93 | 0.999 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-access | RAM 8-bit | 5.10 | 4.97 | 4.95 | \* |
| hw-access | RAM 16-bit | 5.12 | 5.02 | 5.04 | \* |
| hw-access | RAM 32-bit | 5.08 | 5.02 | 5.02 | \*\* |
| hw-access | BIOS 32-bit | 31.02 | 31 | 31.05 | \*\*\* |
| hw-access | RAM_SIZE 8-bit | 3.16 | 3.09 | 3.09 | \* |
| hw-access | RAM_SIZE 16-bit | 3.07 | 3.13 | 3.08 | \*\*\* |
| hw-access | RAM_SIZE 32-bit | 3.15 | 3.12 | 3.11 | \* |

\* unstable (2/5 off)  
\*\* unstable (3/5 off)  
\*\*\* unstable (1/5 off)

#### CPUGTE  Cached CPU and GTE timings

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| GPUSTAT lw (cyc/iter) | 6.18 | 6.18 | 1.000 |
| GTE RTPS (op + mfc2, cycles) | 546 | 546 | 1.000 |
| RAM lw same row (cyc/iter) | 8.37 | 8.12 | 0.970 |
| GTE RTPT (op + mfc2, cycles) | 802 | 802 | 1.000 |
| RAM lw 2 rows 2KB (cyc/iter) | 8.25 | 8.12 | 0.984 |
| GTE NCLIP (op + mfc2, cycles) | 322 | 322 | 1.000 |
| RAM lw stride 4KB (cyc/iter) † | 9.56 | 9.09 | 0.951 |
| GTE AVSZ3 (op + mfc2, cycles) | 226 | 226 | 1.000 |
| GTE AVSZ4 (op + mfc2, cycles) | 258 | 258 | 1.000 |
| MULT small + mflo (cyc/iter) † | 11.06 | 11.06 | 1.000 |
| GTE NCDS (op + mfc2, cycles) | 674 | 674 | 1.000 |
| DIV + mflo (cyc/iter) | 39.06 | 39.06 | 1.000 |
| GTE NCDT (op + mfc2, cycles) | 1474 | 1474 | 1.000 |
| GTE NCCS (op + mfc2, cycles) | 610 | 610 | 1.000 |
| GTE NCCT (op + mfc2, cycles) | 1314 | 1314 | 1.000 |
| GTE NCS (op + mfc2, cycles) | 514 | 514 | 1.000 |
| GTE NCT (op + mfc2, cycles) | 1026 | 1026 | 1.000 |
| GTE MVMVA (op + mfc2, cycles) | 322 | 322 | 1.000 |
| GTE DPCS (op + mfc2, cycles) | 322 | 322 | 1.000 |
| GTE DPCT (op + mfc2, cycles) | 610 | 610 | 1.000 |
| GTE SQR (op + mfc2, cycles) | 226 | 226 | 1.000 |
| GTE OP (op + mfc2, cycles) | 258 | 258 | 1.000 |
| GTE GPF (op + mfc2, cycles) | 226 | 226 | 1.000 |
| GTE GPL (op + mfc2, cycles) | 226 | 226 | 1.000 |
| GTE CC (op + mfc2, cycles) | 418 | 418 | 1.000 |
| GTE CDP (op + mfc2, cycles) | 482 | 482 | 1.000 |
| GTE INTPL (op + mfc2, cycles) | 322 | 322 | 1.000 |
| GTE DCPL (op + mfc2, cycles) | 322 | 322 | 1.000 |
| RAM sw x32 seq (cyc/iter) † | 2.21 | 2.71 | 1.226 |
| RAM sw same addr (cyc/iter) † | 2.22 | 2.21 | 0.995 |
| RAM lw, use next (cyc/iter) | 8.25 | 8.12 | 0.984 |
| RAM lw + nop (cyc/iter) † | 8.25 | 8.12 | 0.984 |
| SPAD sw (cyc/iter) | 2.18 | 2.15 | 0.986 |
| SPAD lw, use next (cyc/iter) | 2.18 | 2.15 | 0.986 |
| SPU sh 1F801DA4 (cyc/iter) | 13.03 | 13.46 | 1.033 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-cpu | RAM lw stride 4KB (cyc/iter) | 9.56 | 9.09 | 9.12 | \* |
| hw-cpu | MULT small + mflo (cyc/iter) | 11.06 | 11.06 | 11.06 | \* |
| hw-cpu | RAM sw x32 seq (cyc/iter) | 2.21 | 2.71 | 2.78 | \* |
| hw-cpu | RAM sw same addr (cyc/iter) | 2.22 | 2.21 | 2.21 | \* |
| hw-cpu | RAM lw + nop (cyc/iter) | 8.25 | 8.12 | 8.12 | \* |

\* unstable (1/5 off)

#### WBUF  Store buffer and load spacing

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| nop only x1 | 1.09 | 1.09 | 1.000 |
| nop only x2 | 2.09 | 2.10 | 1.005 |
| nop only x4 | 4.09 | 4.09 | 1.000 |
| nop only x8 | 8.09 | 8.09 | 1.000 |
| sw same +0nop † | 2.09 | 2.06 | 0.986 |
| sw same +1nop † | 2.19 | 2.14 | 0.977 |
| sw same +2nop † | 3.11 | 3.15 | 1.013 |
| sw same +4nop | 5.09 | 5.09 | 1.000 |
| sw same +8nop | 9.09 | 9.11 | 1.002 |
| sw seq 4B +0nop † | 2.09 | 2.06 | 0.986 |
| sw seq 4B +1nop † | 2.17 | 2.14 | 0.986 |
| sw seq 4B +2nop † | 3.11 | 3.15 | 1.013 |
| sw seq 4B +4nop | 5.10 | 5.09 | 0.998 |
| sw page 1K +0nop | 6.20 | 6.22 | 1.003 |
| sw page 1K +1nop † | 6.22 | 6.23 | 1.002 |
| sw page 1K +2nop | 6.21 | 6.23 | 1.003 |
| sw page 1K +4nop † | 6.21 | 6.23 | 1.003 |
| sw page 1K +8nop | 9.09 | 9.11 | 1.002 |
| lw same +1nop † | 8.13 | 8.05 | 0.990 |
| lw same +2nop | 9.14 | 9.01 | 0.986 |
| lw page 1K +1nop † | 8.13 | 8.10 | 0.996 |
| lw page 1K +2nop † | 9.15 | 9.01 | 0.985 |
| sw,lw same † | 14.23 | 14.23 | 1.000 |
| sw,lw page 1K † | 14.22 | 14.25 | 1.002 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-wbuf | sw same +0nop | 2.09 | 2.06 | 2.10 | \* |
| hw-wbuf | sw same +1nop | 2.19 | 2.14 | 2.17 | \*\* |
| hw-wbuf | sw same +2nop | 3.11 | 3.15 | 3.14 | \*\* |
| hw-wbuf | sw seq 4B +0nop | 2.09 | 2.06 | 2.15 | \* |
| hw-wbuf | sw seq 4B +1nop | 2.17 | 2.14 | 2.20 | \*\*\* |
| hw-wbuf | sw seq 4B +2nop | 3.11 | 3.15 | 3.15 | \* |
| hw-wbuf | sw page 1K +1nop | 6.22 | 6.23 | 6.23 | \*\* |
| hw-wbuf | sw page 1K +4nop | 6.21 | 6.23 | 6.23 | \*\* |
| hw-wbuf | lw same +1nop | 8.13 | 8.05 | 8.17 | \*\*\* |
| hw-wbuf | lw page 1K +1nop | 8.13 | 8.10 | 8.18 | \* |
| hw-wbuf | lw page 1K +2nop | 9.15 | 9.01 | 9.03 | \* |
| hw-wbuf | sw,lw same | 14.23 | 14.23 | 14.27 | \*\* |
| hw-wbuf | sw,lw page 1K | 14.22 | 14.25 | 14.34 | \*\*\* |

\* unstable (2/5 off)  
\*\* unstable (1/5 off)  
\*\*\* unstable (3/5 off)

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
| 8SW same, 2 nop gap † | 25 | 25 | 1.000 |
| 8SW same, 3 nop gap | 32 | 32 | 1.000 |
| 8SW same, 4 nop gap | 41 | 40 | 0.976 |
| 4SW +4 seq (1 page) | 9 | 9 | 1.000 |
| 6SW +4 seq (1 page) | 13 | 13 | 1.000 |
| 8SW +4 seq (1 page) | 17 | 17 | 1.000 |
| 9SW +4 seq (1 page) | 19 | 19 | 1.000 |
| 2SW 1KB stride | 3 | 3 | 1.000 |
| 3SW 1KB stride | 3 | 3 | 1.000 |
| 4SW 1KB stride † | 5 | 9 | 1.800 |
| 6SW 1KB stride | 15 | 15 | 1.000 |
| 0SW then lw+use | 8 | 8 | 1.000 |
| 1SW then lw+use | 14 | 14 | 1.000 |
| 2SW then lw+use | 16 | 16 | 1.000 |
| 4SW then lw+use | 20 | 20 | 1.000 |
| 6SW then lw+use | 24 | 24 | 1.000 |
| 0SW then KSEG1 lw+use | 8 | 8 | 1.000 |
| 1SW then KSEG1 lw+use | 14 | 14 | 1.000 |
| 2SW then KSEG1 lw+use | 16 | 16 | 1.000 |
| 4SW then KSEG1 lw+use | 20 | 20 | 1.000 |
| 6SW then KSEG1 lw+use | 24 | 24 | 1.000 |
| 1SW KSEG1 same addr | 3 | 3 | 1.000 |
| 4SW KSEG1 same addr | 9 | 9 | 1.000 |
| 6SW KSEG1 same addr | 13 | 13 | 1.000 |
| 8SW KSEG1 same addr | 17 | 17 | 1.000 |
| 1SW, 4 nop, lw+use † | 14 | 14 | 1.000 |
| 1x chain-looping body | 13 | 13 | 1.000 |
| 4x chain-looping body | 61 | 61 | 1.000 |
| 1x body, no sw | 11 | 10 | 0.909 |
| 4x body, no sw | 44 | 43 | 0.977 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-wbuf2 | 8SW same, 2 nop gap | 25 | 25 | 25 | \* |
| hw-wbuf2 | 4SW 1KB stride | 5 | 9 | 9 | \*\* |
| hw-wbuf2 | 1SW, 4 nop, lw+use | 14 | 14 | 11 | \* |

\* unstable (1/5 off)  
\*\* unstable (2/5 off)

#### WBUF3  Store bursts and page changes

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 1SW 1K, lw RAM | 12 | 12 | 1.000 |
| 2SW 1K, lw RAM | 14 | 14 | 1.000 |
| 3SW 1K, lw RAM | 14 | 15 | 1.071 |
| 4SW 1K, lw RAM † | 20 | 21 | 1.050 |
| 6SW 1K, lw RAM | 26 | 27 | 1.038 |
| 2SW 1K, 4 nop | 9 | 9 | 1.000 |
| 3SW 1K, 4 nop † | 9 | 9 | 1.000 |
| 4SW 1K, 4 nop | 9 | 9 | 1.000 |
| 6SW 1K, 4 nop | 21 | 21 | 1.000 |
| 2SW 1K, 8 nop | 10 | 10 | 1.000 |
| 4SW 1K, 8 nop | 15 | 15 | 1.000 |
| 6SW 1K, 8 nop | 21 | 21 | 1.000 |
| 2SW same, 4 nop | 6 | 6 | 1.000 |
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
| 4SW 2K stride † | 9 | 7 | 0.778 |
| 6SW 2K stride | 15 | 15 | 1.000 |
| 2SW 64K stride | 9 | 9 | 1.000 |
| 3SW 64K stride | 9 | 9 | 1.000 |
| 4SW 64K stride † | 15 | 15 | 1.000 |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-wbuf3 | 4SW 1K, lw RAM | 20 | 21 | 21 | \* |
| hw-wbuf3 | 3SW 1K, 4 nop | 9 | 9 | 9 | \*\* |
| hw-wbuf3 | 4SW 2K stride | 9 | 7 | 9 | \*\*\* |
| hw-wbuf3 | 4SW 64K stride | 15 | 15 | 15 | \* |

\* unstable (2/5 off)  
\*\* unstable (1/5 off)  
\*\*\* unstable (3/5 off)

#### CPUMEM2  Uncached CPU and RAM timings

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| lw a2, no use | 3 | 4 | 1.333 |
| lw a2, use at d1 | 5 | 4 | 0.800 |
| lw a2, use at d2 | 5 | 4 | 0.800 |
| lw a2, use at d3 | 3 | 4 | 1.333 |
| lw KSEG0 RAM, no use | 3 | 5 | 1.667 |
| lw KSEG0 RAM, use d2 | 5 | 5 | 1.000 |
| lw scratchpad, no use | -1 | -1 | 1.000 |
| lw scratchpad, use d2 | -1 | -1 | 1.000 |
| lw I_STAT, no use | -1 | -1 | 1.000 |
| lw I_STAT, use d2 | 2 | 2 | 1.000 |
| lw; lw a2, no use | 8 | 9 | 1.125 |
| sw a2 | 4 | 4 | 1.000 |
| sw a2, 0 nop, sw a2 | 6 | 9 | 1.500 |
| sw a2, 1 nop, sw a2 | 9 | 9 | 1.000 |
| sw a2, 2 nop, sw a2 | 4 | 5 | 1.250 |
| sw KSEG0 RAM | 4 | 5 | 1.250 |
| sw scratchpad | -1 | -1 | 1.000 |
| sw a2, lw a2 | 8 | 9 | 1.125 |
| lbu RAM +0 nop | 6.12 | 6 | 0.980 |
| lbu RAM +1 nop | 5.12 | 5 | 0.977 |
| lbu RAM +2 nop | 4.12 | 4 | 0.971 |
| lbu RAM +3 nop † | 3.12 | 3.01 | 0.965 |
| lbu RAM +4 nop | 3.06 | 3.01 | 0.984 |
| lbu RAM +5 nop | 3.05 | 3.01 | 0.987 |
| lbu RAM +6 nop | 3.02 | 3.01 | 0.997 |
| lbu RAM +7 nop | 3.02 | 3.01 | 0.997 |
| lbu RAM +8 nop | 3.02 | 3.01 | 0.997 |
| lw RAM +0 nop | 6.07 | 6 | 0.988 |
| lw RAM +2 nop | 4.08 | 4 | 0.980 |
| lw RAM +4 nop | 3.06 | 3.01 | 0.984 |
| lbu scratch +0 nop | 1.01 | 1.02 | 1.010 |
| lbu scratch +2 nop | 1.01 | 1 | 0.990 |

| Exact check | Pocket |
|---|---|
| sw I_STAT | **differs** |

† Varies between runs or builds:

| Program | Row | PlayStation | Pocket 0.6.5 | 0.6.4 | Note |
|---|---|---|---|---|---|
| hw-cpumem2 | lbu RAM +3 nop | 3.12 | 3.01 | 3.01 | \* |

\* unstable (1/5 off)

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
| 2SW same, 4 nop | 12 | 12 | 1.000 |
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
| lw a; 1 nop; lw b | 20 | 20 | 1.000 |
| lw a; 2 nop; lw b | 20 | 20 | 1.000 |
| lw a; 3 nop; lw b | 20 | 20 | 1.000 |
| lw a; 4 nop; lw b | 20 | 20 | 1.000 |
| lw a; 5 nop; lw b | 20 | 20 | 1.000 |
| lw a; 6 nop; lw b | 21 | 21 | 1.000 |
| lw a; 0 nop; lw a (same reg) | 19 | 19 | 1.000 |
| lw a; 1 nop; lw a (same reg) | 20 | 20 | 1.000 |
| lw a; 2 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw a; 3 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw a; 4 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw a; 5 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw a; 6 nop; lw a (same reg) | 21 | 21 | 1.000 |
| lw; 0 nop; lw other row | 18 | 18 | 1.000 |
| lw; 3 nop; lw other row | 20 | 20 | 1.000 |
| lw; 6 nop; lw other row | 21 | 21 | 1.000 |
| lw; 0 nop; lw; use | 20 | 18 | 0.900 |
| lw; 2 nop; lw; use | 22 | 20 | 0.909 |
| lw; 4 nop; lw; use | 22 | 20 | 0.909 |
| 3x (lw; 0 nop) | 26 | 26 | 1.000 |
| 3x (lw; 1 nop) | 30 | 28 | 0.933 |
| 3x (lw; 2 nop) | 32 | 30 | 0.938 |
| 3x (lw; 3 nop) | 32 | 30 | 0.938 |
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
| RAM lw+nop x32 | 264 | 260 | 0.985 |
| RAM lw, use next x32 | 264 | 260 | 0.985 |
| RAM lw stride 4KB x32 | 264 | 260 | 0.985 |
| SPAD sw x32 | 70 | 69 | 0.986 |
| SPAD lw, use next x32 | 70 | 69 | 0.986 |
| SPU sh 1F801DA4 x32 | 427 | 431 | 1.009 |
| GPUSTAT lw x32 | 198 | 205 | 1.035 |
| 32 sw then lw+use | 82 | 82 | 1.000 |
| NTSC scanlines per frame | 263 | 263 | 1.000 |
| NTSC sysclk per scanline x100 | 217248 | 217271 (215288) | 1.000 |
| PAL scanlines per frame | 314 | 314 | 1.000 |
| PAL sysclk per scanline x100 | 216760 | 218797 (216800) | 1.009 |
| 0132C BIOS r1 8-bit | 502 | 502 | 1.000 |
| 0132C BIOS r1 16-bit | 802 | 802 | 1.000 |
| 0132C BIOS r1 32-bit | 1402 | 1402 | 1.000 |
| 0132C BIOS r3 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 16-bit | 1202 | 1200 | 0.998 |
| 0132C BIOS r3 32-bit | 2202 | 2200 | 0.999 |
| 0132C BIOS r7 8-bit | 1102 | 1102 | 1.000 |
| 0132C BIOS r7 16-bit | 2002 | 2002 | 1.000 |
| 0132C BIOS r7 32-bit | 3802 | 3802 | 1.000 |
| 0132C BIOS r15 8-bit | 1902 | 1902 | 1.000 |
| 0132C BIOS r15 16-bit | 3602 | 3602 | 1.000 |
| 0132C BIOS r15 32-bit | 7002 | 7002 | 1.000 |
| 0132C BIOS r3 rec 8-bit | 1296 | 1294 | 0.998 |
| 0132C BIOS r3 rec 16-bit | 2896 | 2894 | 0.999 |
| 0132C BIOS r3 rec 32-bit | 6096 | 6094 | 1.000 |
| 0132C BIOS r3 hold 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 hold 16-bit | 1202 | 1200 | 0.998 |
| 0132C BIOS r3 hold 32-bit | 2202 | 2200 | 0.999 |
| 0132C BIOS r3 float 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 float 16-bit | 1502 | 1500 | 0.999 |
| 0132C BIOS r3 float 32-bit | 3102 | 3100 | 0.999 |
| 0132C BIOS r3 pre 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 pre 16-bit | 1202 | 1200 | 0.998 |
| 0132C BIOS r3 pre 32-bit | 2202 | 2200 | 0.999 |
| 0132C BIOS r3 rec+pre 8-bit | 1296 | 1294 | 0.998 |
| 0132C BIOS r3 rec+pre 16-bit | 2896 | 2894 | 0.999 |
| 0132C BIOS r3 rec+pre 32-bit | 6096 | 6094 | 1.000 |
| 0132C BIOS r3 all 8-bit | 1593 | 1591 | 0.999 |
| 0132C BIOS r3 all 16-bit | 3593 | 3591 | 0.999 |
| 0132C BIOS r3 all 32-bit | 7593 | 7591 | 1.000 |
| 0132C BIOS r3 8bit 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 8bit 16-bit | 1202 | 1200 | 0.998 |
| 0132C BIOS r3 8bit 32-bit | 2202 | 2200 | 0.999 |
| 0132C BIOS r3 16bit 8-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 16bit 16-bit | 702 | 700 | 0.997 |
| 0132C BIOS r3 16bit 32-bit | 1202 | 1200 | 0.998 |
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
| 0132C EXP1 r3 rec+pre 32-bit | 6096 | 6093 | 1.000 |
| 0132C EXP1 r3 all 8-bit | 1593 | 1590 | 0.998 |
| 0132C EXP1 r3 all 16-bit | 3593 | 3590 | 0.999 |
| 0132C EXP1 r3 all 32-bit | 7593 | 7590 | 1.000 |
| 0132C EXP1 r3 8bit 8-bit | 702 | 699 | 0.996 |
| 0132C EXP1 r3 8bit 16-bit | 1202 | 1199 | 0.998 |
| 0132C EXP1 r3 8bit 32-bit | 2202 | 2199 | 0.999 |
| 0132C EXP1 r3 16bit 8-bit | 702 | 699 | 0.996 |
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
| 31125 BIOS r3 rec 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 rec 16-bit | 1602 | 1600 | 0.999 |
| 31125 BIOS r3 rec 32-bit | 3402 | 3400 | 0.999 |
| 31125 BIOS r3 hold 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 hold 16-bit | 1202 | 1200 | 0.998 |
| 31125 BIOS r3 hold 32-bit | 2202 | 2200 | 0.999 |
| 31125 BIOS r3 float 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 float 16-bit | 1302 | 1300 | 0.998 |
| 31125 BIOS r3 float 32-bit | 2502 | 2500 | 0.999 |
| 31125 BIOS r3 pre 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 pre 16-bit | 1202 | 1200 | 0.998 |
| 31125 BIOS r3 pre 32-bit | 2202 | 2200 | 0.999 |
| 31125 BIOS r3 rec+pre 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 rec+pre 16-bit | 1602 | 1600 | 0.999 |
| 31125 BIOS r3 rec+pre 32-bit | 3402 | 3400 | 0.999 |
| 31125 BIOS r3 all 8-bit | 702 | 700 | 0.997 |
| 31125 BIOS r3 all 16-bit | 1802 | 1800 | 0.999 |
| 31125 BIOS r3 all 32-bit | 4002 | 4000 | 1.000 |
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
| op00 sf0: FLAG after the last state | matches |
| op00 sf1: FLAG after the last state | matches |
| op02 sf0: FLAG after the last state | **differs** |
| op02 sf1: FLAG after the last state | **differs** |
| op03 sf0: FLAG after the last state | **differs** |
| op03 sf1: FLAG after the last state | **differs** |
| op04 sf0: FLAG after the last state | **differs** |
| op04 sf1: FLAG after the last state | **differs** |
| op05 sf0: FLAG after the last state | **differs** |
| op05 sf1: FLAG after the last state | **differs** |
| op07 sf0: FLAG after the last state | matches |
| op07 sf1: FLAG after the last state | matches |
| op08 sf0: FLAG after the last state | matches |
| op08 sf1: FLAG after the last state | matches |
| op09 sf0: FLAG after the last state | matches |
| op09 sf1: FLAG after the last state | matches |
| op0a sf0: FLAG after the last state | **differs** |
| op0a sf1: FLAG after the last state | matches |
| op0b sf0: FLAG after the last state | **differs** |
| op0b sf1: FLAG after the last state | **differs** |
| op0d sf0: FLAG after the last state | **differs** |
| op0d sf1: FLAG after the last state | matches |
| op0e sf0: FLAG after the last state | **differs** |
| op0e sf1: FLAG after the last state | matches |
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
| op1a sf1: FLAG after the last state | matches |
| op1d sf0: FLAG after the last state | **differs** |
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
| op26 sf0: FLAG after the last state | matches |
| op26 sf1: FLAG after the last state | matches |
| op27 sf0: FLAG after the last state | matches |
| op27 sf1: FLAG after the last state | matches |
| op2b sf0: FLAG after the last state | matches |
| op2b sf1: FLAG after the last state | matches |
| op2c sf0: FLAG after the last state | matches |
| op2c sf1: FLAG after the last state | matches |
| op2f sf0: FLAG after the last state | **differs** |
| op2f sf1: FLAG after the last state | **differs** |
| op31 sf0: FLAG after the last state | **differs** |
| op31 sf1: FLAG after the last state | matches |
| op32 sf0: FLAG after the last state | **differs** |
| op32 sf1: FLAG after the last state | matches |
| op33 sf0: FLAG after the last state | **differs** |
| op33 sf1: FLAG after the last state | matches |
| op34 sf0: FLAG after the last state | matches |
| op34 sf1: FLAG after the last state | matches |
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
| R: status before | matches |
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
| FIFO, first read 16: JOY_STAT before | matches |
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
| tri 4b 8x8 opaque | 460 | 469 (465) | 1.020 |
| tri 4b 16x16 opaque | 591 | 608 (602) | 1.028 |
| tri 4b 32x32 opaque | 1000 | 992 (983) | 0.992 |
| tri 4b 64x64 opaque | 2628 | 2658 (2634) | 1.012 |
| tri 4b 8x8 semi0 | 454 | 449 (445) | 0.989 |
| tri 4b 16x16 semi0 | 589 | 608 (602) | 1.031 |
| tri 4b 32x32 semi0 | 1048 | 1034 (1025) | 0.987 |
| tri 4b 64x64 semi0 | 2795 | 2610 (2586) | 0.934 |
| tri 8b 8x8 opaque | 459 | 465 (461) | 1.014 |
| tri 8b 16x16 opaque | 589 | 608 (602) | 1.031 |
| tri 8b 32x32 opaque | 1000 | 990 (981) | 0.990 |
| tri 8b 64x64 opaque | 3986 | 3990 (3954) | 1.001 |
| tri 8b 8x8 semi0 | 454 | 465 (461) | 1.025 |
| tri 8b 16x16 semi0 | 589 | 608 (602) | 1.031 |
| tri 8b 32x32 semi0 | 1049 | 1034 (1025) | 0.986 |
| tri 8b 64x64 semi0 | 3716 | 3301 (3271) | 0.888 |
| *G13 textured triangle batches: per-prim x100 (median), batch min/med/max, K* | | | |
| tri 4b 8x8 opaque K | 378.75 | 373 (370) | 0.986 |
| tri 4b 16x16 opaque K | 487.87 | 497 (492.37) | 1.019 |
| tri 4b 32x32 opaque K | 927.62 | 921 (912.62) | 0.993 |
| tri 4b 64x64 opaque K | 2559 | 2554 (2530) | 0.998 |
| tri 4b 8x8 semi0 K | 401.25 | 390 (386.12) | 0.971 |
| tri 4b 16x16 semi0 K | 537 | 532 (527.62) | 0.992 |
| tri 4b 32x32 semi0 K | 1003 | 1016 (1007) | 1.013 |
| tri 4b 64x64 semi0 K | 2758 | 2758 (2733) | 1.000 |
| tri 8b 8x8 opaque K | 378.75 | 373 (369.62) | 0.985 |
| tri 8b 16x16 opaque K | 488.12 | 497 (492.87) | 1.019 |
| tri 8b 32x32 opaque K | 931.25 | 931 (922.87) | 1.000 |
| tri 8b 64x64 opaque K | 4114 | 4045 (4008) | 0.983 |
| tri 8b 8x8 semi0 K | 401.12 | 408 (403.87) | 1.016 |
| tri 8b 16x16 semi0 K | 533.87 | 578 (573) | 1.083 |
| tri 8b 32x32 semi0 K | 1000 | 1045 (1036) | 1.045 |
| tri 8b 64x64 semi0 K | 4564 | 4574 (4532) | 1.002 |
| sprite 4b O opaque K | 2525 | 2522 (2499) | 0.999 |
| sprite 4b O semi0 K | 3999 | 3972 (3936) | 0.993 |
| quad 4b O opaque K | 4805 | 4861 (4817) | 1.012 |
| quad 4b O semi0 K | 5142 | 5131 (5084) | 0.998 |
| sprite 8b O opaque K | 8153 | 8119 (8045) | 0.996 |
| sprite 8b O semi0 K | 10070 | 10087 (9995) | 1.002 |
| quad 8b O opaque K | 9980 | 10094 (10002) | 1.011 |
| quad 8b O semi0 K | 11443 | 11653 (11547) | 1.018 |
| *G13L semi / checked lines (K back to back)* | | | |
| line semi h 10 rows | 198.40 | 198 (196.68) | 1.000 |
| line flat h 10 rows | 198.25 | 193 (191.40) | 0.974 |
| line semi gour h 100 | 339.15 | 347 (343.40) | 1.022 |
| line semi gour h 300 | 552.53 | 549 (543.62) | 0.993 |
| line semi gour v 100 | 1017 | 1114 (1103) | 1.095 |
| line chk v 100 | 955.03 | 1088 (1078) | 1.139 |
| line chk h 100 | 281.40 | 283 (280.50) | 1.006 |
| sprite 15b 8x8 K64 | 200.43 | 200 (198.39) | 0.999 |
| sprite 15b 16x16 K64 | 321.29 | 329 (325.71) | 1.023 |
| sprite 15b 32x32 K64 | 779.21 | 791 (784.18) | 1.016 |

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
| rect 1x1 (68) poll-26 med | 75 | 78 (77) | 1.036 |
| rect 1x1 (68) bit-26 low | 16 | 16 | 1.009 |
| rect 1x1 (68) bit-26 high | 89 | 92 (91) | 1.032 |
| rect 8x8 (70) poll-26 med | 123 | 129 (128) | 1.050 |
| rect 8x8 (70) bit-26 low | 16 | 16 | 1.009 |
| rect 8x8 (70) bit-26 high | 137 | 143 (142) | 1.046 |
| rect 16x16 (78) poll-26 med | 237 | 249 (247) | 1.052 |
| rect 16x16 (78) bit-26 low | 16 | 16 | 1.009 |
| rect 16x16 (78) bit-26 high | 249 | 246 (244) | 0.989 |
| rect var 16x16 (60) poll-26 med | 256 | 253 (251) | 0.989 |
| rect var 16x16 (60) bit-26 low | 16 | 16 | 1.009 |
| rect var 16x16 (60) bit-26 high | 286 | 267 (265) | 0.935 |
| sprite 16x16 4-bit (7C) poll-26 med | 272 | 253 (251) | 0.931 |
| sprite 16x16 4-bit (7C) bit-26 low | 16 | 16 | 1.009 |
| sprite 16x16 4-bit (7C) bit-26 high | 271 | 267 (265) | 0.987 |
| sprite 16x16 15-bit (7C) poll-26 med | 256 | 253 (251) | 0.989 |
| sprite 16x16 15-bit (7C) bit-26 low | 16 | 16 | 1.009 |
| sprite 16x16 15-bit (7C) bit-26 high | 270 | 267 (265) | 0.991 |
| tri 3px flat (20) poll-26 med | 133 | 137 (136) | 1.032 |
| tri 3px flat (20) bit-26 low | 16 | 16 | 1.009 |
| tri 3px flat (20) bit-26 high | 147 | 151 (150) | 1.030 |
| tri 3px tex 4-bit (24) poll-26 med | 292 | 287 (284) | 0.982 |
| tri 3px tex 4-bit (24) bit-26 low | 16 | 16 | 1.009 |
| tri 3px tex 4-bit (24) bit-26 high | 306 | 301 (298) | 0.983 |
| tri 3px tex 15-bit (24) poll-26 med | 292 | 287 (284) | 0.982 |
| tri 3px tex 15-bit (24) bit-26 low | 16 | 16 | 1.009 |
| tri 3px tex 15-bit (24) bit-26 high | 306 | 301 (298) | 0.983 |
| fill 16x16 (02) poll-26 med | 176 | 185 (183) | 1.049 |
| fill 16x16 (02) bit-26 low | 16 | 16 | 1.009 |
| fill 16x16 (02) bit-26 high | 190 | 199 (197) | 1.046 |

#### GPUPRIM  Primitive timing by size and format

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| Sprite 4-bit 16x16 | 220.68 | 238.98 | 1.083 |
| Sprite 4-bit 64x64 | 2323 | 2308 | 0.994 |
| Sprite 4-bit 256x240 | 72718 | 72502 | 0.997 |
| Sprite 4-bit 64x64 semi | 3692 | 3660 | 0.991 |
| Quad tex 4-bit 128 | 38122 | 37821 | 0.992 |
| Quad tex 4-bit 128 semi | 43641 | 43347 | 0.993 |
| Sprite 8-bit 16x16 | 220.14 | 213.68 | 0.971 |
| Sprite 8-bit 64x64 | 7671 | 7656 | 0.998 |
| Sprite 8-bit 256x240 | 113732 | 112602 | 0.990 |
| Sprite 8-bit 64x64 semi | 9510 | 9553 | 1.005 |
| Quad tex 8-bit 128 | 57435 | 56480 | 0.983 |
| Quad tex 8-bit 128 semi | 64554 | 63714 | 0.987 |
| Sprite 15-bit 16x16 | 220.14 | 214.22 | 0.973 |
| Sprite 15-bit 64x64 | 12446 | 12274 | 0.986 |
| Sprite 15-bit 256x240 | 183920 | 181875 | 0.989 |
| Sprite 15-bit 64x64 semi | 14554 | 14335 | 0.985 |
| Quad tex 15-bit 128 | 93347 | 93160 | 0.998 |
| Quad tex 15-bit 128 semi | 101607 | 100933 | 0.993 |
| Tri flat 3px | 69.32 | 67.92 | 0.980 |
| Tri tex 15-bit 3px | 165.45 | 165.02 | 0.997 |
| Tri gouraud 64x64 | 2420 | 2417 | 0.999 |
| Rect flat 1x1 | 67.17 | 59.53 | 0.886 |
| Rect flat 8x8 | 93.33 | 89.99 | 0.964 |
| Rect flat 16x16 | 214.22 | 214.65 | 1.002 |
| Fill 16x16 (02h) | 142.95 | 142.95 | 1.000 |
| Line flat 100 horiz | 157.38 | 155.01 | 0.985 |
| Line flat 100 diag | 535.23 | 533.94 | 0.998 |
| Line gouraud 100 | 429.09 | 427.15 | 0.995 |
| Line semi 100 | 489.16 | 511.33 | 1.045 |
| Polyline 8 points | 1137 | 1122 | 0.987 |

#### LINESWEEP  GPU line cost by length and angle (flat, gouraud, semi)

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| flat dx 10 dy 0: CPU cycles per primitive | 89.78 | 91 (89.99) | 1.012 |
| flat dx 25 dy 0: CPU cycles per primitive | 107.65 | 109 (108.08) | 1.013 |
| flat dx 50 dy 0: CPU cycles per primitive | 126.81 | 127 (125.95) | 1.002 |
| flat dx 100 dy 0: CPU cycles per primitive | 179.34 | 182 (179.99) | 1.013 |
| flat dx 200 dy 0: CPU cycles per primitive | 280.75 | 282 (279.02) | 1.003 |
| flat dx 0 dy 10: CPU cycles per primitive | 127.78 | 127 (126.05) | 0.996 |
| flat dx 0 dy 25: CPU cycles per primitive | 198.07 | 200 (198.07) | 1.009 |
| flat dx 0 dy 50: CPU cycles per primitive | 321.44 | 327 (324.02) | 1.017 |
| flat dx 0 dy 100: CPU cycles per primitive | 559.13 | 563 (558.05) | 1.007 |
| flat dx 0 dy 200: CPU cycles per primitive | 1037 | 1036 (1026) | 0.998 |
| flat dx 100 dy 10: CPU cycles per primitive | 296.68 | 291 (287.85) | 0.979 |
| flat dx 100 dy 25: CPU cycles per primitive | 330.27 | 327 (324.02) | 0.990 |
| flat dx 100 dy 50: CPU cycles per primitive | 383.66 | 382 (378.06) | 0.994 |
| flat dx 100 dy 75: CPU cycles per primitive | 446.96 | 445 (441.14) | 0.996 |
| flat dx 100 dy 100: CPU cycles per primitive | 558.91 | 563 (558.05) | 1.008 |
| gouraud dx 100 dy 0: CPU cycles per primitive | 253.62 | 256 (254.05) | 1.011 |
| gouraud dx 100 dy 10: CPU cycles per primitive | 359.98 | 365 (362.13) | 1.015 |
| gouraud dx 100 dy 25: CPU cycles per primitive | 399.16 | 393 (389.47) | 0.985 |
| gouraud dx 100 dy 50: CPU cycles per primitive | 455.79 | 456 (452.13) | 1.001 |
| gouraud dx 100 dy 75: CPU cycles per primitive | 522.31 | 520 (514.99) | 0.995 |
| gouraud dx 100 dy 100: CPU cycles per primitive | 629.75 | 638 (632.12) | 1.013 |
| semi dx 100 dy 0: CPU cycles per primitive | 195.06 | 191 (189.24) | 0.979 |
| semi dx 100 dy 10: CPU cycles per primitive | 301.63 | 302 (299.26) | 1.001 |
| semi dx 100 dy 25: CPU cycles per primitive | 342.97 | 342 (339.31) | 0.998 |
| semi dx 100 dy 50: CPU cycles per primitive | 504.87 | 541 (536.31) | 1.072 |
| semi dx 100 dy 75: CPU cycles per primitive | 695.84 | 723 (716.73) | 1.040 |
| semi dx 100 dy 100: CPU cycles per primitive | 881.22 | 903 (895.21) | 1.025 |

#### SPRSIZE  GPU sprite cost by size, 4-bit CLUT

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 4-bit sprite 8x8: CPU cycles per primitive | 93.11 | 94 (93.33) | 1.012 |
| 4-bit sprite 16x16: CPU cycles per primitive | 214.22 | 209 (207.33) | 0.977 |
| 4-bit sprite 24x24: CPU cycles per primitive | 390.05 | 390 (386.82) | 1.001 |
| 4-bit sprite 32x32: CPU cycles per primitive | 651.82 | 647 (641.59) | 0.993 |
| 4-bit sprite 48x48: CPU cycles per primitive | 1340 | 1351 (1339) | 1.008 |
| 4-bit sprite 64x64: CPU cycles per primitive | 2321 | 2316 (2295) | 0.998 |

#### SPRSIZE8  GPU sprite cost by size, 8-bit CLUT

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| 8-bit sprite 8x8: CPU cycles per primitive | 93.22 | 94 (93.44) | 1.012 |
| 8-bit sprite 16x16: CPU cycles per primitive | 214.22 | 209 (207.33) | 0.977 |
| 8-bit sprite 24x24: CPU cycles per primitive | 390.05 | 390 (386.82) | 1.001 |
| 8-bit sprite 32x32: CPU cycles per primitive | 652.35 | 647 (641.59) | 0.993 |
| 8-bit sprite 48x48: CPU cycles per primitive | 3349 | 3373 (3343) | 1.007 |
| 8-bit sprite 64x64: CPU cycles per primitive | 7663 | 7718 (7647) | 1.007 |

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
| E6 mask 0: final GPUSTAT | matches |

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
| B0: output words read when B's command went in | matches |
| B0: output words read when B's last word went in | matches |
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
| B0 chunk 3: status | **differs** |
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
| B0 chunk 9: status | matches |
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
| B1: output words read when B's command went in | matches |
| B1: output words read when B's last word went in | matches |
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
| B1 chunk 3: status | matches |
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
| B1 chunk 9: status | matches |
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
| C chunk 3: status | matches |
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
| C chunk 9: status | matches |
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
| blocks 1 end flag 1, pitch | 17568 | 17592 | 1.001 |
| blocks 2 end flag 1, pitch | 39120 | 39104 | 1.000 |
| blocks 4 end flag 1, pitch | 82112 | 82120 | 1.000 |
| *6 PMON: voice 1 (2 blocks, pitch 1000) modulated by voice 0; KON1 -> ENDX bit 1,* | | | |
| PMON off (control) | 39032 | 39064 | 1.001 |
| PMON, voice 0 +0x2000 | 32896 | 32920 | 1.001 |
| PMON, voice 0 -0x2000 | 49784 | 49816 | 1.001 |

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
| readback after 4-word warm-up: offset of 0x4000 | matches |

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
| Init ACK | 69896 | 69924 | 1.000 |
| Init complete | 4369768 | 4065488 | 0.930 |
| Nop (GetStat) ACK | 39000 | 39084 | 1.002 |
| Mute ACK | 44400 | 44488 | 1.002 |
| Demute ACK | 46800 | 46882 | 1.002 |
| Setloc ACK | 58000 | 58094 | 1.002 |
| Setmode ACK | 44200 | 44294 | 1.002 |
| *2* | | | |
| Setloc ACK | 43864 | 53512 | 1.220 |
| ReadN ACK | 43568 | 34028 | 0.781 |
| First sector | 4030000 | 4170876 | 1.035 |
| Next sectors | 451240 | 451471 | 1.001 |
| Pause ACK | 40200 | 40376 | 1.004 |
| Pause complete | 3790000 | 3755848 | 0.991 |
| *3* | | | |
| Setloc ACK | 38116 | 41168 | 1.080 |
| *2* | | | |
| ReadN ACK | 60024 | 51864 | 0.864 |
| First sector | 24661000 | 20537376 | 0.833 |
| Next sectors | 225510 | 225679 | 1.001 |
| Pause ACK | 40200 | 23628 | 0.588 |
| Pause complete | 1910000 | 1880772 | 0.985 |

#### CDPHASE  Pause IRQ order and seek phase

| Measurement | PlayStation | Pocket | Ratio |
|---|---:|---:|---:|
| Pause #1 +0 ms INT2 clocks | 3818768 | 3796280 | 0.994 |
| Pause #2 +0 ms INT2 clocks | 3796296 | 3796240 | 1.000 |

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
| GPU only (no CPU loop) / GPU VSync->DMA2 done | 98873 | 92010 | 0.931 |
| GPU only (no CPU loop) / GPU VSync->idle | 99407 | 92475 | 0.930 |
| GPU only (no CPU loop) / OTC | 1146 | 1147 | 1.001 |
| CPU alone / CPU pass length (sysclk x100) | 39.40 | 37.91 | 0.962 |
| CPU-IO (I_STAT, CD stat) / CPU pass length (sysclk x100) | 64.47 | 62.64 | 0.972 |
| +GPU / CPU pass length (sysclk x100) | 39.90 | 38.57 | 0.967 |
| +GPU / GPU VSync->DMA2 done | 99270 | 91826 | 0.925 |
| +GPU / GPU VSync->idle | 100194 | 92633 | 0.925 |
| +GPU / OTC | 1145 | 1147 | 1.002 |
| +CD 2x / CPU pass length (sysclk x100) | 49.82 | 47.57 | 0.955 |
| +CD 2x / CD INT1 interval | 225792 | 225792 | 1.000 |
| +CD 2x / CD entry->DMA3 done | 46371 | 46463 | 1.002 |
| +CD 2x / CD DMA3 585 words | 46195 | 46311 | 1.003 |
| +SPU / CPU pass length (sysclk x100) | 42.26 | 41.03 | 0.971 |
| +SPU / SPU 4KB block-set | 70778 | 70385 | 0.994 |
| +MDEC / CPU pass length (sysclk x100) | 42.39 | 40.88 | 0.964 |
| +MDEC / MDEC 16 MB in+out | 49855 | 49434 | 0.992 |
| ALL (2x) / CPU pass length (sysclk x100) | 58.17 | 58.61 | 1.008 |
| ALL (2x) / GPU VSync->DMA2 done | 122071 | 110404 | 0.904 |
| ALL (2x) / GPU VSync->idle | 123145 | 111827 | 0.908 |
| ALL (2x) / OTC | 1249 | 1250 | 1.001 |
| ALL (2x) / CD INT1 interval | 225792 | 225794 | 1.000 |
| ALL (2x) / CD entry->DMA3 done | 46610 | 46660 | 1.001 |
| ALL (2x) / CD DMA3 585 words | 46410 | 46490 | 1.002 |
| ALL (2x) / SPU 4KB block-set | 90642 | 90296 | 0.996 |
| ALL (2x) / MDEC 16 MB in+out | 61861 | 62002 | 1.002 |
| ALL-GPU / CPU pass length (sysclk x100) | 58.04 | 56.82 | 0.979 |
| ALL-GPU / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-GPU / CD entry->DMA3 done | 46485 | 46555 | 1.002 |
| ALL-GPU / CD DMA3 585 words | 46293 | 46402 | 1.002 |
| ALL-GPU / SPU 4KB block-set | 88093 | 88387 | 1.003 |
| ALL-GPU / MDEC 16 MB in+out | 61636 | 61995 | 1.006 |
| ALL-CD / CPU pass length (sysclk x100) | 46.47 | 45.48 | 0.979 |
| ALL-CD / GPU VSync->DMA2 done | 100657 | 93441 | 0.928 |
| ALL-CD / GPU VSync->idle | 101683 | 94388 | 0.928 |
| ALL-CD / OTC | 1250 | 1253 | 1.002 |
| ALL-CD / SPU 4KB block-set | 72684 | 71683 | 0.986 |
| ALL-CD / MDEC 16 MB in+out | 49908 | 49537 | 0.993 |
| ALL-SPU / CPU pass length (sysclk x100) | 54.28 | 52.70 | 0.971 |
| ALL-SPU / GPU VSync->DMA2 done | 121510 | 109940 | 0.905 |
| ALL-SPU / GPU VSync->idle | 122561 | 111310 | 0.908 |
| ALL-SPU / OTC | 1177 | 1175 | 0.998 |
| ALL-SPU / CD INT1 interval | 225792 | 225791 | 1.000 |
| ALL-SPU / CD entry->DMA3 done | 46572 | 46579 | 1.000 |
| ALL-SPU / CD DMA3 585 words | 46385 | 46429 | 1.001 |
| ALL-SPU / MDEC 16 MB in+out | 61838 | 62032 | 1.003 |
| ALL-MDEC / CPU pass length (sysclk x100) | 54.07 | 53.36 | 0.987 |
| ALL-MDEC / GPU VSync->DMA2 done | 119323 | 116012 | 0.972 |
| ALL-MDEC / GPU VSync->idle | 120368 | 116965 | 0.972 |
| ALL-MDEC / OTC | 1212 | 1222 | 1.008 |
| ALL-MDEC / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-MDEC / CD entry->DMA3 done | 46581 | 46564 | 1.000 |
| ALL-MDEC / CD DMA3 585 words | 46398 | 46410 | 1.000 |
| ALL-MDEC / SPU 4KB block-set | 89982 | 88556 | 0.984 |
| ALL-load (no RAM sw) / CPU pass length (sysclk x100) | 49.91 | 60.13 | 1.205 |
| ALL-load (no RAM sw) / GPU VSync->DMA2 done | 119992 | 110374 | 0.920 |
| ALL-load (no RAM sw) / GPU VSync->idle | 121940 | 111749 | 0.916 |
| ALL-load (no RAM sw) / OTC | 1245 | 1252 | 1.006 |
| ALL-load (no RAM sw) / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-load (no RAM sw) / CD entry->DMA3 done | 46550 | 46667 | 1.003 |
| ALL-load (no RAM sw) / CD DMA3 585 words | 46369 | 46496 | 1.003 |
| ALL-load (no RAM sw) / SPU 4KB block-set | 90033 | 90282 | 1.003 |
| ALL-load (no RAM sw) / MDEC 16 MB in+out | 61502 | 62021 | 1.008 |
| ALL-stores (4 RAM sw) / CPU pass length (sysclk x100) | 31.83 | 37.04 | 1.164 |
| ALL-stores (4 RAM sw) / GPU VSync->DMA2 done | 122305 | 111683 | 0.913 |
| ALL-stores (4 RAM sw) / GPU VSync->idle | 123691 | 112969 | 0.913 |
| ALL-stores (4 RAM sw) / OTC | 1246 | 1252 | 1.005 |
| ALL-stores (4 RAM sw) / CD INT1 interval | 225792 | 225791 | 1.000 |
| ALL-stores (4 RAM sw) / CD entry->DMA3 done | 46627 | 46667 | 1.001 |
| ALL-stores (4 RAM sw) / CD DMA3 585 words | 46444 | 46499 | 1.001 |
| ALL-stores (4 RAM sw) / SPU 4KB block-set | 90159 | 90662 | 1.006 |
| ALL-stores (4 RAM sw) / MDEC 16 MB in+out | 61491 | 62047 | 1.009 |
| ALL-tie (DPCR 0x0BBBBBBB) / CPU pass length (sysclk x100) | 58.69 | 59.01 | 1.005 |
| ALL-tie (DPCR 0x0BBBBBBB) / GPU VSync->DMA2 done | 121455 | 116922 | 0.963 |
| ALL-tie (DPCR 0x0BBBBBBB) / GPU VSync->idle | 123046 | 118050 | 0.959 |
| ALL-tie (DPCR 0x0BBBBBBB) / OTC | 1242 | 1251 | 1.007 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD INT1 interval | 225792 | 225792 | 1.000 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD entry->DMA3 done | 46504 | 46566 | 1.001 |
| ALL-tie (DPCR 0x0BBBBBBB) / CD DMA3 585 words | 46305 | 46404 | 1.002 |
| ALL-tie (DPCR 0x0BBBBBBB) / SPU 4KB block-set | 88012 | 88468 | 1.005 |
| ALL-tie (DPCR 0x0BBBBBBB) / MDEC 16 MB in+out | 61628 | 62818 | 1.019 |
| +CD 1x / CPU pass length (sysclk x100) | 43.83 | 42.50 | 0.970 |
| +CD 1x / CD INT1 interval | 451550 | 451584 | 1.000 |
| +CD 1x / CD entry->DMA3 done | 46365 | 46457 | 1.002 |
| +CD 1x / CD DMA3 585 words | 46194 | 46312 | 1.003 |
| +CD 1x / LBA steps 1/2/3+/repeat/back: | 163 | 162 (161) | 0.997 |
| ALL (1x) / CPU pass length (sysclk x100) | 52.38 | 51.03 | 0.974 |
| ALL (1x) / GPU VSync->DMA2 done | 111428 | 101985 | 0.915 |
| ALL (1x) / GPU VSync->idle | 112559 | 103432 | 0.919 |
| ALL (1x) / OTC | 1248 | 1254 | 1.005 |
| ALL (1x) / CD INT1 interval | 451495 | 451584 | 1.000 |
| ALL (1x) / CD entry->DMA3 done | 46644 | 46668 | 1.001 |
| ALL (1x) / CD DMA3 585 words | 46439 | 46489 | 1.001 |
| ALL (1x) / LBA steps 1/2/3+/repeat/back: | 164 | 163 (162) | 0.997 |
| ALL (1x) / SPU 4KB block-set | 81035 | 79923 | 0.986 |
| ALL (1x) / MDEC 16 MB in+out | 55482 | 55093 | 0.993 |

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
| sw + 0 nops, none | 4006 | 4006 | 1.000 |
| sw + 0 nops, self 0w | 13207 | 13424 | 1.016 |
| sw + 0 nops, self 4w | 11048 | 10663 | 0.965 |
| sw + 2 nops, none | 6004 | 6006 | 1.000 |
| sw + 2 nops, self 0w | 13202 | 13428 | 1.017 |
| sw + 2 nops, self 4w | 11048 | 10667 | 0.966 |
| sw + 4 nops, none | 8004 | 8006 | 1.000 |
| sw + 4 nops, self 0w | 13202 | 13442 | 1.018 |
| sw + 4 nops, self 4w | 11048 | 10665 | 0.965 |
| sw + 8 nops, none | 12004 | 12006 | 1.000 |
| sw + 8 nops, self 0w | 13215 | 14179 | 1.073 |
| sw + 8 nops, self 4w | 12011 | 12005 | 1.000 |
| sw + 12 nops, none | 16004 | 16006 | 1.000 |
| sw + 12 nops, self 0w | 16008 | 16006 | 1.000 |
| sw + 12 nops, self 4w | 16009 | 16014 | 1.000 |
| sw + 16 nops, none | 20004 | 20006 | 1.000 |
| sw + 16 nops, self 0w | 20010 | 20011 | 1.000 |
| sw + 16 nops, self 4w | 20004 | 20008 | 1.000 |
| lw/0 nops/sw, none | 14225 | 14228 | 1.000 |
| lw/0 nops/sw, self 0w | 25595 | 25597 | 1.000 |
| lw/0 nops/sw, self 4w | 25575 | 25627 | 1.002 |
| lw/2 nops/sw, none | 15069 | 15069 | 1.000 |
| lw/2 nops/sw, self 0w | 25607 | 25605 | 1.000 |
| lw/2 nops/sw, self 4w | 25575 | 25628 | 1.002 |
| lw/4 nops/sw, none | 15069 | 15058 | 0.999 |
| lw/4 nops/sw, self 0w | 25608 | 25598 | 1.000 |
| lw/4 nops/sw, self 4w | 25575 | 25628 | 1.002 |
| lw/8 nops/sw, none | 16004 | 17064 | 1.066 |
| lw/8 nops/sw, self 0w | 25607 | 25600 | 1.000 |
| lw/8 nops/sw, self 4w | 25575 | 25627 | 1.002 |
| scratchpad sw, self 4w | 4005 | 4010 | 1.001 |
| scratchpad sw, none | 4004 | 4005 | 1.000 |
| sw, none | 4006 | 4006 | 1.000 |
| sw, SPU BS16 BA16 | 4261 | 4195 | 0.985 |
| sw, GPU NOPs BS16 BA256 | 9323 | 9477 | 1.017 |
| sw, OTC 4096 | 4006 | 4006 | 1.000 |
| lw/sw, none | 14228 | 14227 | 1.000 |
| lw/sw, SPU BS16 BA16 | 15153 | 15196 | 1.003 |
| lw/sw, GPU NOPs BS16 BA256 | 18767 | 19222 | 1.024 |
| lw/sw, OTC 4096 | 14220 | 14224 | 1.000 |
| ALU, none | 4003 | 4003 | 1.000 |
| ALU, SPU BS16 BA16 | 3943 | 3941 | 0.999 |
| ALU, GPU NOPs BS16 BA256 | 4007 | 3995 | 0.997 |
| ALU, OTC 4096 | 6 | 6 | 1.000 |
| BA16 BS 1 tight | 976 | 994 | 1.018 |
| BA16 BS 1 sparse | 992 | 1000 | 1.008 |
| BA16 BS 2 tight | 1912 | 1960 | 1.025 |
| BA16 BS 2 sparse | 1912 | 1973 | 1.032 |
| BA16 BS 4 tight | 4244 | 4147 | 0.977 |
| BA16 BS 4 sparse | 4272 | 4162 | 0.974 |
| BA16 BS 16 tight | 16616 | 16654 | 1.002 |
| BA16 BS 16 sparse | 16615 | 16686 | 1.004 |
| BA1 after mode switch | 276 | 248 | 0.899 |
| BA1 after SPUSTAT busy clear | 198 | 248 | 1.253 |
| BA1 second, no mode switch | 71 | 73 | 1.028 |
| BA4 after mode switch | 422 | 531 | 1.258 |
| BA4 second, no mode switch | 396 | 525 | 1.326 |
| 16 empty nodes tight | 223 | 253 | 1.135 |
| 16 empty nodes sparse | 209 | 218 | 1.043 |
| 16 nodes x 4 NOPs tight | 388 | 368 | 0.948 |
| 16 nodes x 4 NOPs sparse | 397 | 370 | 0.932 |
| OT 1024 tight | 12170 | 12655 | 1.040 |
| OT 1024 sparse | 11734 | 11823 | 1.008 |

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
| BA 4 BS 4 | 867 | 854 | 0.985 |
| BA 4 BS 8 | 1683 | 1686 | 1.002 |
| BA 4 BS 16 | 3368 | 3398 | 1.009 |
| BA 16 BS 1 | 952 | 954 | 1.002 |
| BA 16 BS 2 | 1860 | 1918 | 1.031 |
| BA 16 BS 4 | 4220 | 4118 | 0.976 |
| BA 16 BS 8 | 8088 | 8214 | 1.016 |
| BA 16 BS 16 | 16592 | 16646 | 1.003 |
| read BA 1 BS 1 | 209 | 240 | 1.148 |
| read BA 1 BS 16 | 282 | 293 | 1.039 |
| read BA 16 BS 1 | 1139 | 1283 | 1.126 |
| read BA 16 BS 16 | 17015 | 16483 | 0.969 |
| k 0 N 1 | 43 | 41 | 0.953 |
| k 0 N 2 | 44 | 45 | 1.023 |
| k 0 N 4 | 64 | 65 | 1.016 |
| k 0 N 8 | 104 | 103 | 0.990 |
| k 0 N 16 | 184 | 189 | 1.027 |
| k 1 N 1 | 46 | 50 | 1.087 |
| k 1 N 2 | 50 | 49 | 0.980 |
| k 1 N 4 | 88 | 81 | 0.920 |
| k 1 N 8 | 146 | 145 | 0.993 |
| k 1 N 16 | 280 | 273 | 0.975 |
| k 2 N 1 | 53 | 43 | 0.811 |
| k 2 N 2 | 52 | 51 | 0.981 |
| k 2 N 4 | 86 | 85 | 0.988 |
| k 2 N 8 | 160 | 153 | 0.956 |
| k 2 N 16 | 290 | 296 | 1.021 |
| k 4 N 1 | 49 | 45 | 0.918 |
| k 4 N 2 | 56 | 55 | 0.982 |
| k 4 N 4 | 104 | 93 | 0.894 |
| k 4 N 8 | 170 | 169 | 0.994 |
| k 4 N 16 | 328 | 331 | 1.009 |
| NOPs BS 1 | 3089 | 3146 | 1.018 |
| NOPs BS 2 | 1572 | 1587 | 1.010 |
| NOPs BS 4 | 932 | 938 | 1.006 |
| NOPs BS 16 | 441 | 433 | 0.982 |
| NOPs BS 64 | 312 | 319 | 1.022 |
| A0 image BS 1 | 3089 | 3140 | 1.017 |
| A0 image BS 2 | 1573 | 1633 | 1.038 |
| A0 image BS 4 | 968 | 953 | 0.985 |
| A0 image BS 16 | 471 | 444 | 0.943 |
| A0 image BS 64 | 345 | 327 | 0.948 |
| OTC entries 256 | 294 | 293 | 0.997 |
| OTC entries 1024 | 1107 | 1106 | 0.999 |
| OT list entries 256 | 2646 | 2647 | 1.000 |
| OT list entries 1024 | 10500 | 10504 | 1.000 |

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
| sync mode 0 | 8994 | 8993 | 1.000 |
| sync mode 1 | 709 | 920 | 1.298 |
| sync mode 3 | 10874 | 10804 | 0.994 |
| no sync | 11999 | 11996 | 1.000 |
| *T1 hblank, window spin(40000)* | | | |
| sync mode 0 | 55 | 55 | 1.000 |
| sync mode 1 | 55 | 56 | 1.018 |
| no sync | 55 | 56 | 1.018 |
| *T2 sysclock/8, window spin(4000)* | | | |
| sync mode 1 | 1500 | 1499 | 0.999 |
| sync mode 2 | 1500 | 1500 | 1.000 |
| no sync | 1500 | 1500 | 1.000 |
| *D counter after the target: reset@target (0x0058) vs free run (0x0050), target 0* | | | |
| T0 reset@tgt at IRQ | 27 | 20 | 0.741 |
| T0 reset@tgt after spin | 451 | 439 | 0.973 |
| T0 free run at IRQ | 1053 | 1046 | 0.993 |
| T0 free run after spin | 1477 | 1465 | 0.992 |
| T1 reset@tgt at IRQ | 27 | 20 | 0.741 |
| T1 reset@tgt after spin | 451 | 439 | 0.973 |
| T1 free run at IRQ | 1053 | 1046 | 0.993 |
| T1 free run after spin | 1477 | 1465 | 0.992 |
| T2 reset@tgt at IRQ | 27 | 20 | 0.741 |
| T2 reset@tgt after spin | 451 | 439 | 0.973 |
| T2 free run at IRQ | 1053 | 1046 | 0.993 |
| T2 free run after spin | 1477 | 1465 | 0.992 |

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
| I_STAT poll, CPU IRQ off (reference) | 20 | 13 | 0.650 |
| cached / cached nop loop | 21 | 24 | 1.143 |
| cached / RAM load loop | 21 | 25 | 1.190 |
| cached / DIV + MFLO loop | 52 | 46 | 0.885 |
| cached / GTE nclip loop | 23 | 24 | 1.043 |
| cached / uncached nop loop | 25 | 24 | 0.960 |
| uncached handler, cached nop loop | 40 | 44 | 1.100 |
| uncached handler, RAM load loop | 45 | 46 | 1.022 |
| uncached handler, DIV + MFLO loop | 76 | 66 | 0.868 |
| uncached handler, GTE nclip loop | 40 | 44 | 1.100 |
| uncached handler, uncached nop loop | 44 | 46 | 1.045 |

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
| pad byte 0 RX median | 1444 | 1465 | 1.015 |
| pad byte 1 RX median | 1456 | 1400 | 0.962 |
| pad byte 2 RX median | 1450 | 1396 | 0.963 |
| pad byte 3 RX median | 1443 | 1397 | 0.968 |
| pad byte 4 RX median | 1438 | 1461 | 1.016 |
| card byte 0 RX median | 1459 | 1480 | 1.014 |
| card byte 0 ACK median | 1732 | 1735 | 1.002 |
| card byte 1 RX median | 1460 | 1462 | 1.001 |
| card byte 1 ACK median | 1794 | 1749 | 0.975 |
| card byte 2 RX median | 1526 | 1521 | 0.997 |
| card byte 2 ACK median | 1708 | 1694 | 0.992 |
| card byte 3 RX median | 1454 | 1460 | 1.004 |
| card byte 3 ACK median | 1633 | 1633 | 1.000 |
| card byte 4 RX median | 1459 | 1460 | 1.001 |
| card byte 4 ACK median | 1638 | 1620 | 0.989 |
| card byte 5 RX median | 1458 | 1469 | 1.008 |
| card byte 5 ACK median | 1726 | 1729 | 1.002 |
| card byte 6 RX median | 1451 | 1400 | 0.965 |

| Exact check | Pocket |
|---|---|
| card read bytes | matches |
| card read valid checksums | matches |
