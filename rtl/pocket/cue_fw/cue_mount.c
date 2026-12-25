// SPDX-License-Identifier: MIT
// Firmware for psx_cue_mount (SERV, RV32I): play a .cue or .bin picked from
// the launch list or with "Load disc" (docs/pocket-cue-loading.md).
//
// The hardware (rtl/pocket/psx_cue_mount.sv) gives this program:
//   - APF target commands (read, getfile, openfile) with wired fields,
//   - the path struct (0x2000) and a 512-byte read window (0x2200) in RAM,
//   - the stream's held target request (id, offset, length) and its done,
//   - slot updates for the stream, its allcomplete, and the size it sees for
//     the disc and table slots,
//   - bridge writes into the stream's window (the generated table file).
// Built by scripts/build_cue_fw.py into rtl/pocket/psx_cue_fw.hex.
//
// A pick is sniffed with a 4-byte read: from the launch list '{' or nothing
// readable is a game JSON, left to APF. A raw sector starts with 0x00: a
// plain image, passed on unchanged from Load disc, or from the launch list
// measured and read through LAUNCH_SLOT. Anything else is a cue: getfile
// gives its folder; FILE / TRACK / INDEX / PREGAP are parsed (non-raw track
// types, more than 99 files or tracks fail); every FILE is opened into
// FILE_SLOT and measured with 4-byte reads (APF reports no size for a
// core-opened file and fails a read past the end); the layout is checked as
// make_pocket_instances.py one_file_plan() does. The disc is then the files
// back to back, with the track table of track_table().
//
// Multi-disc games: a cue whose path names "(Disc d)" (redump) has siblings
// with the other numbers. With the core menu's Disc list (prepare
// --disc-menu), every disc slot shows this program's disc; when the menu
// asks for disc k, the stream's table lookups wait (menu_hold) while the
// sibling cue is opened into CUE2_SLOT and mounted in place of the current
// one. A disc the game doesn't have keeps the current one. The disc picked
// at launch wins over the Disc remembered from an earlier game.
//
// A .m3u playlist (as DuckStation reads them: one disc per line, relative
// to the playlist, # comments) is a multi-disc game with one save: its
// first entry is mounted, and the menu's Disc k is entry k. Entries are
// cues or plain images, opened into CUE2_SLOT.
//
// Cheats (prepare --cheats): a game JSON's slot 98 holds a GameShark code
// list as text (the plugin and make_pocket_instances.py put it there). Its
// codes are read at launch and, while the Cheats setting is on, applied to
// main RAM once per frame through psx_cue_mount's main RAM port. Builds
// without the port have no slot 98, so the list stays empty.

typedef unsigned int u32;
typedef unsigned char u8;

#define IO      ((volatile u32 *)0x80000000)
#define INJ     ((volatile u32 *)0xC0000000)   // word w of the stream's window
#define PATH    ((volatile u8 *)0x2000)
#define PATHW   ((volatile u32 *)0x2000)
#define CHUNK   ((volatile u8 *)0x2200)
#ifdef CUE_CHEATS
#define WIN_END __attribute__((section(".winend")))   // behind the read window (link_cheats.ld)
#else
#define WIN_END
#endif
#ifdef CUE_CHEATS
#define SMALL __attribute__((minsize))   // not on the way of a mount or a sector: room for those
#else
#define SMALL
#endif

// IO writes
enum { W_CMD, W_IDLEN, W_OFF, W_DONE, W_UPD, W_FLAGS, W_DISC, W_CLR };
// IO reads
// R_STATUS: status in bits 7:0, the menu's Disc in 9:8, the stream's slot
// in 18:10 and length in 30:19, bit 31 set when LibCrypt is on (ST_LC)
// R_UOFF: the stream's offset in bits 30:0 (slots are below 1 GiB), the
// menu Disc's bit 2 in bit 31 (Disc 5)
enum { R_STATUS, R_UOFF, R_CHEAT };
// R_CHEAT (prepare --cheats): the last main RAM read in bits 15:0, the
// Cheats setting in bit 29, a toggle per frame in bit 30, an access running
// in bit 31
#define CH_ON   (1u << 29)
#define CH_BUSY 0x80000000u
#define CH_HOLD 0x10000u       // a save holds the drive (save-readout-end)
#define CLR_CHEAT 0x80000000u   // W_CLR: start the main RAM access W_IDLEN and W_OFF describe
#define ST_ERR   7u
#define ST_CMD   8u      // a command is running
#define ST_U     16u     // the stream's read is waiting
#define ST_UPD   32u     // a Load disc pick is waiting
#define ST_BOOT  64u     // allcomplete rose: the launch list's file
#define ST_MENU  128u    // the menu's Disc is not the one loaded (stream lookups wait)
#define ST_LC    0x80000000u   // read the cue's .sbi (prepare --cue-libcrypt)
#define CLR_DISC 16u     // W_CLR: bits 3:0 are the disc in the drive, 0 unknown (save-disc-wrong RTL; else nothing)
#define CLR_MENU 128u    // W_CLR: forget that the menu was open (a later DISC_SLOT update is no pick)
enum { K_READ = 0, K_GETFILE = 1, K_OPEN = 2, K_USEU = 4 };   // K_USEU: into the stream's window
#define F_ALLC    1u     // the stream's allcomplete
#define F_MOUNTED 2u     // a cue is the disc
#define F_FAILED  4u     // the last cue did not mount
#define F_VDISC   8u     // the stream sees DISC_SLOT at W_DISC bytes
#define F_VTABLE  16u    // the stream sees TABLE_SLOT at 1,600 bytes
#define F_IDLE    32u    // the stream may start a read
#define F_ACCEPT  64u    // any DISC_SLOT update is a pick (not only after the menu)
#define F_DISC    0x700u // the menu Disc the disc was loaded for (bits 10:8)

#define DISC_SLOT   101u
#define LAUNCH_SLOT 0u
#define TABLE_SLOT  102u
#define FILE_SLOT   103u
#define CUE_SLOT    100u    // a game JSON's cue (Pocket Sync, pupdate, make_pocket_instances.py)
#define CUE2_SLOT   104u    // another disc's cue, opened by this program
#define MAXF 99u
#define MAXT 99u
#define NONE 0xffu

#define BIG __attribute__((section(".big")))
#define NOINLINE __attribute__((noinline))   // code space: 8 KiB
static u32 fname[MAXF] BIG;        // name offset in the cue | length << 16 | PREGAP sectors before it << 24
static u32 fsec[MAXF + 1] BIG;     // first sector; fsec[nfiles] = total
// Segments: a PREGAP in the middle of a file (ImgBurn-style merged cues:
// TRACK 02 AUDIO / PREGAP 00:02:00, the gap not in the .bin) splits it, so
// "files" are segments of the cue's FILEs: physical file << 24 | the
// segment's first sector in it.
static u32 fseg[MAXF];              // in .bss (HIGH): BIG is full
static u32 tstart[MAXT] BIG;       // parse: sectors in the file | file << 24; then absolute
static u32 ti1[MAXT] BIG;          // INDEX 01, as tstart; | audio << 31
static u8 base[256] BIG;           // the picked cue's path, for its sibling discs
static u32 marks[4], nmarks;       // where base names its disc number
static u32 fb;                     // '0' + the disc of the cue base names; 0: a playlist entry
static u32 cur;                    // its disc number d from "(Disc d)", 0 for none
static u32 lcmask;                 // the disc's LibCrypt mask (table word 3)
static u32 lead;                   // sectors before track 1's INDEX 01 in the first file, not on the disc

static u32 flags, nfiles, ntracks, total, open_file, dirlen, pick, cue_size, bin, nphys;
static u32 rd = FILE_SLOT;         // where file k is read: FILE_SLOT, or (DISC_SLOT) a game JSON's slot 101 + k
static u32 json;                   // the cue came from a game JSON (its .bin is in DISC_SLOT)
#ifdef CUE_DIRECT
// cue-direct (release062 area061_cue_direct.py): when a mount reads its files by path (rd == FILE_SLOT: a picked cue,
// or a game JSON that names only the cue, as make_pocket_instances writes for more files than the core declares),
// file 0 (Track 01) is opened once into TABLE_SLOT (102: declared; in this mode the track table comes from
// table_word, so no APF read uses it; 101 cannot: a picked disc's or a game JSON's .bin is loaded there) and stays
// there; the other files share FILE_SLOT as before. A switch between an audio track's file and Track 01 then no longer reopens Track 01
// (Rayman (Japan)'s intro skip: an open plus a slow first read at a far offset of a fresh 100 MB file). dmask: file 0
// lives in 102 (set when the mount ends); held0: 102 holds it now (cleared by a read error, as open_file).
static u32 dmask, held0, dok;   // dok: the mount's first probe failed (or no JSON): no file of the JSON is in 101-104
#define OPEN_SLOT slot
#define DIRECT(k) (dmask && !(fseg[k] >> 24))
#define RSLOT(k) (rd == FILE_SLOT ? (DIRECT(k) ? TABLE_SLOT : FILE_SLOT) : DISC_SLOT + (fseg[k] >> 24))
#else
#define OPEN_SLOT FILE_SLOT
#endif
static u32 cbase, clen, cpos;      // read window: cue bytes [cbase, cbase+clen); next byte
static int c;                      // the byte being parsed, -1 at the end

