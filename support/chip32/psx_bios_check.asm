// SPDX-License-Identifier: MIT
// APF Chip32 loader: finds and checks the BIOS before the core starts.
//
// The Pocket runs this program (core.json "chip32_vm") instead of its own
// file loading when a game is picked. It
//   1. selects bitstream 0;
//   2. reads the disc's region from its licence text (sector 4 of the
//      disc image: "Sony Computer Entertainment Amer", "Inc." or "Euro");
//   3. tries the BIOS slots (one fixed file name each) and loads the first
//      file that is 512 KB and carries a PlayStation ROM version line
//      ("System ROM Version 3.0 11/18/96 A"), whose last letter is its
//      region: A (USA), J (Japan) or E (Europe). A BIOS of the disc's
//      region goes first (its names are tried first); without one, the
//      first usable BIOS in slot order is loaded;
//   4. sets the CD controller's region to match, as MiSTer does per BIOS,
//      so the BIOS accepts every disc; the BIOS bank select stays 0, since
//      the BIOS writer always fills bank 0 (0x800000) whatever the region;
//      and gives the GPU its PAL video mode (isPal, bridge 0x11000154) so a
//      European BIOS drives its own 50 Hz screen with all its lines;
//   5. otherwise stops with a one-line message on the Pocket's error
//      screen: "Missing BIOS scph5501.bin", or "Bad BIOS <name>" for the
//      first file in slot order that is not 512 KB or has no version line;
//   6. loads the memory card if its file exists, and starts the core.
// With a settings slot (settings_slot: the shared Analogizer file
// /Assets/analogizer/common/analogizer.bin, platform index 1) the table pass
// also reads that file while it is open, and the loader writes two
// Analogizer registers (video 0x50000078, controllers 0x5000007C) after the
// table, before the BIOS. The file is one little-endian word (RndMnkIII's
// Analogizer Toolbox, Pupdate): bits 4:0 SNAC type, 5 enable, 9:6 SNAC
// assignment, 13:10 video. Video 0-4 (RGBS, RGsB, YPbPr, Y/C NTSC, Y/C PAL)
// are the core's 1-5, 5-9 (scandoubler, any scanlines) its 6 (RGBHV 31 kHz);
// SNAC 0x11 / 0x13 (PlayStation digital / analog pad) with assignment 0, 1
// or 2 are the core's controllers Port 1, Port 2, All Ports. Anything else
// in a field, enable 0, no file, or a file that is not 4 bytes is Off. The
// memory card setting is not in the file: the loader does not write it,
// except in a build with extras (lines between //@extras and //@end, which
// scripts/build_chip32_loader.py leaves out otherwise): two more bits, whose
// places it gives, are the memory card over SNAC (only with a PlayStation SNAC
// type) and YPbPr 480p, written to 0x5000008C as bits 0 and 1.
// Step 2 is part of writing the core's slot ID/size table (bridge
// 0xF8002000), which the firmware leaves empty under Chip32; opening a slot
// only works before the BIOS is loaded and faults for a slot with no file.
// The disc and track slots are deferred; the core reads them itself and
// finds their sizes in that table.
// The Pocket draws its loading bar only while loadf runs, and every SD card
// open before the BIOS load delays it, so each file is opened at most once:
// the table pass skips the BIOS slots (the BIOS passes write the sizes of
// those they open), reads the licence while the disc is open and keeps the
// card's size for step 6. It also hands the cue reader (psx_cue_mount) the
// sizes of the launch, cue, .sbi, disc, track table and cheat slots, which
// its firmware would otherwise measure with dozens of APF reads.
// A later run (a slot reload) exits at once: r13 survives between runs.
// It first writes the CD region and isPal again from r13 (bits 2:1, bit 3
// set once the first run wrote them) and, with a settings slot, the two
// Analogizer registers (bits 15:8 video, 23:16 controllers), in case the Pocket reruns the loader after the core was reloaded
// (wake from Sleep: the bitstream reloads and the registers start at 0).
//
// scripts/build_chip32_loader.py appends the constants memcard_slot
// (0xffff: none), disc_slot (the disc image, 0xffff: none), cue_slot (a game file's cue, 0xffff: none) and send_complete (1: also raise the core's "all slots
// complete" as the firmware's command 0x0082 does), the 0-terminated word
// list bios_slots, the word list bios_expect (each BIOS name's region from
// its last digit, 0xff for another name), the 0xffff-terminated list table_slots (every data.json
// slot in order) and the string msg_names (the first file name, for the
// missing message).

