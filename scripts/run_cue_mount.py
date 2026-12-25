#!/usr/bin/env python3
"""Check psx_cue_mount (a .cue picked with Load disc) against a model APF host.

Each case writes a small SD card file system (cue, track files), the
expected one-file disc and its track table from make_pocket_instances.py's
own one_file_plan() and track_table(), then runs sim/pocket/tb_cue_mount.sv
with Icarus Verilog.
"""
from pathlib import Path
import os
import re
import subprocess
import sys
import tempfile

from tool_paths import ROOT, find_tool
sys.path.insert(0, str(ROOT/'scripts'))
from make_pocket_instances import LIBCRYPT_MSF, SECTOR, libcrypt_mask, one_file_plan, parse_cue, track_sizes, track_table

if os.environ.get('CUE_TABLE_INDEX01'):   # the gi lanes (CUE_INDEX01, release062 cd_index01): word 3 of a track = INDEX 01 + 150
    _track_table = track_table
    def track_table(tracks, *args, **kwargs):
        words = _track_table(tracks, *args, **kwargs)
        for k, (_, index01) in enumerate(tracks): words[4*k + 7] = index01 + 150
        return words

COMMON = '/Assets/playstation/common/'


def SERV_FILES(serv):
    """SERV's ISC-licensed RTL (serv_compdec.v, Apache-2.0, is for the unused compressed ISA)."""
    return sorted(p for p in serv.glob('serv_*.v') if p.name not in ('serv_compdec.v', 'serv_synth_wrapper.v'))


SYNC = b'\x00' + b'\xff'*10 + b'\x00'


def pattern(seed, sectors):
    """Raw sectors: the sync pattern (a .bin starts with 0x00), then filler."""
    data = bytearray(((seed*131 + n*7 + (n >> 8)*13) & 0xff) for n in range(sectors*SECTOR))
    for s in range(sectors): data[s*SECTOR:s*SECTOR + 12] = SYNC
    return bytes(data)


REDUMP = ('My Game (USA)', 'My Game (USA).cue',
          'REM a comment\r\nFILE "My Game (USA) (Track 1).bin" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n'
          'FILE "My Game (USA) (Track 2).bin" BINARY\r\n  TRACK 02 AUDIO\r\n    INDEX 00 00:00:00\r\n    INDEX 01 00:02:00\r\n'
          'FILE "My Game (USA) (Track 3).bin" BINARY\r\n  TRACK 03 AUDIO\r\n    INDEX 00 00:00:00\r\n    INDEX 01 00:02:00\r\n',
          {'My Game (USA) (Track 1).bin': 10, 'My Game (USA) (Track 2).bin': 170, 'My Game (USA) (Track 3).bin': 155})

# A merged image with 25 tracks (more than a game JSON's per-track slots).
def msf(f): return f'{f//4500:02d}:{f//75%60:02d}:{f%75:02d}'
MANY = ''.join(f'  TRACK {k:02d} AUDIO\n    INDEX 00 {msf(30*k-45)}\n    INDEX 01 {msf(30*k-30)}\n' for k in range(2, 26))
MANY = 'FILE "Many.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n' + MANY

# A two-disc game in redump's layout (one folder per disc), from a Pocket
# Sync/pupdate game JSON for disc 1; the menu's Disc list switches discs.
D1, D2 = 'Two (Disc 1)/Two (Disc 1)', 'Two (Disc 2)/Two (Disc 2)'
DISC1 = (D1 + '.cue', 'FILE "Two (Disc 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n')
DISC2 = (D2 + '.cue', 'FILE "Two (Disc 2) (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
         'FILE "Two (Disc 2) (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n')

# A redump .sbi next to the cue: three LibCrypt sectors and one other.
def sbi_bytes():
    entries = [LIBCRYPT_MSF[0], 0x012345, LIBCRYPT_MSF[7], LIBCRYPT_MSF[15]]
    return b'SBI\0' + b''.join(m.to_bytes(3, 'big') + b'\x01' + bytes(10) for m in entries)

# A cheat list (slot 98): comments, libretro's form, writes, a condition
# that holds and one that doesn't, a byte condition, an increment (three
# frames on) and a serial code. CHEAT_RAM: halfword index, value after.
CHEATS = ('# Cheats for My Game: 80000000 1111 is a comment\n; 80000002 2222 too\n'
          'cheat0_desc = "Max HP"\ncheat0_code = "80010000+1234"\n30010003 00AB\n'
          'D0010000 1234\n80010010 5555\nD0010000 9999\n80010020 6666\nE0010003 00AB\n80010030 7777\n'
          '10010040 0001\n50000402 0010\n80010050 0100\n')
# libretro's .cht with enable flags: only cheat 1's two codes apply.
RETRO = ('cheats = 3\n\ncheat0_desc = "Infinite Lives"\ncheat0_code = "80010060+1111"\ncheat0_enable = false\n\n'
         'cheat1_desc = "Max Money"\ncheat1_code = "80010062+2222+80010064+3333"\ncheat1_enable = true\n\n'
         'cheat2_desc = "Moon Jump"\ncheat2_code = "80010066+4444"\ncheat2_enable = false\n')
RETRO_RAM = [(0x8030, 0), (0x8031, 0x2222), (0x8032, 0x3333), (0x8033, 0)]
CHEAT_RAM = [(0, 0), (1, 0), (0x8000, 0x1234), (0x8001, 0xAB00), (0x8008, 0x5555), (0x8010, 0), (0x8018, 0x7777),
             (0x8020, 0x0103), (0x8028, 0x0100), (0x8029, 0x0110), (0x802A, 0x0120), (0x802B, 0x0130), (0x802C, 0)]

def name_sum(path):
    """docs/cheat-file.md of CheatManager_Pocket: the sum of a file's name without folder and extension"""
    h = 0
    for c in path.rsplit('/', 1)[-1].rsplit('.', 1)[0].encode(): h = (h * 33 + c) & 0xffffffff
    return h