// RV32I has no multiply; the compiler calls this.
u32 __mulsi3(u32 a, u32 b) { u32 r = 0; while (b) { if (b & 1) r += a; a <<= 1; b >>= 1; } return r; }
// The compiler turns the counting loops below into divisions.
u32 __udivsi3(u32 n, u32 d) {
    u32 q = 0, r = 0;
    for (int i = 31; i >= 0; i--) { r = r << 1 | (n >> i & 1); if (r >= d) { r -= d; q |= 1u << i; } }
    return q;
}
u32 __umodsi3(u32 n, u32 d) { return n - __udivsi3(n, d) * d; }
static u32 sectors_to_bytes(u32 n) { return (n << 11) + (n << 8) + (n << 5) + (n << 4); }   // n * 2352

static void setf(u32 f) { flags = f; IO[W_FLAGS] = f; }

// Probe words (psx_cue_mount DEBUG=1 shows them; release ignores the
// stores): W_DBG+0 the line of the last fail() and the last open's error (opn), +1 the
// last command and +2 the last getfile or open that failed (kind | slot << 4
// | error << 16 | command count << 20), +3 and +4 the first 8 path bytes
// after the first getfile, +5 and +6 the last 8 path bytes of that failed
// getfile or open (first byte in bits 31:24), +7 the LibCrypt mask.
#define W_DBG 8
#define ERR_ABORTED 7u   // APF command timed out and the bridge gave it up
#define CLR_ABORT 256u   // W_CLR: give the running APF command up, error 7 (cmd-abort-bridge RTL; else nothing)
extern const u32 retry_wait;   // start.S: the launch retry pause, in wait loop turns (0.42 s)
#ifdef CUE_DEBUG   // only a debug readout build (psx_cue_mount DEBUG=1) shows the words below: code space
static u32 ncmd, dbg_got;
NOINLINE static u32 pack4(u32 i) { return (u32)PATH[i] << 24 | (u32)PATH[i + 1] << 16 | (u32)PATH[i + 2] << 8 | PATH[i + 3]; }
#endif

// A launch mount ends on a definite answer. APF's result codes: a read's 1 is
// a slot not defined; its 2 is any error or a read out of range, so it means
// the card only for a file the Chip32 loader's sizes list (known()), read in
// range; an open's 2, 3 and 4 are no slot, no such file, a bad path, and its 5
// a general error. Those card errors set again: this launch is tried again,
// the CPU waiting (the boot gate), for up to CARD_TRIES tries (about 30 s).
// A track file's open that still fails with 2, 3 or 4 (after the renamed-.bin
// fallback) is treated the same: a cold card can answer so while it wakes.
// A launch still failing then boots with no disc (F_ALLC; the BIOS CD player
// shows no disc) instead of holding the CPU on a black screen.
// launch-retry-bounded
#define CARD_TRIES 18u
static u32 again;
NOINLINE static u32 known(u32 slot);
#define TAB (1u << 31)   // known(TAB): the sizes table's magic on a boot mount, 0 without the table
// launch-cold-nosizes: a boot mount without the loader's sizes table (a wake: the Chip32 loader did not run)
// cannot tell a cold card from no file by the sizes, so a read's 2 on the launch slot (0) or the cue
// (100), both defined (no file is APF's 1/3), is the card: tried again. Without it a multi-file cue was
// left to APF (no disc: Mega Man Legends' wake, DISC_ID 0).
NOINLINE static void cmd_failed(u32 kind, u32 id, u32 s, u32 off) {   // off: only a first word's 2 (size probes read past the end)
    if (kind == K_OPEN ? s == 5 : kind == K_READ && s == 2 && (known(id) || (!off && !known(TAB) && (id == 0 || id == 100)))) again = 1;   // with the sizes, known() decides (launch-none-empty)
}

// One APF target command; its error (0 = done).
NOINLINE static u32 cmd(u32 kind, u32 id, u32 off, u32 len) {
    // While a save holds the drive (from its quiet point until the Pocket has read the Memory out:
    // save-readout-end RTL, 0x08 reads exactly bit 16) the Pocket gets no command: one sent during
    // the read-out is never answered (drive-state.md, audit-059 #16: every command, not only the
    // stream's). A core without the RTL reads the status word there, never 0x10000 (its LIBCRYPT
    // bit or a length while a read waits; the boot, pick and menu paths read with a length too).
    // A dropped metadata read can hide the CUE or make a track look like a
    // prebuilt table on wake. Ask once more before interpreting its result.
    // Sector reads already have their own recovery in serve().
    u32 s;
    IO[W_IDLEN] = id | len << 16;
    IO[W_OFF] = off;
    for (u32 retry = kind == K_READ;; retry = 0) {
#ifdef CUE_CHEATS
        while (IO[R_CHEAT] & CH_HOLD) ;   // CHEATS=1 RTL: the same bit, beside the cheat port's
#else
        while (IO[R_CHEAT] == 0x10000u) ;
#endif
        IO[W_CMD] = kind;
        u32 n = retry_wait << 3;
        while ((s = IO[R_STATUS]) & ST_CMD)
            if (!--n) IO[W_CLR] = CLR_ABORT;
        s &= ST_ERR;
        if (s != ERR_ABORTED || !retry) break;
    }
    if (s) cmd_failed(kind, id, s, off);
#ifdef CUE_DEBUG
    u32 d = kind | id << 4 | s << 16 | ++ncmd << 20;
    IO[W_DBG + 1] = d;
    if (kind == K_GETFILE && !dbg_got) { dbg_got = 1; IO[W_DBG + 3] = pack4(0); IO[W_DBG + 4] = pack4(4); }
    if (s && (kind == K_GETFILE || kind == K_OPEN)) {
        u32 i = 0;
        while (i < 255 && PATH[i]) i++;
        IO[W_DBG + 2] = d;
        if (i >= 8) { IO[W_DBG + 5] = pack4(i - 8); IO[W_DBG + 6] = pack4(i - 4); }
    }
#endif
    return s;
}

// Open the path struct's file into slot (its error; W_DBG+0 bits 14:12).
static u32 oerr;
NOINLINE static u32 opn(u32 slot) {
    oerr = cmd(K_OPEN, slot, 0, 0);
#ifdef CUE_DEBUG
    IO[W_DBG] = oerr << 12;
#endif
    return oerr;
}

// The largest n < 2^(k+1) whose word ending at n*unit reads (n >= 1, or 0).
__attribute__((minsize)) static u32 probe(u32 slot, u32 unit, int k) {
    u32 n = 0;
    for (; k >= 0; k--) {
        u32 t = n | 1u << k, end = t * unit;
        if (end >= 4 && !cmd(K_READ, slot, end - 4, 4)) n = t;
    }
    return n;
}

// Slot sizes from the Chip32 loader (support/chip32/psx_bios_check.asm): its
// table pass writes "SIZE" and the sizes of slots 0, 99, 100, 101, 102 and
// 98 (0 for no file) into the path struct's last 64 bytes, which APF never
// uses. Each probe costs about 19 APF commands of some 45 ms on the Pocket
// (docs/pocket-launch-timing.md), so the boot mount takes a size from here
// when it has one. Only the boot mount: a Load disc pick or a menu Disc may
// hold another file. The words may arrive byte-swapped (Chip32 pmpw).
#define SIZES      ((volatile u32 *)0x21C0)
#define SIZE_MAGIC 0x53495A45u
static u32 boot_sizes;
static u32 bswap(u32 v) { return v >> 24 | (v >> 8 & 0xff00u) | (v << 8 & 0xff0000u) | v << 24; }
NOINLINE static u32 known(u32 slot) {
    if (!boot_sizes) return 0;
    u32 m = SIZES[0], i;
    if (m != SIZE_MAGIC && m != bswap(SIZE_MAGIC)) return 0;
    switch (slot) { case 0: i = 1; break; case 99: i = 2; break; case 100: i = 3; break;
                    case 101: i = 4; break; case 102: i = 5; break; case 98: i = 6; break; case TAB: return m; default: return 0; }
    u32 v = SIZES[i];
    return m == SIZE_MAGIC ? v : bswap(v);
}
// probe()'s answer from a known size, else probe().
NOINLINE static u32 measure(u32 slot, u32 unit, int k) {
    u32 size = known(slot);
    if (!size) return probe(slot, unit, k);
    if (size < 4) return 0;
    u32 n = unit == 1 ? size : __udivsi3(size, unit), most = (2u << k) - 1;
    return n > most ? most : n;
}

// Track sizes (slot 97, make_pocket_instances.py and the plugin): a game JSON
// whose files are opened by path can carry each FILE's sectors, so the boot
// mount needs no openfile and size probe per file (Street Fighter Collection's
// 72 took longer than the boot timer). Words: "TSZ1", the cue's bytes, the
// FILE count, then each FILE's 2,352-byte sectors. Word i, or 0.
#define TSZ_SLOT  97u
#define TSZ_MAGIC 0x315A5354u
NOINLINE static u32 tsz_word(u32 i) {
    clen = 0;
    return cmd(K_READ, TSZ_SLOT, 4 * i, 4) ? 0 : *(volatile u32 *)CHUNK;
}