constant core_id = 0
constant host_init = 0x4002
constant bios_bytes = 524288
constant version_seek = 0x7ff32
constant version_bytes = 33
constant region_char = 32           // A (USA), J (Japan) or E (Europe)
constant region_reg = 0x1100009c    // core_top region: 0 USA, 1 Japan, 2 Europe
constant biosregion_reg = 0x11000020
constant ispal_reg = 0x11000154    // core_top isPal: MiSTer's GPU PAL video mode at reset
constant flag_started = 1
constant region_kept = 8           // r13 bit 3: bits 2:1 hold the CD region
constant slot_table = 0xf8002000
constant bridge_host = 0xf8000000
constant cmd_allcomplete = 0x434d0082
constant buf = 0x1c00
constant name_buf = 0x1d00
constant licence_seek = 9492        // sector 4 (2352-byte raw) data + 60
constant no_region = 0xff
constant bios_first = 0x20          // BIOS slots 0x20-0x2f (BIOS_SLOT_MASK)
constant result = 0x1e00            // one byte per BIOS slot: 0 untried, else its check code, 0x10 | region when usable
constant entry = 0x1e10             // one word per BIOS slot: its table size word (from slot_table), 0 for none
constant card_size = 0x1e30         // the memory card's size from the table pass, 0xffffffff when not in it
constant size_block = 0x2c0001c0    // psx_cue_mount RAM 0x21C0: "SIZE", slots 0, 99, 100, 101, 102, 98
constant size_magic = 0x53495a45
constant size_slot0 = 0x2c0001c4    // (named: bass encodes #size_block+n as a 16-bit immediate)
constant size_slot99 = 0x2c0001c8
constant size_slot100 = 0x2c0001cc
constant size_slot101 = 0x2c0001d0
constant size_slot102 = 0x2c0001d4
constant size_slot98 = 0x2c0001d8
constant az_video_reg = 0x50000078  // Analogizer registers (core_top; any byte lane, low bits)
constant az_snac_reg = 0x5000007c
constant set_video = 0x1e34         // their values from analogizer.bin, one byte each
constant set_snac = 0x1e35
//@extras
constant az_extras_reg = 0x5000008c // Analogizer Extras: bit 0 memory card, bit 1 YPbPr 480p
constant set_extras = 0x1e36
//@end

// check codes (r5); a usable file's region is in r6
constant ok = 0
constant absent = 1
constant bad_size = 2
constant not_bios = 3

// Error vector (0x0000): an exception in this program.
                jp internal_error

// Start vector (0x0002).
start:
                bit r13,#flag_started
                jp z,first_run
                ld r6,r13                   // the region and isPal again (bits 2:1, kept
                and r6,#region_kept         // once the first run set them)
                cmp r6,#0
                jp z,later_settings
                ld r6,r13
                lsr r6,#1
                and r6,#3
                call region_write
later_settings:
                ld r1,#settings_slot
                cmp r1,#0xffff
                jp z,later_exit
                ld r1,#az_video_reg
                ld r2,r13
                lsr r2,#8
                and r2,#0xff
                call lanes
                pmpw r1,r2
                ld r1,#az_snac_reg
                ld r2,r13
                lsr r2,#16
                and r2,#0xff
                call lanes
                pmpw r1,r2
//@extras
                ld r1,#az_extras_reg
                ld r2,r13
                lsr r2,#16                  // a shift goes to 16 at most
                lsr r2,#8
                call lanes
                pmpw r1,r2
//@end
later_exit:
                exit 0

first_run:
                ld r13,#0                   // the settings bits of an unfinished run
                ld r0,#core_id
                core r0
                ld r11,#0
                // Clear the per-BIOS results and table offsets; the card's
                // size is unknown until the table pass meets its slot.
                ld r3,#result
                ld r4,#0
clear_next:
                ld.b (r3),r4
                add r3,#1
                cmp r3,#card_size
                jp nz,clear_next
                ld.b (set_video),r4         // Analogizer settings: Off until the file says otherwise
                ld.b (set_snac),r4
