# Analogizer code in 0.6.2 (work in progress)

`core_top.sv` here is a snapshot of the top file of a 0.6.2 test build, which is not released yet. It includes
the Analogizer modules (`psx_analogizer_top`, `psx_analogizer`, `psx_analogizer_yc`, `psx_snac`). It is for
reading only: the build scripts on this branch are the 0.6.1 ones and do not use it. The rest of the branch is
the same as `main`, which is 0.6.1 plus documentation.

## GunCon CSYNC on the link port

The link port's SO pin carries CSYNC only while a GunCon is detected on a SNAC port; at all other times it is
never driven. The link port is not used before 0.6.2, so 0.6.1 never drives SO.

The path, with line numbers in `core_top.sv`:

1. **The GunCon is detected** (lines 2060-2061): when the SIO reads a pad on a SNAC port and the pad answers
   with ID `0x63` (GunCon), `gunconPort1` / `gunconPort2` is set. Any game that polls the pad does this; a
   light-gun game is not needed. A different pad ID on that port clears the flag again.
2. **The SNAC port must be on** (lines 1465, 1475 and 1899): the "Analogizer: Controllers" setting (bridge address
   `0x5000007C`, bits 1:0 = port 1 / port 2) enables the SNAC block. With SNAC off for a port, nothing on it is
   read, so no GunCon is detected and SO stays idle.
3. **CSYNC is generated** (lines 1909-1912): while a GunCon is detected, `user_out[6]` is the active-low
   `~(HSYNC xor VSYNC)` of the video output. As on MiSTer, this is close to composite sync, not exact: real
   CSYNC shifts the HSYNC pulses during VSYNC. On MiSTer this signal goes out on the SNAC IRQ pin. On the
   Analogizer that pin is an input, so this core sends it to the link port instead.
4. **In NTSC, VSYNC comes 9 lines later** (lines 431, 1478-1488, 1492 and 1505): the VSYNC used for this CSYNC
   and for the Analogizer's 15 kHz video starts 9 lines (30,717 video clocks) after the GPU's own VSYNC, about
   14 lines after vertical blanking begins. That is the NTSC gap psx-spx gives for a PS1 ("about 30000 CPU
   clocks"): games read the gun at the start of vertical blanking, and the read has to finish before VSYNC. With
   the GPU's VSYNC (about 5 lines after blanking) the gun answered "no light" for the bottom of a 240-line screen.
   PAL keeps the GPU's VSYNC (it already has about 20 lines), and so do the 31 kHz modes, where a GunCon cannot
   work. Game timing and the Pocket's own screen are unchanged; the NTSC picture on a CRT sits 9 lines higher.
5. **It goes out on SO as an open drain** (lines 1514 and 230-233): `link_csync_n` drives SO to 0 during each
   sync pulse (`port_tran_so_dir` 1) and releases the pin otherwise (`port_tran_so_dir` 0). The line only reads
   high between pulses if something pulls it up. Without a pull-up you may see no clean edges even while it is
   working.

### What to check with a scope or logic analyser

- A 0.6.2 test build (PSX062AnalogizerFullTest-v4 or later; PSX062AnalogizerGunTest or later for the NTSC VSYNC
  timing above). 0.6.1 never drives SO.
- "Analogizer: Controllers" set to the port the GunCon is plugged into.
- A GunCon on that SNAC port, with a game running that reads the controller. A normal pad or no pad leaves SO
  idle.
- The link port SO pin is pin 2.
- A pull-up on SO, or a probe setting that shows a line pulled low.
- Expect short low pulses at the line rate (15.6-15.7 kHz). During vertical sync they invert: the line stays
  low with short high pulses. In NTSC that VSYNC starts about 14 lines after the last displayed line of a
  240-line screen.