// ---------------- cue text ----------------
#ifdef CUE_CHEATS
// Every letter of a cue comes through here: nothing is saved on the stack while it is in the window. (One function with
// the read in it saves 5 registers for each.)
NOINLINE static int getb(void);
NOINLINE static int more(void) {
    u32 base = cpos & ~3u, left = cue_size - base, len = left >= 256 ? 256 : left & ~3u;
    if (!len) { base = cue_size - 4; len = 4; }   // under a word left: the last word
    clen = 0;
    if (cmd(K_READ, pick, base, len)) return -2;
    cbase = base; clen = len;
    return getb();
}
NOINLINE static int getb(void) {
    if (cpos >= cue_size) return -1;
    u32 at = cpos - cbase;   // a backwards seek wraps it beyond the window
    if (at >= clen) return more();
    cpos++;
    return CHUNK[at];
}
#else
NOINLINE static int getb(void) {
    if (cpos >= cue_size) return -1;
    // A backwards seek wraps the unsigned offset beyond the 256-byte window.
    if (cpos - cbase >= clen) {
        u32 base = cpos & ~3u, left = cue_size - base;
        u32 len = left >= 256 ? 256 : left & ~3u;
        if (!len) { base = cue_size - 4; len = 4; }   // under a word left: the last word
        clen = 0;
        if (cmd(K_READ, pick, base, len)) return -2;
        cbase = base; clen = len;
    }
    return CHUNK[cpos++ - cbase];
}
#endif
NOINLINE static void adv(void) { if (c >= 0) c = getb(); }
static int space(int x) { return x == ' ' || x == '\t' || x >= 0x80; }   // high bytes: a UTF-8 BOM
static int eol(int x) { return x == '\n' || x == '\r' || x < 0; }
static int upper(int x) { return x >= 'a' && x <= 'z' ? x - 32 : x; }
static int digit(int x) { return x >= '0' && x <= '9'; }
static void skipsp(void) { while (c >= 0 && space(c)) adv(); }
static u32 number(int *ok) {
    u32 v = 0; *ok = digit(c);
    while (digit(c)) { v = v * 10 + (u32)(c - '0'); adv(); }
    return v;
}

// The current track's INDEX 00/01 and PREGAP into tstart and ti1; 0 if
// it can't mount.
__attribute__((minsize)) static int finish(int has0, int has1, u32 i0, u32 i1, int audio, u32 pg) {
    u32 r = ntracks - 1, f = nfiles - 1;
    if (!has1) return 0;
    if (pg) {
        if (has0) return 0;
        if (r && tstart[r - 1] >> 24 == f) {
            // Inside a file that already has a track: a new segment of the
            // same file from this track's INDEX 01, the gap before it.
            if (nfiles == MAXF || i1 <= (fseg[f] & 0xffffff)) return 0;
            fname[nfiles] = (fname[f] & 0xffffff) | pg << 24;
            fseg[nfiles] = (fseg[f] & 0xff000000) | i1;
            f = nfiles++;
        } else if (i1) return 0;   // before a file's first track, at its first sector
        else fname[f] |= pg << 24;
    }
    // Indexes count from the segment's start. An audio track's gap shorter
    // than 2 seconds is widened in cue() once the disc is laid out.
    u32 b = fseg[f] & 0xffffff;
    if ((has0 ? i0 : i1) < b) return 0;
    tstart[r] = ((has0 ? i0 : i1) - b) | f << 24;
    ti1[r] = (i1 - b) | (u32)audio << 31;
    return 1;
}

// MM:SS:FF in frames; 0 with *ok clear on bad syntax.
__attribute__((minsize)) static u32 frames(int *ok) {
    u32 mm, ss, ff;
    mm = number(ok); if (!*ok || c != ':') return *ok = 0; adv();
    ss = number(ok); if (!*ok || c != ':') return *ok = 0; adv();
    ff = number(ok);
    return (mm * 60 + ss) * 75 + ff;
}

// FILE / TRACK / INDEX / PREGAP into fname, tstart and ti1; 0 on a cue that
// can't mount. A PREGAP (silence not in the files) is taken for the first
// track of a file starting at its first sector: those sectors read as zeros
// before the file.
NOINLINE static int parse(void) {
    int ht = 0, has0 = 0, has1 = 0, audio = 0, ok;
    u32 i0 = 0, i1 = 0, pg = 0;
    nfiles = ntracks = nphys = 0;
    cbase = clen = cpos = 0;
    c = getb();
    for (;;) {
        while (c >= 0 && (eol(c) || space(c))) adv();
        if (c == -2) return 0;
        if (c < 0) break;
        int k0 = upper(c), k1 = 0;
        adv();
        if (!eol(c) && !space(c)) k1 = upper(c);
        while (!eol(c) && !space(c)) adv();
        skipsp();
        // Keywords by their first two letters (FIle, TRack, INdex, PRegap;
        // the others differ).
        if ((k0 == 'F' && k1 == 'I') || (k0 == 'T' && k1 == 'R')) {
            if (ht) {
                if (!finish(has0, has1, i0, i1, audio, pg)) return 0;
            }
            ht = 0;
            if (eol(c)) return 0;
            if (k0 == 'F') {
                if (nfiles == MAXF) return 0;
                u32 len = 0, off;
                if (c == '"') { adv(); off = cpos - 1; while (!eol(c) && c != '"') { len++; adv(); } }
                else { off = cpos - 1; while (!eol(c) && c != ' ' && c != '\t') { len++; adv(); } }
                if (!len || len > 255) return 0;
                fseg[nfiles] = nphys++ << 24;
                fname[nfiles++] = off | len << 16;
            } else {
                if (!nfiles || ntracks == MAXT) return 0;
                number(&ok);
                if (!ok || !space(c)) return 0;
                skipsp();
                // AUDIO, or a raw data type (MODE1/2352, MODE2/2352)
                int first = upper(c), t0 = 0, t1 = 0;
                while (!eol(c) && !space(c)) { t0 = t1; t1 = c; adv(); }
                audio = first == 'A';
                if (!audio && !(t0 == '5' && t1 == '2')) return 0;
                ntracks++; ht = 1; has0 = has1 = 0; i0 = i1 = pg = 0;
            }
        } else if (k0 == 'I' && k1 == 'N') {
            if (!ht || eol(c)) return 0;
            u32 n = number(&ok);
            if (!ok || !space(c)) return 0;
            skipsp();
            u32 f = frames(&ok);
            if (!ok) return 0;
            if (n == 0) { i0 = f; has0 = 1; }
            else if (n == 1) { i1 = f; has1 = 1; }
        } else if (k0 == 'P' && k1 == 'R') {
            if (!ht || has0 || has1) return 0;
            pg = frames(&ok);
            if (!ok || pg > 255) return 0;
        }
        while (!eol(c)) adv();
        if (c == -2) return 0;
    }
    if (ht) {
        if (!finish(has0, has1, i0, i1, audio, pg)) return 0;
    }
    return nfiles && ntracks;
}

// Build "<cue folder><name of file k>" in the path struct and open it into
// FILE_SLOT; its error (0 = open).
#ifdef CUE_CHEATS   // code space: one copy of open()'s and open_disc()'s loops
// base with the disc number fb into the path struct; its length.
NOINLINE static u32 base_path(void) {
    u32 i = 0;
    for (; i < 255 && base[i]; i++) PATH[i] = base[i];
    PATH[i] = 0;
    for (u32 m = 0; m < nmarks; m++) PATH[marks[m]] = fb;
    return i;
}
#endif
__attribute__((minsize)) NOINLINE static u32 open(u32 k) {
    u32 off = fname[k] & 0xffff, len = fname[k] >> 16 & 0xff, at = off & 3, err;
    if (rd == DISC_SLOT) { open_file = k; return 0; }
#ifdef CUE_DIRECT
    u32 slot = FILE_SLOT;
    if (DIRECT(k)) { if (held0) return 0; slot = TABLE_SLOT; }   // Track 01 into 102; FILE_SLOT keeps what it holds
    else open_file = NONE;
#else
    open_file = NONE;
#endif
    if (dirlen + len > 255) return 1;
    clen = 0;
    if ((err = cmd(K_READ, pick, off & ~3u, (len + at + 3) & ~3u))) return err;
    for (u32 i = 0; i < len; i++) { u32 x = CHUNK[at + i]; PATH[dirlen + i] = x == '\\' ? '/' : x; }
    PATH[dirlen + len] = 0;
    err = opn(OPEN_SLOT);
    // A one-file cue whose .bin was renamed along with it: "<cue name>.bin".
    if (err && nphys == 1 && fb) {
#ifdef CUE_CHEATS
        u32 i = base_path();
#else
        u32 i = 0;
        for (; i < 255 && base[i]; i++) PATH[i] = base[i];
        for (u32 m = 0; m < nmarks; m++) PATH[marks[m]] = fb;
#endif
        if (i > 4 && PATH[i - 4] == '.') {
            PATH[i - 3] = 'b'; PATH[i - 2] = 'i'; PATH[i - 1] = 'n'; PATH[i] = 0;
            err = opn(OPEN_SLOT);
        }
    }
    if (err > 1 && err < 5) again = 1;   // launch-retry-bounded: a track that does not open may be a waking card
    IO[W_CLR] = CLR_MENU;
    if (err) return err;
#ifdef CUE_DIRECT
    if (slot == TABLE_SLOT) { held0 = 1; return 0; }
#endif
    open_file = k;
    return 0;
}