def cheat_bin(ids=('SLUS_005.95', 'SLUS_005.94', 'SLUS_008.94'), platform=b'PS1\0', cut=False, names=None):
    """docs/cheat-file-format.md: the second game has CHEATS's codes, the others 80010070 4444 (names: the file each is for, '' for any); each has its name for people in front of its codes"""
    lists = [[(0x80010070, 0x4444)]] * 3
    lists[1] = [(int(a, 16), int(v, 16)) for l in CHEATS.splitlines() if l[0] not in '#;' for a, v in re.findall(r'\b([0-9A-F]{8})[ +]([0-9A-F]{4})\b', l)]
    w = lambda *v: b''.join((x & 0xffffffff).to_bytes(4, 'little') for x in v)
    table, codes, at = b'', b'', 64
    for i, l, own in zip(ids, lists, names or ('', '', '')):
        name = (i + ' list').encode().ljust(32, b'\0'); blob = name + b''.join(w(*c) for c in l)
        table += i.encode().ljust(12, b'\0') + w(name_sum(own) if own else 0) + w(at + 32 * len(ids) + len(codes) + 32, len(l), sum(map(sum, l)) + cut, at + 32 * len(ids) + len(codes)); codes += blob
    return b'CHT1' + platform + w(at, len(ids), at + len(table) + len(codes), 0, 0, 0) + bytes(at - 32) + table + codes


# (name, folder, cue name, cue text, {file: sectors}, expectation[, mode[, other files]])
# Other files are (name, text or bytes); a "(Disc 2)" cue among them is the
# menu's Disc 2. A picked .m3u's disc 1 is the first cue among them.
# mode 'lc': a core built with LibCrypt on (prepare --cue-libcrypt); 'ch':
# with the cheat port (prepare --cheats), the list in the game JSON's slot 98.
# A name with a / is a path under the folder.
# 'launch': picked from the launch list (slot 0, read before the stream's
# allcomplete) instead of with Load disc (slot 101). 'json-cue': a game JSON
# from the launch list with the cue in slot 100 and no track table (Pocket
# Sync, pupdate); 'json-trk': one with the track table in slot 102
# (make_pocket_instances.py), left to the stream. 'json-slots': a game JSON
# with every .bin in slots 101, 102, ... (the plugin's layout for up to four).
DATA2 = ('FILE "Bof (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
         'FILE "Bof (Track 2).bin" BINARY\n  TRACK 02 MODE2/2352\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n')
EIGHT = 'FILE "Eight (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n' + ''.join(
    f'FILE "Eight (Track {k}).bin" BINARY\n  TRACK {k:02d} AUDIO\n    INDEX 01 00:00:00\n' for k in range(2, 9))
EIGHT_SIZES = {'Eight (Track 1).bin': 40, **{f'Eight (Track {k}).bin': 20 + k for k in range(2, 9)}}
MANY72 = 'FILE "Many72 (Track 01).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n' + ''.join(
    f'FILE "Many72 (Track {k:02d}).bin" BINARY\n  TRACK {k:02d} AUDIO\n    INDEX 01 00:00:00\n' for k in range(2, 73))
MANY72_SIZES = {'Many72 (Track 01).bin': 40, **{f'Many72 (Track {k:02d}).bin': 3 + k % 5 for k in range(2, 73)}}
# cue-direct (area061_cue_direct.py): six files, the game JSON's slots only for files 0-3 (the core declares 101-104;
# Rayman (Japan) has 48 files): file 4 has no slot, so the mount reads by path; CUE_DIRECT keeps files 0 and 1 on
# their own slots (no reopen of Track 01 after an audio track).
SIX = 'FILE "Six (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n' + ''.join(
    f'FILE "Six (Track {k}).bin" BINARY\n  TRACK {k:02d} AUDIO\n    INDEX 01 00:00:00\n' for k in range(2, 7))