//@extras
                ld.b (set_extras),r4
//@end
                ld r4,#0xffffffff
                ld.l (card_size),r4
                ld r7,#no_region

                // The ID/size table: one entry (ID, then size) per data.json
                // slot, size 0 for an empty slot. A BIOS slot is not opened
                // here: the BIOS pass opens the ones it tries and writes
                // their sizes (r10: this entry's size word, from slot_table).
                // The disc image's licence is read while it is open.
                ld r9,#table_slots
                ld r8,#slot_table
                ld r10,#4
table_next:
                ld.w r1,(r9)
                cmp r1,#0xffff
                jp z,table_done
                add r9,#2
                pmpw r8,r1
                add r8,#4
                ld r2,#0
                ld r3,r1
                sub r3,#bios_first
                cmp r3,#16
                jp nc,table_open
                asl r3,#1
                add r3,#entry
                ld.w (r3),r10
                jp table_size
table_open:
                queryslot r1
                jp nz,table_size
                ld r11,#1                   // an empty slot's open faults
                open r1,r2
                jp nz,table_empty
                ld r11,#0
                cmp r1,#disc_slot
                jp nz,table_settings
                call licence
table_settings:
                cmp r1,#settings_slot
                jp nz,table_close
                call bin_read
table_close:
                close
                jp table_size
table_empty:
                ld r11,#0
                ld r2,#0
table_size:
                pmpw r8,r2
                call fw_size
                add r8,#4
                add r10,#8
                cmp r1,#memcard_slot
                jp nz,table_next
                ld.l (card_size),r2
                jp table_next
table_done:
                ld r1,#size_block
                ld r2,#size_magic
                pmpw r1,r2

                // The Analogizer settings, in every byte lane (pmpw arrives
                // byte-swapped); none without a settings slot.
                ld r1,#settings_slot
                cmp r1,#0xffff
                jp z,settings_done
                ld r1,#az_video_reg
                ld.b r2,(set_video)
                call lanes
                pmpw r1,r2
                ld r1,#az_snac_reg
                ld.b r2,(set_snac)
                call lanes
                pmpw r1,r2
                ld.b r2,(set_video)         // kept in r13 for later runs
                asl r2,#8
                or r13,r2
                ld.b r2,(set_snac)
                asl r2,#16
                or r13,r2
//@extras
                ld r1,#az_extras_reg
                ld.b r2,(set_extras)
                call lanes
                pmpw r1,r2
                ld.b r2,(set_extras)        // r13 bits 31:24 (a shift goes to 16 at most)
                asl r2,#16
                asl r2,#8
                or r13,r2
//@end
settings_done:

                // No licence text read (a game file's disc is its cue, whose
                // track files only the core opens): take the region from the
                // cue's or the disc's file name instead ("(Europe)", "(Japan)").
                cmp r7,#no_region
                jp nz,region_done
                ld r1,#cue_slot
                call name_region
                cmp r7,#no_region
                jp nz,region_done
                ld r1,#disc_slot
                call name_region
region_done:

                // BIOS passes. Every BIOS slot is opened at most once (its
                // result kept in result), so the BIOS load, and the Pocket's
                // loading bar with it, starts after as few SD card opens as
                // possible. With the disc's region known, the first pass
                // tries only the names of that region (bios_expect) and
                // loads the first one whose version line agrees; the second
                // tries the rest in slot order, loading one of the disc's
                // region, or with no region the first usable file.
                ld r10,#0
                cmp r7,#no_region
                jp z,bios_pass
                ld r10,#1
bios_pass:
                ld r9,#bios_slots
                ld r14,#bios_expect
bios_next:
                ld.w r1,(r9)
                cmp r1,#0
                jp z,bios_done
                add r9,#2
                ld.w r4,(r14)
                add r14,#2
                cmp r10,#0
                jp z,bios_try
                cmp r4,r7
                jp nz,bios_next