// ---------------- track table (make_pocket_instances.py track_table) ----------------
// Divisions by constants as multiplies (exact for v < 1024 and r < 4500):
// SERV's are slow and the stream waits for the table.
// v / unit by subtraction (no divide on RV32I), v keeps the remainder
NOINLINE static u32 cnt(u32 *v, u32 unit) { u32 n = 0; while (*v >= unit) { *v -= unit; n++; } return n; }
static u32 bcd(u32 v) { u32 t = cnt(&v, 10); return t << 4 | v; }
static u32 msf(u32 v) {   // bcd(min) << 8 | bcd(sec) of v sectors, one BCD digit per count
    u32 r = cnt(&v, 45000) << 12; r |= cnt(&v, 4500) << 8;
    return r | cnt(&v, 750) << 4 | cnt(&v, 75);
}
__attribute__((minsize)) NOINLINE static u32 table_word(u32 w) {
    if (w == 0) return bcd(ntracks) << 8 | ntracks;
    if (w == 1) return total + 150;
    if (w == 2) return msf(total + 150);
    if (w == 3) return lcmask;   // region (set by the stream), LibCrypt mask
    u32 r = (w - 4) >> 2;
    if (r >= ntracks) return 0;
    switch (w & 3) {
    case 0: return r ? tstart[r] + 150 : 0;
    case 1: return (r + 1 < ntracks ? tstart[r + 1] : total) + 149;
    case 2: return (ti1[r] >> 31) << 16 | msf((ti1[r] & 0xfffff) + 150);
#ifdef CUE_INDEX01
    // release062 cd_index01: INDEX 01 itself (cd_top otherwise places it 150 sectors after the start)
    case 3: return (ti1[r] & 0xfffff) + 150;
#endif
    default: return 0;
    }
}

// ---------------- mount ----------------
// How a mount reports: a Load disc pick sends the stream a slot update, a
// launch pick releases its allcomplete, a menu Disc does neither.
enum { M_PICK, M_LAUNCH, M_MENU, PRESET = 4 };   // PRESET: the path struct holds the cue's path

static u32 bin_slot;                     // a plain image's slot (bin)
#define MAX_DISCS 5u
static u32 m3u_n, m3u_slot, m3u_ent[MAX_DISCS];  // the playlist's slot | its size << 8; entries: offset | length << 16

static int is_disc(u32 id) { return id == 101 || id == 201 || id == 301 || id == 401; }

// The pause before a launch retry: retry_wait (start.S, at 0x10 so the bench
// can shorten it) in loop turns, doubling to 4 x retry_wait.
// retry_wait: declared above cmd()