SIX_SIZES = {'Six (Track 1).bin': 40, **{f'Six (Track {k}).bin': 6 + k for k in range(2, 7)}}
CASES = [
    ('redump', *REDUMP, 'ok'),
    # BOM, LF only, lower case keywords, merged image with INDEX 00 inside
    # it, no final newline and a size of 4n+3 (the last word read alone).
    ('merged', 'B', 'Merged.cue',
     '﻿FILE "Merged.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n  TRACK 02 AUDIO\n    INDEX 00 00:00:20\n'
     '    INDEX 01 00:02:20\n  TRACK 03 AUDIO\n    INDEX 00 00:04:00\n    INDEX 01 00:06:01',
     {'Merged.bin': 500}, 'ok'),
    # ISOBuster-style merged image (Tomb Raider, 2026-10-30): REM lines and
    # audio tracks with INDEX 01 only. Tracks 2 and 3 take the 150 sectors
    # before INDEX 01 as their pregap; track 4's INDEX 01 is too close to
    # track 3's for one, so it starts at INDEX 01.
    ('isobuster', 'Iso', 'Iso.cue',
     'REM SESSION 01\r\nFILE "Iso [X].bin" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n'
     '  TRACK 02 AUDIO\r\n    INDEX 01 00:04:00\r\n  TRACK 03 AUDIO\r\n    INDEX 01 00:07:10\r\n'
     '  TRACK 04 AUDIO\r\n    INDEX 01 00:08:00\r\n',
     {'Iso [X].bin': 700}, 'ok'),
    ('unquoted', 'Abc/Sub folder', 'Game.cue', 'FILE Game.bin BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n',
     {'Game.bin': 12}, 'ok'),
    ('plain-bin', 'Plain', 'Plain.bin', None, {'Plain.bin': 4}, 'bin'),
    # PREGAP before a file's first track: silence not in the files.
    ('pregap', 'Gap', 'Gap.cue', 'FILE "Gap.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     'FILE "Gap2.bin" BINARY\n  TRACK 02 AUDIO\n    PREGAP 00:02:00\n    INDEX 01 00:00:00\n'
     'FILE "Gap3.bin" BINARY\n  TRACK 03 AUDIO\n    PREGAP 00:00:10\n    INDEX 01 00:00:00\n', {'Gap.bin': 5, 'Gap2.bin': 9, 'Gap3.bin': 4}, 'ok'),
    # Track 1's pregap inside the first file (INDEX 00 at the start, INDEX 01
    # two seconds in): the disc starts at INDEX 01.
    ('lead', 'Lead', 'Lead.cue', 'FILE "Lead.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n'
     'FILE "Lead2.bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n', {'Lead.bin': 160, 'Lead2.bin': 170}, 'ok'),
    # One inside a file (ImgBurn-style merged cues: track 2's gap is not in
    # the .bin): silence inserted before that track's INDEX 01.
    ('pregap-mid', 'Gap', 'Gap.cue', 'FILE "Gap.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    PREGAP 00:02:00\n    INDEX 01 00:00:02\n', {'Gap.bin': 5}, 'ok'),
    # The tester's layout (Rayman, Tomb Raider), scaled down: one merged
    # .bin, PREGAP on track 2, INDEX 00/01 on the later tracks, from a
    # Pocket Sync game JSON.
    ('json-imgburn', 'Ray', 'Ray.cue', 'FILE "Ray.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    PREGAP 00:02:00\n    INDEX 01 00:00:40\n'
     + ''.join(f'  TRACK {t:02} AUDIO\n    INDEX 00 00:{t:02}:10\n    INDEX 01 00:{t:02}:60\n' for t in range(3, 9)),
     {'Ray.bin': 700}, 'ok', 'json-cue'),
    ('pick-imgburn', 'Ray', 'Ray.cue', 'FILE "Ray.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    PREGAP 00:02:00\n    INDEX 01 00:00:40\n  TRACK 03 AUDIO\n    PREGAP 00:01:00\n    INDEX 01 00:03:00\n',
     {'Ray.bin': 300}, 'ok'),
    # A PREGAP with an INDEX 00 in the same track can't be placed.
    ('pregap-index0', 'Gap', 'Gap.cue', 'FILE "Gap.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    INDEX 00 00:00:02\n    PREGAP 00:02:00\n    INDEX 01 00:00:03\n', {'Gap.bin': 5}, 'fail'),
    ('cooked', 'Cooked', 'Cooked.cue', 'FILE "Cooked.bin" BINARY\n  TRACK 01 MODE1/2048\n    INDEX 01 00:00:00\n', {'Cooked.bin': 3}, 'fail'),
    # A one-file cue renamed with its .bin (the cue still names the old
    # file): "<cue name>.bin" is opened instead.
    ('renamed', 'Ren', 'Renamed.cue', 'FILE "Old Name.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Renamed.bin': 6}, 'ok'),
    # A game JSON's one-file cue naming a file the core can't open by path
    # (Doom's merged layout, scaled down): read from the JSON's slot 101.
    ('json-path', 'Doom', 'Doom.cue', 'FILE "Elsewhere/Doom.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     + ''.join(f'  TRACK {t:02} AUDIO\n    INDEX 00 00:{t:02}:14\n    INDEX 01 00:{t:02}:50\n' for t in range(2, 9)),
     {'Doom (Single Bin).bin': 800}, 'ok', 'json-cue'),
    ('missing', 'Missing', 'Missing.cue', 'FILE "Nope.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {}, 'fail'),
    ('launch-cue', *REDUMP, 'ok', 'launch'),
    ('launch-bin', 'Plain', 'Plain.bin', None, {'Plain.bin': 4}, 'bin', 'launch'),
    ('launch-json', 'x', 'Game.json', '{"instance": {}}\n', {}, 'json', 'launch'),
    ('launch-none', 'x', 'none', None, {}, 'json', 'launch'),
    ('json-redump', *REDUMP, 'ok', 'json-cue'),
    ('json-many', 'Many', 'Many.cue', MANY, {'Many.bin': 800}, 'ok', 'json-cue'),
    ('json-trk', *REDUMP, 'json', 'json-trk'),
    # Its slot 0 not readable, and nothing else to read: left to APF at once (slot 101 is listed).
    ('json-trk-cold', *REDUMP, 'json', 'json-trk'),
    ('launch-bad', 'Cooked', 'Cooked.cue', 'FILE "Cooked.bin" BINARY\n  TRACK 01 MODE1/2048\n    INDEX 01 00:00:00\n', {'Cooked.bin': 3}, 'fail', 'launch'),
    # A cold card (the first launch after a restart or card writes): the
    # first two tries' reads fail (TRIES, COLD), the third mounts.
    ('json-cold', *REDUMP, 'ok', 'json-cue'),
    # The loader's sizes list the files, so APF errors are a cold card: tried
    # until it answers. It recovers on the eighth try; never (the CPU stays held);
    # a cue picked from the launch list; a track open's general error (5) twice;
    # a slow card that never errs. Nothing listed answers at once.
    ('json-cold-long', *REDUMP, 'ok', 'json-cue'),
    ('json-cold-dead', *REDUMP, 'hold', 'json-cue'),
    # launch-retry-bounded: a card that never answers gives up after CARD_TRIES (18) tries and boots
    # with no disc (failed, allcomplete) instead of holding the CPU on a black screen.
    ('json-cold-giveup', *REDUMP, 'fail', 'json-cue'),
    # launch-retry-bounded: a wake's boot mount of a multi-file cue (no loader sizes) while the card
    # still fails slot 102's reads: the firmware opens the track by path instead (one try, a disc mounted).
    ('json-wake-102', *REDUMP, 'ok', 'json-052'),
    # launch-cold-nosizes: a wake's boot mount (no loader sizes) of a multi-file cue while the card fails
    # the first reads (slot 0 and the cue): tried again and mounted, not left to APF without a disc
    # (Mega Man Legends' wake; reproduced with run_cue_media.py on the real cue).
    ('json-wake-nosz', *REDUMP, 'ok', 'json-052'),
    ('json-wake-drop-cue', *REDUMP, 'ok', 'json-052'),
    ('json-wake-drop-save-hold', *REDUMP, 'ok', 'json-052'),
    ('json-wake-drop-table-end', *REDUMP, 'ok', 'json-052'),
    ('json-wake-drop-twice', *REDUMP, 'json', 'json-052'),
    ('json-cold-open', *REDUMP, 'ok', 'json-cue'),
    ('launch-cold-long', *REDUMP, 'ok', 'launch'),
    ('json-slow', *REDUMP, 'ok', 'json-cue'),
    # The stream's sector reads while APF is busy with the card (a Memory being written): five
    # reads answered with an error; three opens of a track file answered with an error (the
    # sectors are asked out of order: reopens) and two reads; a read not answered for 1.5 million
    # clocks. The firmware asks again after a pause; the stream sees no error and the right data.
    ('stream-err', *REDUMP, 'ok', 'json-cue'),
    ('stream-err-open', *REDUMP, 'ok'),
    ('stream-stall', *REDUMP, 'ok', 'json-cue'),
    # A file that never reads again: asked again until a pick from the menu, which is taken.
    ('stream-dead-pick', *REDUMP, 'ok', 'json-cue'),
    # A Memory written to the card leaves the open track file stale: every read errs until it is
    # opened again (drive-state.md). The firmware must reopen it; asking the old handle hangs.
    ('stream-stale', *REDUMP, 'ok', 'json-cue'),
    # A menu Disc for a disc the game lacks while the stream's reads fail: no filler, the data once
    # APF reads again, the absent disc reported (drive-state.md).
    ('stream-menu-err', *REDUMP, 'ok', 'json-cue'),
    # A sector read the Pocket never answers (dropped during a Memory read-out): given up after the
    # firmware's limit, asked again, the data (needs CUE_MOUNT_SV with save-cmd-abort; drive-state.md).
    ('stream-drop', *REDUMP, 'ok', 'json-cue'),
    ('stream-giveup', *REDUMP, 'ok', 'json-cue'),
    ('stream-audio-err', *REDUMP, 'ok', 'json-cue'),
    ('stream-audio-silence', *REDUMP, 'ok', 'json-cue'),
    # A save holds the drive: no APF command while it does, the read after it (needs CUE_MOUNT_SV with
    # save-readout-end; drive-state.md section 9).
    ('stream-hold', *REDUMP, 'ok', 'json-cue'),
    ('launch-none-sizes', 'x', 'none', None, {}, 'json', 'launch'),
    ('launch-none-empty', 'x', 'none', None, {}, 'json', 'launch'),
    # A 0.5.2 game JSON for a three-file game: cue in 100, the .bin files in
    # 101-103 (track 2's .bin where 0.5.3 has its track table), read there.
    ('json-052', *REDUMP, 'ok', 'json-052'),
    ('json-multi', 'Two', *DISC1, {D1 + '.bin': 40, D2 + ' (Track 1).bin': 30, D2 + ' (Track 2).bin': 170}, 'ok', 'json-cue', (DISC2,)),
    # A DuckStation-style playlist from the launch list: a comment, a
    # backslash and trailing spaces.
    ('launch-m3u', 'Two', 'Two.m3u', '#EXTM3U\r\nTwo (Disc 1)/Two (Disc 1).cue\r\nTwo (Disc 2)\\Two (Disc 2).cue  \r\n',
     {D1 + '.bin': 40, D2 + ' (Track 1).bin': 30, D2 + ' (Track 2).bin': 170}, 'ok', 'launch', (DISC1, DISC2)),
    # Issue #25: a playlist whose last line has no newline. Its entry ends
    # 1-3 bytes short of a word, so a word-rounded read of it would pass the
    # end of the file (APF fails those reads).
    ('launch-m3u-eof', 'Two', 'Two.m3u', '#EXTM3U\nTwo (Disc 1)/Two (Disc 1).cue\nTwo (Disc 2)/Two (Disc 2).cue',
     {D1 + '.bin': 40, D2 + ' (Track 1).bin': 30, D2 + ' (Track 2).bin': 170}, 'ok', 'launch', (DISC1, DISC2)),
    # A five-disc playlist (0.5.9): the menu's Disc 5 loads its fifth entry
    # into slot 101 (psx_disc_menu remounts disc 1's slot); Disc 4 names a
    # missing cue, so the fifth disc comes back.
    ('launch-m3u-five', 'Two', 'Five.m3u', 'Two (Disc 1)/Two (Disc 1).cue\nGone/Gone 2.cue\nGone/Gone 3.cue\nGone/Gone 4.cue\nTwo (Disc 2)/Two (Disc 2).cue\n',
     {D1 + '.bin': 40, D2 + ' (Track 1).bin': 30, D2 + ' (Track 2).bin': 170}, 'ok', 'launch', (DISC1, DISC2)),
    ('json-libcrypt', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-cue-lc',
     (('Lc.sbi', sbi_bytes()),)),
    # A game JSON whose slots have no path (APF on hardware): the cue's
    # .sbi comes from the JSON's slot 99.
    ('json-sbi99', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-sbi99-lc',
     (('Lc.sbi', sbi_bytes()),)),
    ('json-cheats', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-cue-ch-lc',
     (('Lc.sbi', sbi_bytes()), ('Lc.cht', CHEATS))),
    ('json-cheats-retro', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-cue-ch-lc',
     (('Lc.cht', RETRO),)),
    # A data track after track 1 (Breath of Fire IV (USA): track 2 is
    # MODE2/2352, audio bit 0), from a game JSON with its .bin files in
    # slots 101 and 102 and the size block, and picked with Load disc.
    ('json-data2', 'Bof', 'Bof.cue', DATA2, {'Bof (Track 1).bin': 300, 'Bof (Track 2).bin': 170}, 'ok', 'json-slots'),
    ('json-slots4', 'Six', 'Six.cue', SIX, SIX_SIZES, 'ok', 'json-slots4'),
    ('pick-data2', 'Bof', 'Bof.cue', DATA2, {'Bof (Track 1).bin': 300, 'Bof (Track 2).bin': 170}, 'ok'),
    # Track sizes (slot 97, '-tsz'): a game JSON whose files are opened by
    # path; the boot mount opens only the last file (its check) and the
    # stream opens the others when it reads them. '-tszstale': the last
    # file's size is wrong, '-tszcue': the cue's; both fall back to opening
    # and probing every file. tsz-seg: a PREGAP splits file 1, so file and
    # segment numbers differ.
    ('json-tsz', 'Eight', 'Eight.cue', EIGHT, EIGHT_SIZES, 'ok', 'json-cue-tsz'),
    ('json-tsz-stale', 'Eight', 'Eight.cue', EIGHT, EIGHT_SIZES, 'ok', 'json-cue-tszstale'),
    ('json-tsz-cue', 'Eight', 'Eight.cue', EIGHT, EIGHT_SIZES, 'ok', 'json-cue-tszcue'),
    # Street Fighter Collection's file count (72, one track each), from a
    # cue-only game JSON with its track sizes.
    ('json-tsz72', 'Many72', 'Many72.cue', MANY72, MANY72_SIZES, 'ok', 'json-cue-tsz'),
    ('json-tsz-seg', 'Gap', 'Gap.cue', 'FILE "Gap.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    PREGAP 00:02:00\n    INDEX 01 00:00:02\nFILE "Gap2.bin" BINARY\n  TRACK 03 AUDIO\n'
     '    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n', {'Gap.bin': 5, 'Gap2.bin': 160}, 'ok', 'json-cue-tsz'),
    # The Chip32 loader's size block (+sizes): the boot mount skips its probes.
    ('json-sizes', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-sbi99-lc',
     (('Lc.sbi', sbi_bytes()),)),
    ('json-sizes-swap', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-sbi99-lc',
     (('Lc.sbi', sbi_bytes()),)),
    ('json-cheats-sizes', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'json-cue-ch-lc',
     (('Lc.cht', RETRO),)),
    ('launch-sizes', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'launch-lc',
     (('Lc.sbi', sbi_bytes()),)),
    ('launch-libcrypt', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', 'launch-lc',
     (('Lc.sbi', sbi_bytes()),)),
    ('pick-libcrypt', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', '-lc',
     (('Lc.sbi', sbi_bytes()),)),
    # The Pocket refused the open of a path as getfile wrote it (4): the
    # firmware tries the bytes swapped in each word, then a second struct.
    ('libcrypt-off', 'Lc', 'Lc.cue', 'FILE "Lc.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Lc.bin': 8}, 'ok', '',
     (('Lc.sbi', sbi_bytes()),)),
    # Cue variants from other tools (2026-11-04 audit). Each gives the
    # normalised cue the model reads (MODEL): the firmware must mount the
    # variant as that cue.
    # Lower case keywords, tabs, old Mac CR-only line ends and a BOM.
    ('lower', 'Low', 'Low.cue',
     '\ufefffile "Low.bin" binary\r\ttrack 01 mode2/2352\r\t\tindex 01 00:00:00\r\ttrack 02 audio\r\t\tindex 00 00:02:00\r'
     '\t\tindex 01 00:04:00\r', {'Low.bin': 400}, 'ok'),
    # CDRWin/EAC metadata: CATALOG, CDTEXTFILE, TITLE, PERFORMER, SONGWRITER,
    # FLAGS, ISRC, REM and an INDEX 02, all ignored.
    ('meta', 'Meta', 'Meta.cue',
     'REM GENRE Game\nCATALOG 0000000000000\nCDTEXTFILE "Meta.cdt"\nPERFORMER "Someone"\nTITLE "Meta Game"\n'
     'FILE "Meta.bin" BINARY\n  TRACK 01 MODE2/2352\n    TITLE "Data"\n    FLAGS DCP\n    INDEX 01 00:00:00\n'
     '  TRACK 02 AUDIO\n    FLAGS DCP PRE\n    ISRC ABCDE1234567\n    SONGWRITER "Someone"\n    INDEX 00 00:02:00\n'
     '    INDEX 01 00:04:00\n    INDEX 02 00:04:30\n', {'Meta.bin': 400}, 'ok'),
    # FILE with no type word (hand-written cues).
    ('no-type', 'NoType', 'NoType.cue', 'FILE "NoType.bin"\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'NoType.bin': 6}, 'ok'),
    # A file name in UTF-8 (accents, Japanese).
    ('utf8-name', 'Pokémon', 'Pokémon ポケモン.cue',
     'FILE "Pokémon ポケモン (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     'FILE "Pokémon ポケモン (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n',
     {'Pokémon ポケモン (Track 1).bin': 8, 'Pokémon ポケモン (Track 2).bin': 160}, 'ok'),
    # The ripping PC's absolute path (old CDRWin/Alcohol cues), a one-file
    # disc whose .bin has the cue's name: "<cue name>.bin" is opened.
    ('abs-path', 'Abs', 'Abs.cue', 'FILE "C:\\Rips\\Old Name.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n', {'Abs.bin': 6}, 'ok'),
    # A MODE2/2336 track (some CloneCD/Alcohol conversions) can't be read.
    # Audio gaps under 2 seconds (cd_top's Play starts 150 sectors into a
    # track): per-track files with INDEX 01 only and each gap at the end of
    # the previous file (EAC-style), and a redump-style disc whose INDEX 00
    # gaps are 1 s (track 2) and 3 s (track 3, left as it is). Tracks 2 and
    # 3 of the first start 150 sectors before INDEX 01, in the previous file.
    ('gap-appended', 'App', 'App.cue',
     'FILE "App (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     'FILE "App (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 01 00:00:00\n'
     'FILE "App (Track 3).bin" BINARY\n  TRACK 03 AUDIO\n    INDEX 01 00:00:00\n',
     {'App (Track 1).bin': 200, 'App (Track 2).bin': 180, 'App (Track 3).bin': 30}, 'ok'),
    ('gap-short', 'Short', 'Short.cue',
     'FILE "Short (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
     'FILE "Short (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:01:00\n'
     'FILE "Short (Track 3).bin" BINARY\n  TRACK 03 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:03:00\n',
     {'Short (Track 1).bin': 200, 'Short (Track 2).bin': 180, 'Short (Track 3).bin': 240}, 'ok'),
    ('mode2-2336', 'M2', 'M2.cue', 'FILE "M2.bin" BINARY\n  TRACK 01 MODE2/2336\n    INDEX 01 00:00:00\n', {'M2.bin': 3}, 'fail'),
]