bios_try:
                ld r3,r1
                sub r3,#bios_first
                add r3,#result
                ld.b r4,(r3)
                cmp r4,#0
                jp nz,bios_next             // tried in the first pass
                ld r5,#absent
                queryslot r1
                jp nz,bios_store
                ld r11,#3                   // an empty BIOS slot's open faults
                open r1,r2
                jp nz,bios_none
                ld r11,#0
                ld r3,r1                    // its size into the table
                sub r3,#bios_first
                asl r3,#1
                add r3,#entry
                ld.w r4,(r3)
                cmp r4,#0
                jp z,bios_check
                ld r3,#slot_table
                add r3,r4
                pmpw r3,r2
bios_check:
                call check
                jp bios_store
bios_none:
                ld r11,#0
                ld r5,#absent
bios_store:
                ld r4,r5
                cmp r5,#ok
                jp nz,bios_keep
                ld r4,r6
                or r4,#0x10
bios_keep:
                ld r3,r1
                sub r3,#bios_first
                add r3,#result
                ld.b (r3),r4
                cmp r5,#ok
                jp nz,bios_next
                cmp r7,#no_region
                jp z,load_bios
                cmp r6,r7
                jp z,load_bios
                jp bios_next
bios_done:
                cmp r10,#0
                jp z,any_region
                ld r10,#0
                jp bios_pass

                // Otherwise the first usable BIOS in slot order; r12 the
                // first unusable file's slot.
any_region:
                ld r12,#0
                ld r9,#bios_slots
any_next:
                ld.w r1,(r9)
                cmp r1,#0
                jp z,none_usable
                add r9,#2
                ld r3,r1
                sub r3,#bios_first
                add r3,#result
                ld.b r4,(r3)
                cmp r4,#0x10
                jp nc,any_usable
                cmp r4,#bad_size
                jp c,any_next               // absent
                cmp r12,#0
                jp nz,any_next
                ld r12,r1
                jp any_next
any_usable:
                ld r6,r4
                and r6,#3

load_bios:
                loadf r1
                jp nz,load_error
                call region_write
                ld r2,r6                    // kept in r13 for later runs: bits 2:1 region,
                asl r2,#1                   // bit 3 set
                or r2,#region_kept
                or r13,r2
                ld r1,#biosregion_reg       // the BIOS writer always fills bank 0
                ld r6,#0
                pmpw r1,r6

                // The memory card: loaded when its file exists. The table
                // pass has its size; a card slot outside the table is opened
                // to find out, and so is one the table pass found empty: an
                // SD card that fails one open (after a core switch or a save
                // write-back) must not count as "no card file", because the
                // core then makes a new card and the Pocket writes that over
                // the good file (docs/card-unload-guard.md).
                ld r1,#memcard_slot
                cmp r1,#0xffff
                jp z,start_core
                ld.l r2,(card_size)
                cmp r2,#0
                jp z,card_open
                cmp r2,#0xffffffff
                jp nz,card_load
card_open:
                ld r11,#2                   // in case an empty card slot's open faults
                open r1,r2
                jp nz,card_none
                ld r11,#0
                close
                cmp r2,#0
                jp z,start_core
card_load:
                loadf r1
                jp nz,card_error

card_none:
                ld r11,#0
start_core:
                // After every table write (BIOS sizes come from the passes).
                ld r1,#send_complete
                cmp r1,#0
                jp z,host_start
                ld r1,#bridge_host
                ld r2,#cmd_allcomplete
                pmpw r1,r2
host_start:
                or r13,#flag_started
                ld r0,#host_init
                host r0,r0
                exit 0

// fw_size: slot r1's size r2 into the cue reader's size block when it is one
// the boot mount would otherwise measure with ~19 APF reads (r3).
fw_size:
                ld r3,#size_slot0
                cmp r1,#0
                jp z,fw_put
                ld r3,#size_slot99
                cmp r1,#99
                jp z,fw_put
                ld r3,#size_slot100
                cmp r1,#100
                jp z,fw_put
                ld r3,#size_slot101
                cmp r1,#101
                jp z,fw_put
                ld r3,#size_slot102
                cmp r1,#102
                jp z,fw_put
                ld r3,#size_slot98
                cmp r1,#98
                jp nz,fw_none
fw_put:
                pmpw r3,r2
fw_none:
                ret