#ifdef CUE_DEBUG
#define fail(mode) fail_at(mode, __LINE__)
NOINLINE static void fail_at(int mode, u32 line) {
    IO[W_DBG] = line | oerr << 12;
#else
#define fail(mode) fail_at(mode)
NOINLINE static void fail_at(int mode) {
#endif
    bin = 0;
    setf((flags & ~(F_MOUNTED | F_VDISC | F_VTABLE)) | F_FAILED | (mode == M_LAUNCH && !again ? F_ALLC : 0));
    if (mode == M_PICK) IO[W_UPD] = 0;
}

static void cue(u32 slot, u32 size, int mode);
#ifdef CUE_CHEATS
#define NEW_GAME name_key = 0   // load_cheats() sees another game and looks again
#ifndef CUE_CHEATS_WAKE
static u32 held;
#endif
static u32 ncheat, name_key, name_sum;   // name_sum: of the picked file's name without folder and extension (docs/cheat-file.md), 0 for none
#endif

// A game JSON: APF loads its slots. One from make_pocket_instances.py has
// the track table in TABLE_SLOT; Pocket Sync's and pupdate's have only the
// cue in CUE_SLOT and its files, so the cue is read as if it had been picked.
__attribute__((minsize)) static void game_json(void) {
    // A track table is 1,600 bytes; a 0.5.2 JSON has track 2's .bin there.
    // No cue readable, none listed: left to APF. A listed one that does not
    // read is the card: tried again (cmd_failed).
    if (!cmd(K_READ, TABLE_SLOT, 0, 4) && cmd(K_READ, TABLE_SLOT, 1600, 4)) goto apf;
    if (cmd(K_READ, CUE_SLOT, 0, 4)) {
        if (again) { fail(M_LAUNCH); return; }
    apf:
        setf((flags & ~F_FAILED) | F_ALLC); return;
    }
    bin = 0; open_file = NONE;
    json = 1;
    cue(CUE_SLOT, measure(CUE_SLOT, 1, 13), M_LAUNCH);
    json = 0;
}

__attribute__((minsize)) static void mount(u32 slot) {   // launch-retry-bounded: minsize (mount-only) makes room for the bounded retry
    int mode = slot == LAUNCH_SLOT ? M_LAUNCH : M_PICK;
    pick = slot; cur = 0; m3u_n = 0;
#ifdef CUE_CHEATS
    ncheat = 0; NEW_GAME; name_sum = 0;
#endif
    if (cmd(K_READ, slot, 0, 4)) {
        // Nothing readable: APF's game JSON, which may well read so with its
        // disc in slot 101. Picked cues and images have no slot 101.
        if (mode == M_LAUNCH) { if (known(DISC_SLOT)) again = 0; game_json(); }
        else fail(mode);
        return;
    }
    u32 c0 = CHUNK[0];
    bin = 0; open_file = NONE;
    setf(flags & ~(F_MOUNTED | F_VDISC | F_VTABLE));
    if (mode == M_LAUNCH && c0 == '{') { game_json(); return; }
    if (c0 == 0) {
        // A raw sector: an ordinary disc image, found by size. Picked with
        // Load disc it goes to the stream; from the launch list it is read
        // through LAUNCH_SLOT.
        u32 n = measure(slot, 2352, 18);
        if (!n) { fail(M_LAUNCH); return; }
        if (mode == M_PICK) { setf(flags & ~F_FAILED); IO[W_UPD] = sectors_to_bytes(n); return; }
        IO[W_DISC] = sectors_to_bytes(n);
        bin = 1; bin_slot = LAUNCH_SLOT;
        setf((flags & ~F_FAILED) | F_VDISC | F_ALLC);
        return;
    }
    cue(slot, measure(slot, 1, 13), mode);
}

// Where base names its disc number ("(Disc d)" in the folder and the file
// name, at most four), and that number in cur.
SMALL NOINLINE static void find_marks(void) {
    static const char WIN_END pat[] = "(Disc ";
    nmarks = 0; cur = 0;
    for (u32 i = 0; i + 7 < 256 && base[i]; i++) {
        u32 j = 0;
        while (j < 6 && base[i + j] == (u8)pat[j]) j++;
        if (j == 6 && base[i + 7] == ')' && base[i + 6] >= '1' && base[i + 6] <= '9' && nmarks < 4) {
            if (!cur) cur = base[i + 6] - '0';
            if (base[i + 6] - '0' == cur) marks[nmarks++] = i + 6;
        }
    }
}

// Open disc k's cue (base with its number) into CUE2_SLOT; its error.
static u32 open_disc(u32 k) {
#ifdef CUE_CHEATS
    fb = '0' + k;
    base_path();
#else
    u32 i = 0;
    for (; i < 255 && base[i]; i++) PATH[i] = base[i];
    PATH[i] = 0;
    for (u32 m = 0; m < nmarks; m++) PATH[marks[m]] = '0' + k;
    fb = '0' + k;
#endif
    PATHW[64] = 0; PATHW[65] = 0;
    u32 err = opn(CUE2_SLOT);
    IO[W_CLR] = CLR_MENU;
    open_file = NONE;
    return err;
}

// The 16 LibCrypt sector addresses (BCD MM:SS:FF) behind mask bits 15..0
// (make_pocket_instances.py LIBCRYPT_MSF).
static const u32 lc_msf[16] = {0x030805, 0x030956, 0x031310, 0x031429, 0x031524, 0x031849, 0x032056, 0x032155,
                               0x032317, 0x032412, 0x032503, 0x032828, 0x033219, 0x033356, 0x033451, 0x033542};

// LibCrypt mask from the redump .sbi next to the cue (same name; path in
// the path struct up to n). 4-byte header, 14-byte entries; 0 if none.
// A game JSON's .sbi is read from its slot 99 when it has one
// (make_pocket_instances.py and the plugin put it there), loaded by APF:
// no open by path, which the Pocket refused (Ape Escape EU got no mask
// from the list). Older game JSONs still look beside the cue.
#define SBI_SLOT 99u
SMALL NOINLINE static u32 sbi_mask(u32 n) {
    u32 slot = SBI_SLOT, mask = 0;
    if (!json || cmd(K_READ, SBI_SLOT, 0, 4)) {
        if (n < 4 || PATH[n - 4] != '.') return 0;
        PATH[n - 3] = 's'; PATH[n - 2] = 'b'; PATH[n - 1] = 'i';
        u32 err = opn(FILE_SLOT);
        IO[W_CLR] = CLR_MENU;
        open_file = NONE;
        if (err) return 0;
        slot = FILE_SLOT;
    }
    u32 save_pick = pick, save_size = cue_size;
    pick = slot; cue_size = measure(slot, 1, 11);
    clen = 0;
    for (cpos = 4; cpos + 3 <= cue_size; cpos += 11) {
        int a = getb(), b = getb(), c3 = getb();
        if (c3 < 0) break;
        u32 msf = (u32)a << 16 | (u32)b << 8 | (u32)c3;
        for (u32 i = 0; i < 16; i++) if (msf == lc_msf[i]) mask |= 0x8000u >> i;
    }
    pick = save_pick; cue_size = save_size; clen = 0;
    return mask;
}

// A cue (at most 16 KiB) in slot: its folder, its text, its files. For a
// menu Disc the path struct already holds its path.
static void playlist(u32 slot, int mode);
SMALL static void cue(u32 slot, u32 size, int mode) {
    int preset = mode & PRESET;
    mode &= 3;
    pick = slot;
    if (!size || size > 0x3fff) { fail(mode); return; }
    cue_size = size;
    if (!preset && cmd(K_GETFILE, slot, 0, 0)) {
        if (!json) { fail(mode); return; }
        PATH[0] = 0;   // a game JSON's cue with no path: its .bin is in DISC_SLOT
    }
    u32 i = 0;
    dirlen = 0;
#ifdef CUE_CHEATS
    u32 h = 0, x;
    for (; i < 255 && (x = PATH[i]); i++) {
        if (!preset) { base[i] = x; if (x == '.') name_sum = h; }
        h = h * 33 + x;
        if (x == '/') { dirlen = i + 1; h = 0; }
    }
#else
    for (; i < 255 && PATH[i]; i++) {
        if (PATH[i] == '/') dirlen = i + 1;
        if (!preset) base[i] = PATH[i];
    }
#endif
    if (i == 255) { fail(mode); return; }
    if (!preset) {
        base[i] = 0;
        if (i > 4 && PATH[i - 4] == '.' && upper(PATH[i - 3]) == 'M' && PATH[i - 2] == '3' && upper(PATH[i - 1]) == 'U') {
            playlist(slot, mode);
            return;
        }
        find_marks();
        fb = '0' + cur;
    }
    PATHW[64] = 0; PATHW[65] = 0;   // openfile flags and size: open an existing file (the .sbi too)
    lcmask = IO[R_STATUS] & ST_LC ? sbi_mask(i) : 0;
#ifdef CUE_DEBUG
    IO[W_DBG + 7] = lcmask;
#endif
    if (!parse()) { fail(mode); return; }
    total = 0;
    // A game JSON whose slots 101, 102, ... hold the cue's files (pupdate,
    // Pocket Sync; 0.5.2's layout for several files, at most 19): APF has
    // loaded them, so file k is read from slot 101 + k with no path to
    // resolve (re-opening by the cue's folder failed on hardware).
    rd = DISC_SLOT;
#ifdef CUE_DIRECT
    // Once a file has no slot the mount reads by path: later probes (unlisted slots answer "slot not defined",
    // 101-119 for Rayman (Japan)'s game JSON, ~40 ms each) can only confirm it, so they stop. dmask stays 0 for the
    // rest of the mount (sizes measured as before) and is set at its end.
    // Direct only when the first probe fails (a JSON naming only the cue, as make_pocket_instances writes for many
    // files) or there is no JSON: a JSON that binds tracks to 101+ (a cold card failing a later probe) keeps 102.
    dmask = held0 = 0;
    for (u32 k = 0; k < nfiles && rd == DISC_SLOT; k++)
        if (!json || fseg[k] >> 24 >= 19 || cmd(K_READ, DISC_SLOT + (fseg[k] >> 24), 0, 4)) { rd = FILE_SLOT; dok = !k; }
#else
    for (u32 k = 0; k < nfiles; k++)
        if (!json || fseg[k] >> 24 >= 19 || cmd(K_READ, DISC_SLOT + (fseg[k] >> 24), 0, 4)) rd = FILE_SLOT;
#endif
    // A first file holding track 1's pregap (INDEX 01 past its start, as
    // some rippers write): the disc starts at INDEX 01.
    lead = ti1[0] & 0xfffff;
    u32 psize = 0;
    // The boot mount of a game JSON takes the files' sizes from its track
    // sizes when they name this cue and its FILE count, and the last file,
    // opened and probed as before, agrees (files are opened when read).
    u32 tsz = 0;
    if (json && boot_sizes && rd == FILE_SLOT && tsz_word(0) == TSZ_MAGIC && tsz_word(1) == cue_size && tsz_word(2) == nphys) {
        u32 k = nfiles - 1;
        while (k && (fseg[k] & 0xffffff)) k--;   // the last file's first segment
        tsz = !open(k) && measure(FILE_SLOT, 2352, 18) == tsz_word(2 + nphys);
    }
    for (u32 k = 0; k < nfiles; k++) {
        u32 b = fseg[k] & 0xffffff, n;
        if (!b && !(tsz && (psize = tsz_word(3 + (fseg[k] >> 24))))) {   // a file's first segment: its size
            if (rd == FILE_SLOT && open(k)) { fail(mode); return; }
            // Most later track files are under 2^14 sectors: 14 reads, not 19 (a
            // read is an APF round trip of some 40 ms; Tomb Raider II's 61
            // files 1,159 -> 873 reads). All ones: the file may be longer.
            u32 s = rd == FILE_SLOT ? rd : rd + (fseg[k] >> 24);
            psize = measure(s, 2352, k ? 13 : 18);
            if (psize == 0x3fff) psize = measure(s, 2352, 18);
        }
        // up to the next segment of the same file, else its end
        n = k + 1 < nfiles && fseg[k + 1] >> 24 == fseg[k] >> 24 ? fseg[k + 1] & 0xffffff : psize;
        n = n > b ? n - b : 0;
        if (!k) n = n > lead ? n - lead : 0;
        total += fname[k] >> 24;   // PREGAP
        if (!n || total + n > 524138) { fail(mode); return; }   // 19-bit LBAs with the pregap
        fsec[k] = total;
        total += n;
    }
    fsec[nfiles] = total;
    // Files back to back; a track starts at INDEX 00 (else 01); track 1 is
    // data at 00:00:00, later tracks follow in order inside the disc. A later
    // track may be data too (Breath of Fire IV's track 2 is MODE2/2352): the
    // table's audio bit is the track's own, as MiSTer's host gives it.
    u32 prev = 0;
    for (u32 r = 0; r < ntracks; r++) {
        u32 f = tstart[r] >> 24, s = tstart[r] & 0xfffff, x = ti1[r] & 0xfffff, a = ti1[r] >> 31;
        if (!s) s = fsec[f] - (fname[f] >> 24);   // a PREGAP starts the track
        else s += fsec[f];
        if (!f) { s = s > lead ? s - lead : 0; x = x > lead ? x - lead : 0; }
        x += fsec[f];
        // An audio track after the first whose gap before INDEX 01 is under
        // 150 sectors (no INDEX 00: ISOBuster's merged cues, per-track files
        // with the gap at the end of the previous file or dropped; or a short
        // INDEX 00): it starts 150 sectors before INDEX 01 when that is after
        // the previous track's INDEX 01. cd_top counts a track's first 150
        // sectors as index 00 and Play(track) starts after them, so a shorter
        // gap would skip the start of the song (Tomb Raider waits for ever).
        if (a && r && x - s < 150 && x > prev + 150) s = x - 150;
        if (r == 0 ? (a || s || x) : s <= prev) { fail(mode); return; }
        if (s > x || x >= total) { fail(mode); return; }
        tstart[r] = s; ti1[r] = x | a << 31; prev = x;
    }
    u32 bytes = sectors_to_bytes(total);
    IO[W_DISC] = bytes;
#ifdef CUE_DIRECT
    if ((dmask = rd == FILE_SLOT && dok)) open_file = NONE;   // the size pass left file 0 in FILE_SLOT: read it from 102 now
#endif
    setf((flags & ~F_FAILED) | F_MOUNTED | F_VDISC | F_VTABLE | (mode == M_LAUNCH ? F_ALLC : 0));
    if (mode == M_PICK) IO[W_UPD] = bytes;
}

// Open playlist entry k (1-5) into CUE2_SLOT: the playlist's folder
// (base up to dirlen) and the entry, or the entry alone if it starts with
// '/'. Its error. The entry is read with getb(), which never reads past the
// playlist's end (a last line without a newline: APF fails such reads).
static u32 m3u_dir;
SMALL NOINLINE static u32 open_entry(u32 k) {
    u32 off = m3u_ent[k - 1] & 0xffff, len = m3u_ent[k - 1] >> 16, d = 0, err;
    pick = m3u_slot & 0xff; cue_size = m3u_slot >> 8; clen = 0; cpos = off;
    if (getb() != '/') d = m3u_dir;
    cpos = off;
    fb = 0;
    if (d + len > 255) return 1;
    for (u32 i = 0; i < d; i++) PATH[i] = base[i];
    for (u32 i = 0; i < len; i++) { int x = getb(); PATH[d + i] = x == '\\' ? '/' : x; }
    PATH[d + len] = 0;
    PATHW[64] = 0; PATHW[65] = 0;
    err = opn(CUE2_SLOT);
    IO[W_CLR] = CLR_MENU;
    open_file = NONE;
    return err;
}

// Mount the playlist entry open in CUE2_SLOT: a cue, or a plain image read
// through CUE2_SLOT.
SMALL static void mount_entry(int mode) {
    if (cmd(K_READ, CUE2_SLOT, 0, 4)) { fail(mode); return; }
    if (CHUNK[0] == 0) {
        u32 n = probe(CUE2_SLOT, 2352, 18), bytes = sectors_to_bytes(n);
        if (!n) { fail(mode); return; }
        bin = 1; bin_slot = CUE2_SLOT;
        IO[W_DISC] = bytes;
        setf((flags & ~(F_FAILED | F_MOUNTED | F_VTABLE)) | F_VDISC | (mode == M_LAUNCH ? F_ALLC : 0));
        if (mode == M_PICK) IO[W_UPD] = bytes;
        return;
    }
    bin = 0;
    cue(CUE2_SLOT, probe(CUE2_SLOT, 1, 13), mode | PRESET);
}

// Open and mount playlist entry k.
static void entry(u32 k, int mode) {
    if (open_entry(k)) { fail(mode); return; }
    mount_entry(mode);
}

// A playlist in slot (base holds its path): up to five entries, then the
// first one.
SMALL static void playlist(u32 slot, int mode) {
    m3u_slot = slot | cue_size << 8; m3u_dir = dirlen; m3u_n = 0; nmarks = 0;
    cbase = clen = cpos = 0;
    c = getb();
    while (c >= 0 && m3u_n < MAX_DISCS) {
        while (c >= 0 && (eol(c) || space(c))) adv();
        if (c < 0) break;
        u32 off = cpos - 1, len = 0, keep = 0;
        int comment = c == '#';
        while (!eol(c)) { len++; if (!space(c)) keep = len; adv(); }
        if (!comment && keep < 256) m3u_ent[m3u_n++] = off | keep << 16;
    }
    if (c == -2 || !m3u_n) { fail(mode); return; }
    cur = 1;
    entry(1, mode);
}

// The menu asks for Disc k (1-5): load that sibling of the current cue or
// that playlist entry, if the game has it (a disc that fails to mount
// brings the current one back). The menu Disc is recorded either way.
SMALL static void menu_load(u32 k) {
    if (m3u_n) {
        // An entry that does not open (a disc the folder lacks) leaves the
        // current disc: the current entry is mounted again, which puts back
        // what open_entry() changed (pick and cue_size name the playlist, the
        // path, the cue in CUE2_SLOT; audit-059 #14), as after a failed mount.
        if (k > m3u_n || k == cur) return;
        if (open_entry(k)) { entry(cur, M_MENU); return; }
        mount_entry(M_MENU);
        if (flags & F_FAILED) { k = cur; entry(k, M_MENU); }
        cur = k;
        return;
    }
    if (!cur || k == cur || !(flags & F_MOUNTED)) return;
    // A sibling cue that does not open or does not mount: the current one
    // again (the path's disc marks, fb, pick and CUE2_SLOT name the current
    // disc once more; audit-059 #14).
    u32 e = open_disc(k);
    if (!e) cue(CUE2_SLOT, probe(CUE2_SLOT, 1, 13), M_MENU | PRESET);
    if (e || !(flags & F_MOUNTED)) {
        k = cur;
        if (!open_disc(k)) cue(CUE2_SLOT, probe(CUE2_SLOT, 1, 13), M_MENU | PRESET);
    }
    cur = k;
    for (u32 m = 0; m < nmarks; m++) base[marks[m]] = '0' + k;
}

// menu_load(), then F_FAILED (psx_cue_mount mount_failed) tells whether the
// disc in the drive is not the one asked for: a disc the game lacks or that
// failed to mount keeps the current one while the menu Disc is recorded, so
// mount_failed with cue_mounted (or the plain image) means "Disc k was not
// loaded". A game without "(Disc n)" names or a playlist is disc 1.
SMALL static void menu_disc(u32 k) {
    menu_load(k);
    if (!(flags & (F_MOUNTED | F_VDISC))) return;   // nothing mounted: fail() already set it
    setf((cur ? cur : 1) == k ? flags & ~F_FAILED : flags | F_FAILED);
}

// ---------------- the stream's reads ----------------
// A disc sector read that APF answers with an error is not finished: the
// stream's request stays up and the main loop serves it again, after a pause
// of retry_wait / 4 loop turns (0.1 s), with the track file opened again (a
// Memory written to the card can leave the open file's handle failing every
// read). After card writes APF's reads and
// opens can fail (a Memory being written), and an error handed to the stream
// reaches the game as a sector of filler. The error is passed on only for a
// read past the disc, or for a read that still fails once a pick or a menu
// Disc has been loaded (the disc changed; drive-state.md). A waiting pick is
// taken while a read is outstanding; that read is not answered with filler.
// cd-fetch-err (R-Type Delta #30): a sector read APF keeps failing (after a card write it can
// fail every time) is asked SERVE_TRIES times, about 1 s, and then given up with its error. The
// stream answers it with no sector (K_ERR); cd_top's fetch-error path ends the read like a drive
// that gave up (INT5), and the game's next read asks again. Without the bound the request stayed
// up for ever: the drive kept reading, every Pause got INT5, and a save state never found quiet.
#define SERVE_TRIES 10u
static u32 fails;
static void serve(u32 final) {
    u32 il = IO[R_STATUS], id = il >> 10 & 0x1ff, len = il >> 19 & 0xfff, off = IO[R_UOFF] & 0x7fffffffu, err = 0;
#ifdef CUE_GENTABLE
    // cd-stream-gentable (the release's one-file stream, release062 area061_cd_stream_gentable.py): outside a cue its
    // track table request carries the disc's end LBA (offset = end x 2,352) and asks for the slot's 1,600-byte file
    // (length 1,600) or, with none, the generated single-track table (1,604: the words the stream used to generate,
    // table_word with one data track). A file that still fails at the end is generated too.
    u32 tab = 0, end = 0;
    if (is_disc(id - 1)) {
        if (flags & F_MOUNTED) tab = 1;
        else {
            end = __udivsi3(off, 2352);
            if (len != 1604) err = cmd(K_READ | K_USEU, id, 0, 1600);
        }
    } else
#else
    if ((flags & F_MOUNTED) && is_disc(id - 1)) {
        for (u32 w = 0; w < 400; w++) INJ[w] = table_word(w);
    } else
#endif
    if ((flags & F_MOUNTED) && is_disc(id)) {
        u32 k = 0;
        while (k + 1 < nfiles && off >= sectors_to_bytes(fsec[k + 1] - (fname[k + 1] >> 24))) k++;
        if (off < sectors_to_bytes(fsec[k])) {
            for (u32 w = 0; w < len >> 2; w++) INJ[w] = 0;   // a PREGAP: silence
        } else if (off >= sectors_to_bytes(total)) {
            len = 0; err = 2;                                // past the disc: no file to ask
        } else {
            if (open_file != k) err = open(k);
#ifdef CUE_DIRECT
            if (!err) err = cmd(K_READ | K_USEU, RSLOT(k),
                                off - sectors_to_bytes(fsec[k] - (k ? 0 : lead) - (fseg[k] & 0xffffff)), len);
#else
            if (!err) err = cmd(K_READ | K_USEU, rd == FILE_SLOT ? rd : rd + (fseg[k] >> 24),
                                off - sectors_to_bytes(fsec[k] - (k ? 0 : lead) - (fseg[k] & 0xffffff)), len);
#endif
        }
    } else {
        err = cmd(K_READ | K_USEU, bin && is_disc(id) ? bin_slot : id, off, len);
    }
    if (err && !final && ++fails < SERVE_TRIES) {   // cd-fetch-err: bounded (a past-the-disc read too: the stream never sends one)
        open_file = NONE;                                // card writes can leave the handle stale: open again
#ifdef CUE_DIRECT
        held0 = 0;
#endif
        for (u32 n = retry_wait >> 2; n; n--) __asm__ volatile("");
        return;
    }
#ifdef CUE_GENTABLE
    if (end && (err || len == 1604)) {   // table_word's words for one data track ending at end; no cue state touched
        for (u32 w = 0; w < 400; w++) INJ[w] = w == 0 ? 0x101 : w == 1 ? end : w == 2 ? msf(end) : w == 5 ? end - 1 : w == 6 ? 2 : 0;
        err = 0;
    } else if (tab) for (u32 w = 0; w < 400; w++) INJ[w] = table_word(w);
#endif
#ifdef CUE_AUDIO_SILENCE
    // cd-fetch-split (release062 area061_cd_fetch_split.py): a CD-DA sector the Pocket cannot serve plays as silence,
    // as a drive's error concealment does; Play goes on instead of ending in INT5 (cd-fetch-err stays for data).
    if (err && (flags & F_MOUNTED) && is_disc(id) && off < sectors_to_bytes(total)) {
        u32 a = 0;
        for (u32 r = 0; r < ntracks; r++) if (off >= sectors_to_bytes(tstart[r])) a = ti1[r] >> 31;
        if (a) { for (u32 w = 0; w < len >> 2; w++) INJ[w] = 0; err = 0; }
    }
#endif
    fails = 0;                                           // the request stays the same until W_DONE
    IO[W_DONE] = err;
}

static u32 menu_now(void) { return (IO[R_STATUS] >> 8 & 3) | (IO[R_UOFF] >> 29 & 4); }

// ---------------- cheats ----------------
// GameShark codes: type << 24 | address, and the value.
#define CHT_SLOT 98u
#ifdef CUE_CHEATS
#define MAXC 30u    // fills the path struct's unused bytes 0x2108-0x21BF (link_cheats.ld)
#define CHT_RAM __attribute__((section(".hole")))
#else
#define MAXC 32u
#define CHT_RAM BIG
#endif
static u32 ch_a[MAXC] CHT_RAM;
static unsigned short ch_v[MAXC] CHT_RAM;
#ifndef CUE_CHEATS
static u32 ncheat;
#endif
static u32 vbl_seen;
#ifdef CUE_CHEATS
#define CHT_TRIES 8u
#endif

// Codes from the text in CHT_SLOT: an 8-digit hex word followed by a 4-digit
// one ("80012345 0063", libretro's "80012345+0063"); lines starting with #
// or ; are comments. A libretro .cht keeps a cheat's codes only when its
// "cheatN_enable = true" line follows them (a line naming "enable" without
// "true" drops the codes since the previous such line); a plain list has no
// such lines and keeps every code.
#ifdef CUE_CHEATS
// CUE_CHEATS (release062 area061_cheats.py): the codes come from one binary file with a fixed path, written by the
// cheat manager (docs/cheat-file-format.md). No data slot of its own (all 32 are taken): it is opened into the track
// sizes' slot, which only a boot mount's size pass reads. Looked for once the Cheats setting is on and the BIOS has the
// game's boot name in RAM; the stream's reads go in between.
#undef CHT_SLOT
#define CHT_SLOT 97u
#define CHUNKW ((volatile u32 *)CHUNK)
#define R_NAME 3u             // 0x0C
#define BOOT_NAME 0xB8B0u   // "cdrom:\SLUS_005.94;1", the kernel's copy (the save states' game check reads it too)
static u32 looked;
static const char WIN_END cheats_path[] = "/Assets/cheats/common/PlayStation.bin";
#ifndef CUE_NO_EXTRAS
static const char WIN_END extras_path[] = "/Assets/playstation/common/playstation_settings.txt";
#endif
SMALL NOINLINE static u32 open_cht(const char *p, u32 *tries) {   // the card's errors 5 and 7: asked again a frame later   // open() needs the path struct's folder again afterwards
    u8 keep[52]; u32 i = 0;
    do { keep[i] = PATH[i]; PATH[i] = p[i]; } while (p[i++]);
    PATHW[64] = 0; PATHW[65] = 0;
    u32 e = opn(CHT_SLOT);
    IO[W_CLR] = CLR_MENU;
    while (i--) PATH[i] = keep[i];
    *tries = (e == 5 || e == ERR_ABORTED) ? *tries - 1 : 0;
    return e;
}
// The extras' settings (scripts/extras_settings.py, step area061_extras_file.py): read once a launch, also after a
// wake, at the first frame after the mount. No file: the settings word stays 0, everything off. Not with CUE_NO_EXTRAS
// (step area061_cheats_only.py).
#ifndef CUE_NO_EXTRAS
#include "extras_table.h"
#define W_EXTRAS 24u   // 0x80000060
static u32 extras_left;
#endif
// A sum of letters, small ones as capitals: a settings line's, and the running game's name below.
NOINLINE static u32 add(u32 h, u32 x) { return h + ((h << 5 | h >> 27) ^ (x & 64 ? x & ~32u : x)); }
#ifndef CUE_NO_EXTRAS
SMALL NOINLINE static void load_extras(void) {
    if (open_cht(extras_path, &extras_left)) return;
    u32 save_pick = pick, save_size = cue_size, h = 0, set = 0; int x;
    pick = CHT_SLOT; cue_size = measure(CHT_SLOT, 1, 11); clen = 0; cpos = 0;
    do {
        x = getb();
        if (x == '#' || x == ';') while (!eol(x = getb())) ;
        if (eol(x)) {
            for (const u32 *p = extras; p < extras + sizeof extras / 4; p++) {
                u32 w = *p, b = w >> 5 & 31;
                if (!((w >> 10 ^ h) << 10)) set = (set & ~(((2u << (w & 3)) - 1) << b)) | (w >> 2 & 7) << b;
            }
            h = 0;
        } else if (x > ' ' && x < 0x7f) h = add(h, x);
    } while (x >= 0);
    pick = save_pick; cue_size = save_size; clen = 0;
    if (x == -1) IO[W_EXTRAS] = set;   // -2: a read failed
}
#endif
NOINLINE static u32 ram(u32 a, u32 rnw, u32 byte, u32 v);
NOINLINE static u32 peek(u32 a, u32 byte) { return ram(a, 1, byte, 0); }
NOINLINE static u32 cht_read(u32 off, u32 len) {   // the game may already read the disc
    if (IO[R_STATUS] & ST_U) serve(0);
    clen = 0;
    return cmd(K_READ, CHT_SLOT, off, len);
}
// Which game runs: a sum of the boot name the kernel keeps in RAM ("cdrom:\\SLUS_005.94;1"), from the last ':' or '\\'
// to the ';', small letters as capitals. The core makes it as the BIOS writes the name (R_NAME, area061_cheats.py), so
// the game's RAM is not read for it. A wake or a loaded Memory brings the name without the BIOS: then it is read, once,
// and goes into the same sum; not without a cheat file (error 3), so that such a card never costs the game a clock.
SMALL NOINLINE static void load_cheats(void) {
    u32 h = IO[R_NAME], t = 1, g, n, sum;
#ifdef CUE_CHEATS_WAKE   // step area061_cheats_wake.py: a sum of 1 = a load (a wake too) put a name back with words; asked once
    if (h == 1 && name_key != 1 && (ncheat || open_cht(cheats_path, &t) != 3)) {
#else
    if (held && (ncheat || (!h && open_cht(cheats_path, &t) != 3))) {
#endif
        for (t = BOOT_NAME; t < BOOT_NAME + 32; t++) peek(t, 1); h = IO[R_NAME]; }
#ifndef CUE_CHEATS_WAKE
    held = 0;
#endif
    if (h != name_key) { name_key = h; looked = CHT_TRIES; ncheat = 0; }
    if (!h || !looked) return;   // no name: the BIOS has not started the game yet
    if (open_cht(cheats_path, &looked) || cht_read(0, 32) || CHUNKW[0] != 0x31544843 || CHUNKW[1] != 0x315350) return;   // "CHT1", "PS1"
    for (t = CHUNKW[2], g = CHUNKW[3];; t += 32) {
        if (!g-- || cht_read(t, 32)) return;
        for (sum = n = 0; n < 11; n++) sum = add(sum, CHUNK[n]);
        n = CHUNKW[3];
        if (n ? n == name_sum : sum == h) break;   // for one name of the file the game was started with, or for its code
    }
    t = CHUNKW[4]; g = CHUNKW[5]; sum = CHUNKW[6];
    for (n = 0; g; g--, t += 8) {
        if (cht_read(t, 8)) return;
        u32 a = CHUNKW[0], v = CHUNKW[1];
        sum -= a + v;
        if (n < MAXC) { ch_a[n] = a; ch_v[n++] = v; }
    }
    if (!sum) ncheat = n;   // else a file not written to its end
}
#else
static int hexval(int x) { x = upper(x); return digit(x) ? x - '0' : x >= 'A' && x <= 'F' ? x - 'A' + 10 : -1; }
NOINLINE static void load_cheats(void) {
    ncheat = 0;
    if (cmd(K_READ, CHT_SLOT, 0, 4)) return;
    pick = CHT_SLOT; cue_size = measure(CHT_SLOT, 1, 14);
    cbase = clen = cpos = 0;
    u32 run = 0, val = 0, a8 = 0, have = 0, last4 = 0, en = 0, mark = 0;
    int line = 1;
    for (;;) {
        if (IO[R_STATUS] & ST_U) serve(0);   // the game may already read the disc
        int x = getb(), h = x < 0 ? -1 : hexval(x);
        if (line && (x == '#' || x == ';')) { while (x >= 0 && !eol(x)) x = getb(); }
        line = eol(x);
        last4 = last4 << 8 | (x | 0x20);
        if (last4 == 0x61626c65) en |= 1;        // "able"
        if (last4 == 0x74727565) en |= 2;        // "true"
        if (line) { if (en & 1) { if (!(en & 2)) ncheat = mark; mark = ncheat; } en = 0; }
        if (h >= 0) { val = val << 4 | h; run++; continue; }
        if (run == 8) { a8 = val; have = 1; }
        else if (run == 4 && have && ncheat < MAXC) { ch_a[ncheat] = a8; ch_v[ncheat++] = val; have = 0; }
        else if (run) have = 0;
        run = val = 0;
        if (x < 0) break;
    }
}
#endif

#if defined(CUE_CHEATS) || !defined(CUE_GENTABLE) && !defined(CUE_NO_CHEATS)   // CUE_GENTABLE / CUE_NO_CHEATS builds are for psx_cue_mount
                                                         // CHEATS=0: R_CHEAT's CH_ON reads 0, nothing applies codes
// One main RAM access (byte, else halfword); a read's value.
NOINLINE static u32 ram(u32 a, u32 rnw, u32 byte, u32 v) {
    IO[W_IDLEN] = (a & 0x1ff) | ((a >> 9 & 0xfff) | rnw << 12) << 16;
    IO[W_OFF] = (v & 0xffff) | byte << 16;
    IO[W_CLR] = CLR_CHEAT;
    u32 q;
    while ((q = IO[R_CHEAT]) & CH_BUSY) ;
    q &= 0xffff;
    return byte ? q >> ((a & 1) << 3) & 0xff : q;
}

// One frame of codes: writes (80 16-bit, 30 8-bit), increments (10, 11
// 16-bit; 20, 21 8-bit), conditions on the next code (D0-D3 16-bit, E0-E3
// 8-bit: equal, not equal, less, greater) and the serial 50 code. Others
// are ignored. The stream's reads go first.
#ifdef CUE_CHEATS
SMALL NOINLINE static void apply_cheats(void) {   // the same codes in less room: bit 5 of the type is set for the byte codes
    for (u32 i = 0; i < ncheat; i++) {
        if (IO[R_STATUS] & ST_U) serve(0);
#ifdef CUE_CHEATS_WAKE
        if (!(IO[R_CHEAT] & CH_ON)) return;   // off while the save routine runs: a load is putting the game's RAM back
#else
        if (IO[R_CHEAT] & CH_HOLD) return;   // a Memory is being saved or loaded
#endif
        u32 a = ch_a[i], v = ch_v[i], op = a >> 28, k = a >> 24 & 15, byte = a >> 29 & 1, n = 1, step = 0, w = v, x;
        if (op == 5) {
            if (k || i + 1 >= ncheat) continue;
            n = a >> 8 & 0xff; step = a & 0xff; a = ch_a[++i]; w = ch_v[i]; byte = a >> 29 & 1; op = 8;
        } else if (op == 13 || op == 14) {
            if (k > 3) continue;
            if (byte) v &= 0xff;
            x = peek(a, byte);
            if ((k & 2 ? k & 1 ? x > v : x < v : (x == v) ^ k) == 0) i++;
            continue;
        } else if (op == 1 || op == 2) {
            if (k > 1) continue;
            x = peek(a, byte); w = k ? x - v : x + v;
        } else if (k || (op != 3 && op != 8)) continue;
        for (; n; n--, a += step, w += v) ram(a, 0, byte, w);
    }
}
#else
NOINLINE static void apply_cheats(void) {
    for (u32 i = 0; i < ncheat; i++) {
        if (IO[R_STATUS] & ST_U) serve(0);
        u32 a = ch_a[i], t = a >> 24, v = ch_v[i], byte = 0;
        a &= 0x1fffff;
        switch (t) {
        case 0x30: byte = 1; /* fall through */
        case 0x80: ram(a, 0, byte, v); break;
        case 0x20: case 0x21: byte = 1; /* fall through */
        case 0x10: case 0x11: {
            u32 x = ram(a, 1, byte, 0);
            ram(a, 0, byte, t & 1 ? x - v : x + v);
            break;
        }
        case 0xE0: case 0xE1: case 0xE2: case 0xE3: byte = 1; v &= 0xff; /* fall through */
        case 0xD0: case 0xD1: case 0xD2: case 0xD3: {
            u32 x = ram(a, 1, byte, 0), k = t & 3;
            if (!(k == 0 ? x == v : k == 1 ? x != v : k == 2 ? x < v : x > v)) i++;
            break;
        }
        case 0x50: {
            if (i + 1 >= ncheat) break;
            u32 n = a >> 8 & 0xff, step = a & 0xff, b = ch_a[++i], w = ch_v[i];
            byte = b >> 24 == 0x30;
            b &= 0x1fffff;
            for (u32 k = 0; k < n; k++, b += step, w += v) ram(b, 0, byte, w);
            break;
        }
        }
    }
}
#endif
#endif

SMALL void main(void) {
    nfiles = ntracks = total = dirlen = cue_size = bin = cur = ncheat = 0;
    cbase = clen = cpos = 0;
    open_file = NONE; pick = DISC_SLOT;
#ifdef CUE_CHEATS
    NEW_GAME;
#ifndef CUE_NO_EXTRAS
    extras_left = 0;
#endif
#endif
    setf(F_IDLE | F_ACCEPT);
    for (;;) {
        u32 s = IO[R_STATUS];
        if ((s & ST_U) && !(s & (ST_BOOT | ST_UPD | ST_MENU))) { serve(0); continue; }
        if (!(s & (ST_BOOT | ST_UPD | ST_MENU))) {
#ifdef CUE_CHEATS
            u32 cs = IO[R_CHEAT], v = cs >> 30 & 1;
            if (v != vbl_seen) {   // once a frame
                vbl_seen = v;
#ifndef CUE_CHEATS_WAKE
                if (cs & CH_HOLD) held = 1;
                else
#endif
                if (flags & (F_MOUNTED | F_ALLC)) {
#ifndef CUE_NO_EXTRAS
                    if (extras_left) load_extras();
#endif
                    if (cs & CH_ON) { load_cheats(); apply_cheats(); }
                }
            }
#else
            if (ncheat) {
                u32 cs = IO[R_CHEAT], v = cs >> 30 & 1;
#if !defined(CUE_GENTABLE) && !defined(CUE_NO_CHEATS)
                if (v != vbl_seen) { vbl_seen = v; if (cs & CH_ON) apply_cheats(); }
#else
                if (v != vbl_seen) { vbl_seen = v; }
#endif
            }
#endif
            continue;
        }
        // A pick or a menu Disc: stop the stream's reads. A read already
        // waiting is answered after the mount (serve(1) below).
        setf(flags & ~(F_IDLE | F_ACCEPT));
        u32 m = menu_now();
        if (s & ST_BOOT) {
            // A cold first launch (after a restart, a core switch or card
            // writes) can fail reads and opens: tried until APF gives an answer.
            IO[W_CLR] = ST_BOOT | CLR_MENU;
            setf(flags & ~F_FAILED);
            boot_sizes = 1;
            for (u32 w = retry_wait, t = CARD_TRIES;;) {
                again = 0;
                mount(LAUNCH_SLOT);
                if (!again || !(flags & F_FAILED)) break;
                if (!--t) { setf(flags | F_ALLC); break; }   // launch-retry-bounded: give up, boot with no disc
                for (u32 n = w; n; n--) __asm__ volatile("");
                if (w >> 2 < retry_wait) w <<= 1;
            }
        }
#ifdef CUE_CHEATS
        else if (s & ST_UPD) { IO[W_CLR] = ST_UPD | CLR_MENU; mount(DISC_SLOT); }
#else
        else if (s & ST_UPD) { IO[W_CLR] = ST_UPD | CLR_MENU; ncheat = 0; mount(DISC_SLOT); }
#endif
        else menu_disc(m + 1);
        setf((flags & ~F_DISC) | m << 8 | F_IDLE | (flags & F_MOUNTED ? 0 : F_ACCEPT));
        // The launched game's cheat list, read while the stream may run.
#ifdef CUE_CHEATS
#ifndef CUE_NO_EXTRAS
        if (s & ST_BOOT) extras_left = CHT_TRIES;
#endif
#else
        if (s & ST_BOOT) load_cheats();
#endif
        boot_sizes = 0;
        IO[W_CLR] = CLR_DISC | cur;   // the disc in the drive (0: unknown, disc 1) for the save device's DISC (audit-059 #17)
        if (IO[R_STATUS] & ST_U) serve(!(s & ST_MENU) || !(flags & F_FAILED));   // a read still failing ends with its error, unless a menu Disc kept the old disc
    }
}