# The cue the model reads for a case whose cue the model's parser doesn't
# take as it is.
MODEL = {
    'lower': 'FILE "Low.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n  TRACK 02 AUDIO\n    INDEX 00 00:02:00\n'
             '    INDEX 01 00:04:00\n',
    'meta': 'FILE "Meta.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n  TRACK 02 AUDIO\n    INDEX 00 00:02:00\n'
            '    INDEX 01 00:04:00\n',
    'no-type': 'FILE "NoType.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n',
}


def words_hex(data):
    data = data + bytes(-len(data) % 4)
    return ''.join(f'{int.from_bytes(data[i:i+4], "little"):08x}\n' for i in range(0, len(data), 4))


def gap_plan(cue):
    """one_file_plan() extended as the firmware is: a PREGAP is zero
    sectors on the disc that are not in the files, before its track's INDEX 01
    (before the file when it is the file's first track), and a first file
    holding track 1's pregap (INDEX 01 past its start) starts the disc at
    INDEX 01. An audio track after the first whose gap before INDEX 01 is
    under 150 sectors starts 150 sectors before INDEX 01 when that is after
    the previous track's INDEX 01 (the firmware's cue()). (image bytes,
    sources, tracks)."""
    files = []   # [name, [[index00 or None, index01, pregap, audio]]]
    msf = lambda t: (lambda m, s, f: (m*60 + s)*75 + f)(*map(int, t.split(':')))
    for line in cue.read_text().splitlines():
        w = line.split()
        if w[0] == 'FILE': files.append([line.split('"')[1], []])
        elif w[0] == 'TRACK': files[-1][1].append([None, None, 0, w[2].upper() == 'AUDIO'])
        elif w[0] == 'PREGAP': files[-1][1][-1][2] = msf(w[1])
        elif w[0] == 'INDEX': files[-1][1][-1][int(w[1])] = msf(w[2])
    lead = files[0][1][0][1]
    image, sources, tracks, audios = b'', [], [], []
    for k, (name, ts) in enumerate(files):
        data = (cue.parent/name).read_bytes()[(lead if k == 0 else 0)*SECTOR:]
        at, start = 0, len(image)//SECTOR   # file sectors emitted; the disc sector it began at
        for i0, i1, gap, audio in ts:
            audios.append(audio)
            if k == 0: i0, i1 = max((i0 if i0 is not None else i1) - lead, 0), i1 - lead
            else: i0 = i1 if i0 is None else i0
            if gap:   # the file's data up to INDEX 01, then the silence
                image += data[at*SECTOR:i1*SECTOR]; at = i1
                here = len(image)//SECTOR; image += bytes(gap*SECTOR)
                tracks.append((here, here + gap))
            else:
                here = len(image)//SECTOR
                tracks.append((here + i0 - at, here + i1 - at))
        image += data[at*SECTOR:]
        sources.append((cue.parent/name, len(image)//SECTOR - start))
    for r in range(1, len(tracks)):
        s, x = tracks[r]
        if audios[r] and x - s < 150 and x > tracks[r - 1][1] + 150: tracks[r] = (x - 150, x)
    return image, sources, tracks


def expected(case, disk, cue, suffix='', mask=0):
    """Write the one-file image, table and test sectors of a cue; (bytes, sectors)."""
    if case.name in MODEL:
        (disk/(cue + '.model')).write_text(MODEL[case.name])
        cue = cue + '.model'
    text = (disk/cue).read_text()
    named = [(l.split('"')[1] if '"' in l else l.split()[1]) for l in text.splitlines() if l.startswith('FILE')]
    bins = sorted(f.name for f in (disk/cue).parent.glob('*.bin'))
    if len(named) == 1 and not ((disk/cue).parent/named[0]).is_file() and len(bins) == 1:
        # The file the firmware falls back to: <cue name>.bin, or a game
        # JSON's slot 101.
        cue = cue + '.model'
        (disk/cue).write_text(text.replace(named[0], bins[0]))
    data = []
    if 'PREGAP' in text or 'lead' in case.name:
        image, sources, tracks = gap_plan(disk/cue)
    else:
        data = []
        plan = one_file_plan(parse_cue(disk/cue), (disk/cue).parent, data)
        if isinstance(plan, str): raise SystemExit(f'{case.name}: generator plan failed: {plan}')
        sources, tracks = plan
        image = b''.join(p.read_bytes() for p, _ in sources)
    sectors = len(image)//SECTOR
    table = track_table(tracks, sectors, region=0, mask=mask, data=data)
    (case/f'table{suffix}.hex').write_text(''.join(f'{w:08x}\n' for w in table))
    (case/f'image{suffix}.hex').write_text(''.join(f'{b:02x}\n' for b in image))
    bounds, at = [0, sectors - 1], 0
    for _, n in sources[:-1]:
        at += n; bounds += [at - 1, at]
    bounds += [t[1] for t in tracks]
    bounds = list(dict.fromkeys(bounds))[:15]
    bounds = bounds[2:] + bounds[:2]   # out of order: forces reopens
    (case/f'bounds{suffix}.hex').write_text(''.join(f'{b:08x}\n' for b in bounds + [0xffffffff]*(16 - len(bounds))))
    return len(image), sectors


# Launch tries (reads of slot 0) a case takes: only a card error on a listed
# file (with the loader's sizes) tries again, the stream's allcomplete held
# until an answer. Others take one, a bad cue or no file at once.
TRIES = {'json-wake-nosz': 2, 'json-cold-giveup': 18, 'json-wake-102': 1, 'json-cold': 3, 'json-cold-long': 8, 'json-cold-open': 3, 'launch-cold-long': 4}
COLD = {'json-wake-nosz': 5, 'json-cold-giveup': 100000, 'json-trk-cold': 1, 'json-cold': 6, 'json-cold-long': 21, 'json-cold-dead': 100000, 'launch-cold-long': 7}   # commands the host fails first: slot 0, slot 102 and the cue in slot 100, per try

# The pause before a launch retry (start.S retry_wait at 0x10, in wait loop
# turns of 104 cycles) is shortened for the bench in a copy of the firmware;
# a retry must still come at least BENCH_WAIT * MIN_TURN cycles after the
# last command (without the pause launch-bad's retries come after ~169,000).
RETRY_WAIT_AT, BENCH_WAIT, MIN_TURN = 0x10, 3000, 100


# Cases given the Chip32 loader's size block, and the most reads their boot
# mount may take (the size probes alone are 13-19 reads each).
SIZE_ARGS = {'json-cold-giveup': ['+sizes', '+mountlimit=40000000'], 'json-wake-102': ['+cold102=30'], 'json-trk-cold': ['+sizes', '+size0', '+no102'], 'json-cold': ['+sizes'], 'json-cold-long': ['+sizes'], 'json-cold-dead': ['+sizes', '+hold=12'], 'launch-cold-long': ['+sizes'], 'launch-none-sizes': ['+sizes'], 'launch-none-empty': ['+sizes', '+empty2'],
             'json-wake-drop-cue': ['+mount_drop=100'],
             'json-wake-drop-save-hold': ['+mount_drop=100', '+mount_hold'],
             'json-wake-drop-table-end': ['+mount_drop=102', '+mount_drop_offset=1600'],
             'json-wake-drop-twice': ['+mount_drop=100', '+mount_drops=2'],
             'json-cold-open': ['+sizes', '+coldopen=2'],
             'json-slow': ['+sizes', '+apf_lat=20000'], 'json-sizes': ['+sizes', '+maxreads=8'], 'json-sizes-swap': ['+sizes_swap', '+maxreads=8'],
             'json-cheats-sizes': ['+sizes', '+maxreads=8'], 'launch-sizes': ['+sizes', '+maxreads=36'], 'json-data2': ['+sizes'],
             'launch-m3u-five': ['+menu2=4', '+slot2=101'],
             'stream-err': ['+serr=5', f'+spause={BENCH_WAIT//4*MIN_TURN}'], 'stream-err-open': ['+sopen=3', '+serr=2', f'+spause={BENCH_WAIT//4*MIN_TURN}'],
             'stream-stall': ['+sstall=1500000'], 'stream-dead-pick': ['+sdead'],
             'stream-stale': ['+sstale=3'], 'stream-menu-err': ['+smenu'], 'stream-drop': ['+sdrop=3'], 'stream-giveup': ['+serr=12', '+sgiveup', f'+spause={BENCH_WAIT//4*MIN_TURN}'], 'stream-hold': ['+shold'],
             'stream-audio-err': ['+saudio', f'+spause={BENCH_WAIT//4*MIN_TURN}'], 'stream-audio-silence': ['+saudio', '+ssilence']}


# Openfile commands the boot mount of a track-sizes case takes: with the
# sizes only the last file's check; falling back, every file (after the
# stale check's open of the last one).
MOUNT_OPENS = {'json-tsz72': 1, 'json-tsz': 1, 'json-tsz-stale': 9, 'json-tsz-cue': 8, 'json-tsz-seg': 1}


CHT_GIVES, CHT_BYNAME = set(), set()   # the cases whose PlayStation.bin, other than cheat_bin(), has CHEATS for this game; found by the file's name
CHT_PATH = False   # scripts/release062/check_cheats.py: the CUE_CHEATS firmware


def bench_firmware(work):
    """A copy of rtl/pocket/psx_cue_fw0-3.hex with retry_wait set to BENCH_WAIT; its prefix.
    CUE_FW_DIR (planted fault: another firmware, e.g. the one before the stream retry) names
    a folder with the four hex files instead."""
    import os
    source = Path(os.environ.get('CUE_FW_DIR', ROOT/'rtl/pocket'))
    lanes = [(source/f'psx_cue_fw{k}.hex').read_text().split() for k in range(4)]
    want = int(re.search(r'^retry_wait:\s*\.word\s+(\w+)', (ROOT/'rtl/pocket/cue_fw/start.S').read_text(), re.M)[1], 0)
    word = RETRY_WAIT_AT//4
    got = sum(int(lanes[k][word], 16) << 8*k for k in range(4))
    if got != want: raise SystemExit(f'firmware word at {RETRY_WAIT_AT:#x} is {got:#x}, not retry_wait {want}: run scripts/build_cue_fw.py')
    for k in range(4):
        lanes[k][word] = f'{BENCH_WAIT >> 8*k & 0xff:02x}'
        (work/f'psx_cue_fw{k}.hex').write_text(''.join(b + '\n' for b in lanes[k]))
    return work/'psx_cue_fw'


def run_case(work, iverilog, vvp, name, folder, cue_name, cue_text, sizes, expect, mode='', other=()):
    case = work/name; case.mkdir()
    disk = case/'disk'; disk.mkdir()
    files = []   # (path on the card, bytes)
    def put(fname, data):
        (disk/fname).parent.mkdir(parents=True, exist_ok=True)
        (disk/fname).write_bytes(data)
        files.append((COMMON + folder + '/' + fname, data))
    for n, (fname, sectors) in enumerate(sizes.items()):
        put(fname, pattern(n + 1, sectors))
    for fname, data in other: put(fname, data if isinstance(data, bytes) else data.encode('utf-8'))
    sbi = next((disk/f for f, _ in other if f.endswith('.sbi')), None)
    disc1 = next(f for f, _ in other if f.endswith('.cue')) if cue_name.endswith('.m3u') else cue_name
    disc2 = next((f for f, _ in other if '(Disc 2)' in f and f.endswith('.cue')), None)
    tsz = mode.split('-tsz')[1] if '-tsz' in mode else None; mode = mode.split('-tsz')[0]
    lc = mode.endswith('-lc'); mode = mode.removesuffix('-lc')
    ch = mode.endswith('-ch'); mode = mode.removesuffix('-ch')
    form = mode[-1] if '-of' in mode else ''   # '-ofN': the host takes only open form N
    mode = mode.split('-of')[0]
    if cue_text is not None: put(cue_name, cue_text.encode('utf-8'))
    picked = len(files) - 1 if cue_text is not None else 0 if files else -1
    if tsz is not None:   # the game JSON's track sizes (slot 97)
        data = bytearray(track_sizes(disk/cue_name))
        if tsz == 'stale': data[-4:] = (int.from_bytes(data[-4:], 'little') + 1).to_bytes(4, 'little')
        if tsz == 'cue': data[4:8] = (int.from_bytes(data[4:8], 'little') + 1).to_bytes(4, 'little')
        put(cue_name.rsplit('.', 1)[0] + '.tsz', bytes(data))
    extra = []
    if mode.startswith('json'):
        extra.append(f'+cue100={picked}')
        if tsz is not None: extra.append(f'+slot97={len(files) - 1}')
        if mode == 'json-sbi99':
            extra += ['+nogetfile', f'+slot99={next(i for i, (p, _) in enumerate(files) if p.endswith(".sbi"))}']
        if mode in ('json-cue', 'json-052', 'json-sbi99', 'json-slots', 'json-slots4') and (len(sizes) == 1 or mode in ('json-052', 'json-slots', 'json-slots4')):
            # pupdate/Pocket Sync (and 0.5.2's layout): the .bin files in 101, 102, ... ('json-slots4': only 101-104)
            for k, fn in enumerate(sizes):
                if mode == 'json-slots4' and k >= 4: break
                extra.append(f'+slot{101 + k}={next(i for i, (p, _) in enumerate(files) if p.endswith("/" + fn))}')
        if ch and not CHT_PATH:
            extra += ['+cheats', '+cheatcheck=1', f'+slot98={next(i for i, (p, _) in enumerate(files) if p.endswith(".cht"))}']
            ram = RETRO_RAM if 'enable' in next(d for p, d in files if p.endswith('.cht')).decode() else CHEAT_RAM
            (case/'cheatcheck.hex').write_text(''.join(f'{a:08x}\n{v:08x}\n' for a, v in ram) + 'ffffffff\n')
        if ch and mode == 'json-trk': extra.append('+slot101=0')
        files.append((COMMON + folder + '/Game.json', b'{"instance": {}}\n'))
        if mode == 'json-trk':
            extra.append(f'+trk102={len(files)}')
            files.append((COMMON + folder + '/Game.trk', bytes(1600)))
        picked = len(files) - (2 if mode == 'json-trk' else 1)
    if ch and CHT_PATH:   # CUE_CHEATS firmware: PlayStation.bin, no slot
        data = next((d for p, d in files if p.endswith('/PlayStation.bin')), None)
        files = [('/Assets/cheats/common/PlayStation.bin' if p.endswith('/PlayStation.bin') else COMMON + p.rsplit('/', 1)[1] if p.endswith('/playstation_settings.txt') else p, d) for p, d in files]
        st = next((d for p, d in files if p.endswith('/playstation_settings.txt')), None)
        if st is not None:
            import extras_settings
            extra.append('+extras=%08x' % int.from_bytes(bytes(extras_settings.parse(st.decode('latin1'))), 'little'))
        gives = data == cheat_bin() or name in CHT_GIVES
        ram = CHEAT_RAM if gives else [(0x8000, 0), (0x8038, 0), (0x8020, 0x100)]
        extra += ['+cheats', '+chtpath', '+cheatcheck=1'] + ([] if gives else ['+nocht']) + (['+nofile'] if data is None else []) + (['+nogetfile'] if 'nopath' in name else []) + (['+lower'] if 'lower' in name else []) + (['+slowname'] if 'slowname' in name else []) + (['+byname'] if name in CHT_BYNAME else []) + (['+cheatrun'] if os.environ.get('CHEAT_RUN') else [])
        (case/'cheatcheck.hex').write_text(''.join(f'{a:08x}\n{v:08x}\n' for a, v in ram) + 'ffffffff\n')
    blob, meta, paths = bytearray(), [], []
    for path, data in files:
        meta += [len(blob), len(data)]
        blob += data
        p = path.encode() + b'\0'
        paths.append(p + bytes(256 - len(p)))
    (case/'fs.hex').write_text(''.join(f'{b:02x}\n' for b in blob))
    (case/'meta.hex').write_text(''.join(f'{v:08x}\n' for v in meta))
    (case/'paths.hex').write_text(''.join(words_hex(p) for p in paths))
    args = [f'+base={case}', f'+nfiles={len(files)}', f'+picked={picked}'] + (['+launch'] if mode else []) + extra + ([f'+openform={form}'] if form else [])
    if mode:
        tries = TRIES.get(name, 1)
        args += [f'+tries={tries}', f'+cold={COLD.get(name, 0)}'] + ([f'+minpause={BENCH_WAIT*MIN_TURN}'] if tries > 1 else [])
    if expect == 'ok':
        size, sectors = expected(case, disk, disc1, mask=libcrypt_mask(sbi) if lc and sbi else 0)
        args += [f'+size={size}', f'+sectors={sectors}']
        if disc2:
            size, sectors = expected(case, disk, disc2, '2')
            args += [f'+size2={size}', f'+sectors2={sectors}']
    elif expect == 'json':
        args.append('+json')
    elif expect == 'bin':
        args.append('+bin')
    else:
        args.append('+fail')
    args += SIZE_ARGS.get(name, []) + os.environ.get('CUE_TB_EXTRA', '').split()
    out = subprocess.run([vvp, str(work/('tb_ch.vvp' if ch else 'tb_lc.vvp' if lc else 'tb.vvp')), *args], capture_output=True, text=True, timeout=1800)
    text = out.stdout + out.stderr
    ok = 'PASS' in text and 'FAIL' not in text
    opens = re.search(r'mount_cost: .*? opens=(\d+)', text)
    if name in MOUNT_OPENS and (not opens or int(opens[1]) != MOUNT_OPENS[name]):
        ok = False; print(f'{name}: boot mount took {opens[1] if opens else "?"} openfiles, not {MOUNT_OPENS[name]}')
    print(f'{name}: {"pass" if ok else "FAIL"}  ' + ' '.join(l for l in text.splitlines() if l.startswith(("launch", "mount", "menu", "probe", "cheats", "stack", "stream"))), flush=True)
    if not ok or os.environ.get('CUE_TB_EXTRA'): print(text if os.environ.get('CUE_TB_EXTRA') else text[-3000:])
    return ok


# Captured release RTL includes optional signals and identity LUTs that are
# absent from the base source. Use the same bench with either input.
CUE_MOUNT = Path(os.environ.get('CUE_MOUNT_SV', ROOT/'rtl/pocket/psx_cue_mount.sv')).resolve()
MOUNT_FEATURES = {
    'd_abort': '-DCMD_ABORT',
    'save_hold': '-DSAVE_HOLD',
    'cur_disc_o': '-DDISC_REPORT',
    'psx_hold_cell': '-DCUE_HOLD_CELL',
    'extras_wr': '-DEXTRAS',
}
CASE_FEATURES = {
    'stream-drop': {'-DCMD_ABORT'},
    'stream-hold': {'-DSAVE_HOLD'},
    'json-wake-drop-cue': {'-DCMD_ABORT'},
    'json-wake-drop-table-end': {'-DCMD_ABORT'},
    'json-wake-drop-twice': {'-DCMD_ABORT'},
    'json-wake-drop-save-hold': {'-DCMD_ABORT', '-DSAVE_HOLD'},
}


def main():
    iverilog, vvp = find_tool('iverilog'), find_tool('vvp')
    if not iverilog or not vvp: raise SystemExit('iverilog/vvp not found')
    parent = ROOT/'build/sim/cue-mount'; parent.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix='run-', dir=parent)); print(work)
    serv = ROOT/'references/serv/rtl'
    if not (serv/'serv_rf_top.v').is_file(): raise SystemExit('references/serv is missing: git submodule update --init references/serv')
    fw = bench_firmware(work)
    mount_text = CUE_MOUNT.read_text()
    features = [define for signal, define in MOUNT_FEATURES.items() if signal in mount_text]
    for vvp_name, lc, ch in (('tb.vvp', 0, 0), ('tb_lc.vvp', 1, 0), ('tb_ch.vvp', 1, 1)):
        subprocess.run([iverilog, '-g2012', '-o', str(work/vvp_name), f'-Ptb_cue_mount.FW="{fw}"',
                        f'-Ptb_cue_mount.LC={lc}', f'-Ptb_cue_mount.CH={ch}', *[str(p) for p in SERV_FILES(serv)], *features, str(CUE_MOUNT),
                        str(ROOT/'sim/pocket/tb_cue_mount.sv')], check=True)
    only = sys.argv[1:]
    cases = [case for case in CASES if (case[0] in only if only else CASE_FEATURES.get(case[0], set()).issubset(features))]
    missing = set(only) - {case[0] for case in cases}
    if missing:
        raise SystemExit(f'unknown cue cases: {sorted(missing)}')
    unsupported = [case[0] for case in cases if not CASE_FEATURES.get(case[0], set()).issubset(features)]
    if unsupported:
        raise SystemExit(f'cue RTL lacks the features for: {unsupported}')
    results = [run_case(work, iverilog, vvp, *case) for case in cases]
    print(f'{sum(results)}/{len(results)} cases pass')
    if not all(results): raise SystemExit(1)


if __name__ == '__main__':
    main()