// lanes: r2 (a byte) into all four byte lanes (r3)
// region_write: the CD region r6 (0 USA, 1 Japan, 2 Europe) and isPal from
// it (r1, r2).
region_write:
                // pmpw reaches the core byte-swapped (hardware readback
                // 2026-10-18: Europe arrived as 0), so the region goes in both
                // the low and the high byte; either order gives bits 1:0.
                ld r1,#region_reg
                ld r2,r6
                asl r2,#16
                asl r2,#8
                or r2,r6
                pmpw r1,r2
                // The GPU's PAL video mode at reset comes from this pin
                // (references/PSX_MiSTer/rtl/gpu.vhd: GPUSTAT_PalVideoMode <=
                // isPal), so a PAL BIOS left with isPal 0 gets NTSC timing:
                // vtotal 262 instead of 312/313 and vDisplayMax 240 instead of
                // 288, cutting the bottom of its own screens (0.5.5 hardware:
                // the SCPH-5502 Sony Computer Entertainment screen and the
                // PlayStation logo after it). Only Europe drives a 50 Hz
                // screen; games set the bit themselves with GP1(08). The core
                // takes bit 0, so the 1 goes in both byte lanes like the region.
                ld r1,#ispal_reg
                ld r2,#0                    // USA and Japan: NTSC
                cmp r6,#2
                jp nz,ispal_done
                ld r2,#0x01000001           // Europe: PAL
ispal_done:
                pmpw r1,r2
                ret

lanes:
                ld r3,r2
                asl r3,#8
                or r2,r3
                asl r3,#8
                or r2,r3
                asl r3,#8
                or r2,r3
                ret

// bin_read: the open analogizer.bin (r2 its size) into set_video and set_snac
// (r3-r6; keeps r1, r2 and the table pass's r7-r11). Both stay Off (0) unless
// the file is 4 bytes with enable set; then each field maps on its own.
bin_read:
                cmp r2,#4
                ret nz                      // not the Toolbox's 4-byte word: Off
                ld r3,#buf
                ld r4,#4
                read r3,r4
                ret nz
                ld.b r4,(buf)               // bits 7:0: SNAC type 4:0, enable 5, assignment 1:0 in 7:6
                ld r3,r4
                and r3,#0x20
                ret z                       // enable 0: Off
//@extras
                ld.b r6,(buf+p480_byte)     // the core uses it only when the video is YPbPr
                lsr r6,#p480_shift
                and r6,#1
                asl r6,#1
                ld.b (set_extras),r6
//@end
                ld.b r5,(buf+1)             // bits 15:8: assignment 3:2 in 1:0, video in 5:2
                ld r6,r5
                lsr r6,#2
                and r6,#0xf
                cmp r6,#5
                jp nc,br_scan
                add r6,#1                   // 0-4 RGBS .. Y/C PAL: the core's 1-5
                jp br_video
br_scan:
                cmp r6,#10
                jp nc,br_snac               // 10-15: no such mode, Off
                ld r6,#6                    // 5-9 scandoubler: RGBHV 31 kHz
br_video:
                ld.b (set_video),r6
br_snac:
                ld r6,r4
                and r6,#0x1f
                cmp r6,#0x11                // PlayStation digital pad
                jp z,br_psx
                cmp r6,#0x13                // PlayStation analog pad
                ret nz                      // another console's adapter: Off
br_psx:
//@extras
                ld.b r6,(buf+card_byte)     // a PlayStation adapter: its memory card, whatever the ports
                lsr r6,#card_shift
                and r6,#1
                ld.b r3,(set_extras)
                or r6,r3
                ld.b (set_extras),r6
//@end
                ld r6,r4
                lsr r6,#6                   // assignment 1:0
                ld r3,r5
                and r3,#3
                asl r3,#2
                or r6,r3                    // assignment 3:0
                cmp r6,#3
                ret nc                      // swaps, ports 3-4: no match here, Off
                add r6,#1                   // 0 P1->P1, 1 P1->P2, 2 P1,P2->P1,P2: Port 1, Port 2, All Ports
                ld.b (set_snac),r6
                ret

// licence: the open disc image's region (sector 4 licence text) into r7,
// left at no_region when unreadable (r3, r4).
licence:
                ld r3,#licence_seek
                seek r3
                ret nz
                ld r3,#buf
                ld r4,#4
                read r3,r4
                ret nz
                ld r3,#buf+4
                ld r4,#0
                ld.b (r3),r4
                ld r3,#buf
                ld r4,#licence_usa
                test r3,r4
                jp z,licence_usa_hit
                ld r4,#licence_japan
                test r3,r4
                jp z,licence_japan_hit
                ld r4,#licence_europe
                test r3,r4
                ret nz
                ld r7,#2
                ret
licence_usa_hit:
                ld r7,#0
                ret
licence_japan_hit:
                ld r7,#1
                ret

// check: slot r1 open, r2 its size. Returns r5 (codes above), a usable
// file's region in r6, and closes it; buf holds the version line.
check:
                ld r5,#bad_size
                cmp r2,#bios_bytes
                jp nz,check_close
                ld r5,#not_bios
                ld r3,#version_seek
                seek r3
                jp nz,check_close
                ld r3,#buf
                ld r4,#version_bytes
                read r3,r4
                jp nz,check_close
                ld r3,#buf+version_bytes
                ld r4,#0
                ld.b (r3),r4                // end the version line
                ld r3,#buf
                ld r4,#version_prefix
                test r3,r4                  // carry: buf starts with the prefix
                jp nc,check_close
                ld r3,#buf+region_char
                ld.b r4,(r3)
                ld r5,#ok
                ld r6,#0
                cmp r4,#0x41                // 'A'
                jp z,check_close
                ld r6,#1
                cmp r4,#0x4a                // 'J'
                jp z,check_close
                ld r6,#2
                cmp r4,#0x45                // 'E'
                jp z,check_close
                ld r5,#not_bios
check_close:
                close
                ret

none_usable:
                cmp r12,#0
                jp nz,report
                ld r14,#msg_missing
                printf r14
                ld r14,#msg_names
                jp fail

// report: what is wrong with the file in slot r12.
report:
                ld r1,r12
                ld r14,#msg_bad
                printf r14
                ld r14,#name_buf
                getname r1,r14
                jp fail

load_error:
                ld r14,#msg_load
                printf r14
                ld r14,#name_buf
                getname r1,r14
                jp fail

card_error:
                ld r14,#msg_card

fail:
                printf r14
                exit 1

internal_error:
                cmp r11,#3
                jp z,bios_none              // the BIOS slot has no file
                cmp r11,#2
                jp z,card_none              // the card slot has no file
                cmp r11,#0
                jp nz,table_empty           // the slot has no file
                ld r14,#msg_internal
                printf r14
                err r0,r1
                hex.w r1
                exit 1

// r7 <- the region named in slot r1's file name, if any (r3, r4, r9, r14)
name_region:
                cmp r1,#0xffff
                ret z
                queryslot r1
                ret nz
                ld r14,#name_buf
                getname r1,r14
                ld r3,#name_buf
name_pos:
                ld.b r4,(r3)
                cmp r4,#0
                ret z
                ld r9,#region_names
name_pat:
                ld.w r4,(r9)
                cmp r4,#0
                jp z,name_next
                test r3,r4                  // carry: the name continues with it
                jp c,name_hit
                add r9,#4
                jp name_pat
name_hit:
                add r9,#2
                ld.w r7,(r9)
                ret
name_next:
                add r3,#1
                jp name_pos

region_names:                               // pattern, region (0 USA, 1 Japan, 2 Europe)
                dw name_usa, 0, name_japan, 1, name_europe, 2, name_uk, 2, name_france, 2
                dw name_germany, 2, name_italy, 2, name_spain, 2, name_australia, 2, 0
name_usa:
                db "(USA",0
name_japan:
                db "(Japan",0
name_europe:
                db "(Europe",0
name_uk:
                db "(UK",0
name_france:
                db "(France",0
name_germany:
                db "(Germany",0
name_italy:
                db "(Italy",0
name_spain:
                db "(Spain",0
name_australia:
                db "(Australia",0

version_prefix:
                db "System ROM Version ",0
licence_usa:
                db "Amer",0
licence_japan:
                db "Inc.",0
licence_europe:
                db "Euro",0
// One short line each: the Pocket shows a single line in large text for
// about three seconds.
msg_missing:
                db "Missing BIOS ",0
msg_bad:
                db "Bad BIOS ",0
msg_load:
                db "Cannot load ",0
msg_card:
                db "Memory card load failed",0
msg_internal:
                db "Loader error at 0x",0
