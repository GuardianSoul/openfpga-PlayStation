# PlayStation core for Analogue Pocket

<p align="center">
  <img src="support/pocket-art/playstation-banner.png" alt="PlayStation">
</p>

An FPGA core that runs original PlayStation games on the Analogue Pocket,
built on the MiSTer PSX core. Since 0.6.0 its timing is measured against a
real PlayStation (a PAL SCPH-5502); see [TIMING.md](TIMING.md).

[![Support me on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/guardiansoul7)

> The [game list](https://guardiansoul.github.io/openfpga-PlayStation/compatibility.html)
> shows how each game runs on the Pocket. Vote for the games you play, and report any problem you find.

## Features

- **Games:** `.cue`/`.bin` images, multi-disc games and LibCrypt discs; `.chd` through the plugin
- **Controls:** DualShock with both sticks, remappable L1/L2/L3 and R1/R2/R3, and Select shortcuts
- **Save states and Sleep**
- **Memory card per game**, kept on the SD card
- **Picture options:** 4:3 or full screen, widescreen hack (16:9) for the Dock, overscan cropping, dithering on or off, screen filters
- **Deinterlacing** for 480i menus and movies: Motion Adaptive, Bob or Weave
- **[Fast forward](#fast-forward)** (a hack: limited, and can break games): toggle or hold
- **[Turbo Mode](#turbo-mode)** for games that slow down on a real PlayStation
- **[Cheats](#cheats)** with the [Cheat Manager](https://github.com/GuardianSoul/openfpga-CheatManager) core
- **Fast start** or skip PlayStation logo
- **8 MB RAM mode** for fan translations and homebrew that need it
- **Dock:** two players on your TV
- **[Analogizer](#analogizer):** a TV or monitor, real memory cards and real PlayStation controllers: digital pad, DualShock, NeGcon, wheel, mouse, GunCon, Justifier and Multitap
- **Game files plugin** for [pupdate, Pocket Sync](https://github.com/GuardianSoul/openfpga-PlayStation-plugin) and [desktop browsers](https://guardiansoul.github.io/openfpga-PlayStation/)
- **[Timing](TIMING.md)** measured against a real PlayStation, including how the CD drive moves

## Setup

You need an Analogue Pocket with the latest firmware, a PlayStation BIOS
dumped from your own console, and your own game discs as `.cue`/`.bin`
images. The BIOS and games are not included and cannot be shared.

### Disc formats

Use `.cue` and `.bin` files: one `.bin` per track or one `.bin` for the
whole disc, as ImgBurn makes them from your own discs. `.chd` files work too: the plugin (step 4) turns them into
`.cue` and `.bin` for you. The core can't play `.chd` files directly
because they are compressed. Unpacking them while the game runs needs
either a separate processor, which the Pocket doesn't have, or room on the
Pocket's chip, which the PlayStation core already fills. Other formats,
such as `.pbp` or `.ecm`, and zipped games don't work; turn them into
`.cue` and `.bin` first.

### First time

1. **Core:** download the latest `GuardianSoul.PlayStation_<version>_<date>.zip`
   from [Releases](../../releases), unzip it and copy its contents to the
   root of the SD card, merging with the folders already there. To update,
   do the same with the new zip; saves and settings stay.
2. **BIOS:** copy it to `Assets/playstation/common/`, for example as
   `scph5501.bin` (USA), `scph5500.bin` (Japan) or `scph5502.bin` (Europe).
   Other usual names work too: `scph1001`, `scph7001`, `scph7501`,
   `scph9001`, `scph101`, `scph7000`, `scph3500`, `scph100`, `scph7002`,
   `scph1002`, `scph7502`, `scph9002` or `scph102` (each with `.bin`). Any
   BIOS plays discs from every region; with several on the card, the core
   uses the one that matches the game's region. A missing or damaged BIOS
   shows a one-line message, such as `Missing BIOS scph5501.bin`.
3. **Games:** give each disc its own folder in `Assets/playstation/common/`,
   for example `Assets/playstation/common/Tekken 3 (USA)/`, holding its
   `.cue` and all its `.bin` files with their names unchanged. Do this for
   every disc of a multi-disc game too. A disc with only a `.bin` and no
   `.cue` is fine: the plugin makes the `.cue`.

   **LibCrypt discs:** some European discs (for example Ape Escape, Spyro:
   Year of the Dragon and Crash Team Racing) are copy protected and also
   need the `.sbi` file for your disc, from
   [PSXDataCenter](https://psxdatacenter.com/sbifiles.html). Rename it like
   the `.cue` (for example `Ape Escape (Europe).sbi`) and put it in the same
   folder **before** step 4. Without it the game can freeze.
4. **Game files (the way to play):** with the SD card in your computer,
   generate one game file (`.json`) per game with the
   [PlayStation game files plugin](https://github.com/GuardianSoul/openfpga-PlayStation-plugin).
   It gives every game CD music, disc swapping and one shared memory card
   for multi-disc games.
   - [pupdate](https://github.com/mattpannella/pupdate): the first time,
     *Pocket Extras → Plugins → Install from GitHub…* and enter
     `GuardianSoul/openfpga-PlayStation-plugin`. Then open *PlayStation game
     files* from *Pocket Extras → Plugins* and choose *Generate game files*.
   - [Pocket Sync](https://github.com/neil-morrison44/pocket-sync): the
     first time, *Plugins → Add Plugin*, paste
     `https://github.com/GuardianSoul/openfpga-PlayStation-plugin` and press
     *Verify & install plugin*. Then press the play button next to it on the
     *Plugins* page and choose *Generate game files*.

   The plugin tells you what is wrong and what to do when:
   - the card has another developer's PlayStation core instead of this
     one (the plugin only makes game files for GuardianSoul.PlayStation);
   - the games are in another folder, such as `Assets/psx/common/`;
   - a disc can't be used: a file the `.cue` names is missing or renamed,
     the image isn't a raw CD image (such as an `.iso`), the `.cue` is
     damaged, or a multi-disc game is missing a disc;
   - the BIOS is missing, has the wrong name, size or content, or sits in
     the wrong folder. Every run ends with this BIOS check, and *Check the
     BIOS* runs it on its own.
5. **Play:** put the card back in the Pocket, open **openFPGA →
   PlayStation** and pick the game.

No pupdate or Pocket Sync? The [SD card helper](https://guardiansoul.github.io/openfpga-PlayStation/)
web page generates the same game files from Chrome or Edge on a computer; nothing is
uploaded, but it can't read `.chd` images. Or run
[make_pocket_instances.py](scripts/make_pocket_instances.py) with
[Python 3](https://www.python.org/downloads/):
`python3 make_pocket_instances.py <SD card> --core PlayStation` (add `--convert`
to extract `.chd` images with `chdman` from [MAME](https://www.mamedev.org/)).

### Adding games later

1. Copy the new disc folders into `Assets/playstation/common/`, as in step 3,
   with the `.sbi` for any LibCrypt disc.
2. Generate game files again with the plugin (or the SD card helper). It adds the
   new games and leaves your saves alone. If you add an `.sbi` to a game
   that already has a game file, generate again too, so the game file picks
   it up.
3. Pick the new game in **openFPGA → PlayStation**.

Always make game files with the plugin. Pocket Sync's own *Games →
Instance JSON* button and pupdate's core updates also write game files, but
only one per disc, so multi-disc games lose Swap Discs and get a memory
card per disc. After updating cores with pupdate, generate game files with
the plugin again.

### Without game files (fallback)

Always generate game files when you can. Starting a disc directly is only a
fallback for a disc that has no game file yet, for example because you
copied it to the card without generating game files: in the game list press
Back to reach `Assets/playstation/common/`, open the disc's folder and pick
its `.cue`. Two things to know:

- The list shows `.cue` files, not `.bin` files: without the `.cue` the
  core doesn't know the disc's tracks, so the game would play without CD
  music and some games would stop where the music starts. A disc that came
  without a `.cue` gets one from the plugin.
- Multi-disc games have no Swap Discs this way, and each disc gets its own
  memory card, so a save made on disc 1 is not there on disc 2.

If a disc doesn't start this way, generate its game file as above.

### Changing discs

A multi-disc game gets one game file that holds all of its discs. When the
game asks for the next disc, open the Pocket menu, choose **Core Settings →
Swap Discs** and pick the disc. The core opens and closes the lid for you.

The disc picked in Swap Discs is remembered for every game, and a
multi-disc game starts on it. Pick Disc 1 before you launch another
multi-disc game. Some games start from a disc of their own (Gran Turismo 2's
Simulation Mode is disc 2): pick that disc, quit the game and launch it again.

Discs whose names don't say "(Disc N)", such as a cheat disc you want to use
with a game, can be one game through a playlist: make a `.m3u` in
`Assets/playstation/common/` with one `.cue` per line (up to five, paths
relative to the `.m3u`), then generate game files. The playlist gets a game
file of its own name, and Swap Discs picks its discs in that order.

## Cheats

You choose cheats in [Cheat Manager](https://github.com/GuardianSoul/openfpga-CheatManager), a separate core for the Pocket.

1. Download Cheat Manager from its [Releases](https://github.com/GuardianSoul/openfpga-CheatManager/releases) and copy it to the SD card.
2. With the card in your computer, run the plugin [Update Cheat Files](https://github.com/GuardianSoul/openfpga-CheatManager-plugin) in Pocket Sync or pupdate. It gets
   the cheat lists for the games on the card. Your own `.cht` files work too: put them in `Assets/cheats/common/playstation/`.
3. On the Pocket, open Cheat Manager, choose PlayStation and your game, and switch on the cheats you want.
4. Start the game in the PlayStation core.

- Use the list for your version of the game (USA, Europe, Rev 1). Codes for another version often do nothing
  or stop the game.
- Up to 30 codes can be on for one game.
- Some cheats can make a game freeze. If a game misbehaves, switch its cheats off and start it again.
- A Memory or save made with a cheat on keeps what the cheat has already changed.

## Controls

| Pocket | PlayStation |
| --- | --- |
| D-Pad | D-Pad |
| A | Circle |
| B | Cross |
| X | Triangle |
| Y | Square |
| L / R | L1 / R1 |
| Select / Start | Select / Start |

By default, hold Select and press L or R for L2 or R2, the D-Pad for the
left analog stick, or A, B, X or Y for the right analog stick (X up, B
down, Y left, A right). Tap Select on its own for Select, or hold it alone
for a quarter of a second to hold Select (for maps shown while it is held). All of this can be changed in [Settings](#settings).

The pad is a DualShock. **Enable DualShock** switches it between digital
(off) and analog (on) at any time, like the controller's Analog button, and
L3 + R3 + Up does too. With it off the pad stays digital, even when a game
asks for analog; for games that need the sticks, turn it on. A real DualShock
lets the game switch it to analog; this core does not. Some games keep asking
with it off and stutter briefly about twice a second (Ape Escape's title
screen); turn Enable DualShock on for those.
Controllers connected to the Dock keep their own L2, R2, L3 and R3.

### Second controller (Dock)

With the Pocket in the Dock, connect a second controller to play with two
players. Use one with all the PlayStation buttons and two sticks, because the
SELECT shortcuts and button settings only work for player 1. Enable DualShock
sets both players to digital or analog.

## Settings

Under **Core Settings** in the Pocket menu. Defaults are in bold; the Pocket
remembers your choices.

| Setting | Choices | What it does |
| --- | --- | --- |
| Restart Game | (press it) | Restarts the console with the disc that is in the drive, like the PlayStation's reset button, with the Boot Mode selected now |
| Swap Discs | **Disc 1**, Disc 2, Disc 3, Disc 4, Disc 5 | The disc in the drive, for multi-disc games (see [Changing discs](#changing-discs)) |
| Boot Mode | Normal, **Fast**, Skip Logo, 8 MB RAM | Normal plays the BIOS start-up at the console's speed; Fast runs the BIOS's own start-up faster, so games reach the Sony screen about 2 seconds sooner (the Sony screen and every game keep the console's timing); Skip Logo starts the game without the PlayStation intro; 8 MB RAM starts like Normal with 8 MB of main memory instead of 2 MB; use it only for the fan translations and homebrew that need it, and keep everything else on Normal, Fast or Skip Logo: it turns off Memories and Sleep and can break regular games |
| Enable DualShock | On, **Off** | Off is the digital pad, On the DualShock's analog mode; it switches at once (see [Controls](#controls)) |
| Turbo Mode | On, **Off** | On removes the console's memory, CPU and DMA wait states and the GPU's fill pacing, so games run faster than on a PlayStation; Off keeps the console's timing |
| Picture Mode | Original, **Crop Overscan**, Fill 10:9, Fill 10:9 + Crop, Widescreen 16:9 | How the picture fills the screen (see [Picture Mode](#picture-mode)) |
| Deinterlacing Method | **Motion Adaptive**, Bob, Weave | How high-resolution (480i) screens show (see [Deinterlacing](#deinterlacing)) |
| Enable Dithering | **On**, Off | On is the console's own picture, with a fine dot pattern that hides colour steps. Off leaves the pattern out: a cleaner picture, but skies and shadows can show steps |
| Analogizer Options | **Off**, Memory Card, YPbPr 480p, Both | Extra settings for the [Analogizer](#analogizer): use real memory cards, and double the lines of a YPbPr picture |
| Mapping: D-Pad | **D-Pad**, Face Buttons, Left Analog Stick, Right Analog Stick | What the Pocket's D-Pad sends |
| Mapping: A/B/X/Y | **Face Buttons**, D-Pad, Left Analog Stick, Right Analog Stick | What the Pocket's A, B, X and Y send |
| Mapping: L/R | **L: L1 \| R: R1**, and every other combination of L1-L3 and R1-R3 except L3 with R3 | What the Pocket's L and R send |
| Select + L | None, L1, **L2**, L3, Toggle FFWD, Hold FFWD | What Select held with L does (FFWD is [fast forward](#fast-forward)) |
| Select + R | None, R1, **R2**, R3, Toggle FFWD, Hold FFWD | What Select held with R does |
| Select + D-Pad | None, D-Pad, Face Buttons, **Left Analog Stick**, Right Analog Stick | What Select held with the D-Pad sends |
| Select + A/B/X/Y | None, Face Buttons, D-Pad, L1/R1, L2/R2, L3/R3, Left Analog Stick, **Right Analog Stick** | What Select held with A, B, X or Y sends (the L and R pairs go on Y and A) |

Screen filters (CRT, Backlit, Reflective, Grayscale, VFD, Pinball) are in the Pocket's own display mode menu, not
in Core Settings.

### Picture Mode

The top and bottom few lines of the picture are overscan: an old TV hid them behind its
frame. What games put there varies. Some draw the picture right to the edge, some leave black
bars, and some show garbage there, such as flickering lines or leftover graphics. Pick a
crop mode for games that show black bars or garbage, and Original or Fill 10:9 for the others.

- **Original** shows the console's whole picture at 4:3.
- **Crop Overscan** (default) is Original with the lines at the top and bottom that a TV hides
  blanked out. Still 4:3.
- **Fill 10:9** stretches the picture sideways to the Pocket's 10:9 screen and fills it
  completely, with all 240 lines.
- **Fill 10:9 + Crop** also stretches to 10:9 but leaves out the 8 lines at the top and at the
  bottom that a TV hides, so the picture shows a little bigger. With a screen filter it no
  longer fills the screen (see below).
- **Widescreen 16:9** is for 3D games on the Dock. It's a widescreen hack like the ones in emulators: the game renders a
  wider view that fills a 16:9 TV. 2D parts, such as menus, text and backgrounds, are stretched, and objects can pop in
  or disappear at the sides due to a game's frustum culling. High-resolution (480i) screens stay 4:3.

European 480i screens taller than 480 lines lose up to 48 of their 576 lines at the top and at the bottom in Original
and Crop Overscan.

**With a screen filter:** with one of the Pocket's display modes on (CRT, Backlit and the
others), the Pocket only scales the picture by whole numbers, so every console line becomes
the same number of screen lines. Fill 10:9's 240 lines fit the screen height exactly (6 screen
lines each), so it still fills the screen. Fill 10:9 + Crop's 224 lines don't fit a whole
number of times, so with a filter the picture comes out a little smaller, with a border on
every side. To fill the screen with a filter, use Fill 10:9.

### Deinterlacing

Most games draw 240 lines, but some screens use the PlayStation's
high-resolution (interlaced, 480i) mode, such as Tekken 3's menus and the
Sony screen. A TV shows such a picture as two half pictures, called fields,
one with the odd lines and one with the even lines, one after the other.
The Pocket's screen isn't interlaced, so the core has to turn the fields
into whole frames. Deinterlacing Method picks how:

- **Motion Adaptive** (default) looks at each part of the picture
  separately. Parts that stand still, such as menus and text, are shown
  sharp by joining the two fields. Parts that move show one field with its
  lines doubled, so they have no comb-like lines but can look a bit softer.
- **Bob** is the classic Bob, as before 0.6.3: it shows one field at a time
  with its lines doubled, for the whole picture. No comb-like lines anywhere,
  but still parts are softer too.
- **Weave** joins the last two fields into one full-resolution frame, as
  the core did before 0.5.7. Still pictures are sharp, but anything that
  moves between the two fields shows comb-like lines, and some screens
  (such as the Sony screen's fade) can show a thin diagonal line.

Deinterlacing Method only changes how 480i screens are shown; 240-line games look
the same either way, and the game itself runs the same. It can be changed
at any time.

### Turbo Mode

With Turbo Mode off, the core keeps the console's timing as closely as it
can. Turbo Mode skips the waits a real PlayStation has when the CPU reads
and writes main memory, when it loads and decodes instructions, and when
DMA moves data, and it lets the GPU fill plain and see-through shapes as
fast as it can. The clocks stay the same, and sound, CD drive and geometry
chip keep the console's speed; only less time is spent waiting.
Most games are locked to the TV's frame rate, so they don't run faster
overall: scenes that slow down on a real PlayStation just slow down less.

With Turbo Mode off, the timings match a real PlayStation measured with test
discs (see [TIMING.md](TIMING.md)).

That speed comes at the cost of accuracy: with Turbo Mode on, games no
longer run with the console's timing. A game that depends on the exact
timing can run too fast in places, glitch, get its sound or video out of
step, or freeze. If a game misbehaves, turn Turbo Mode off; Off is the
accurate setting. It works at once, even during a game, but it's safest to
change it before starting one.

### Fast forward

**See fast forward as a hack, not as a feature that works in every game.** Its use is limited, and it can break things in
a game. Try it per game, and decide for yourself whether it's worth it there.

It also isn't the fast forward you know from emulators, which speeds up the whole console. Here only parts of the console
run 2 or 4 times faster. That breaks the timing of some games and works well enough for others.

What to expect:

- Menus, 2D games and games with pre-rendered backgrounds (such as Final Fantasy VII) gain the most: they often run 2 to 4
  times faster.
- Heavy 3D games may speed up a little. In many of them only the music and sound do, while the game itself plays at normal speed.
- Some scenes run slower than normal for a second or two, until the core steps down (Final Fantasy VII's battles).
- The core picks the speed. The icon shows what it is set to (**1x**, **2x** or **4x**), not the speed the game reaches.

Fast forward is restricted to 1x in the following scenarios:

- movies (FMVs)
- high-resolution (480i) screens, such as the Sony screen and some menus
- while the game reads or writes the memory card

Loading from the disc doesn't get faster.

What can break:

- Games weren't made to run faster than on a real PlayStation. The picture can flicker or tear, music can get out of step,
  and controls or menus can stop responding.
- Some games crash or hang, for example while loading. They stay stuck after you switch fast forward off, and making a
  Memory can fail then too. Use Restart Game to start again.
- Loading or saving on the memory card can fail. Do both with fast forward off.
- Games that go wrong with Turbo Mode also go wrong here, because fast forward switches it on.

So save in the game, or make a Memory, before you use it, and switch it off as soon as something looks wrong.

To use it, set **Select + L** or **Select + R** in Core Settings to one of these. If a game uses that shortcut itself, pick
the other one.

- **Toggle FFWD:** press the shortcut to switch fast forward on, and again to switch it off. Loading a Memory, waking
  from Sleep and Restart Game switch it off too.
- **Hold FFWD:** the game runs fast until you let go of L or R. You can let go of Select first.

The sound is quieter while it is on.

### Other aspect ratios

With Picture Mode set to Original or Crop Overscan the picture is 4:3. For another shape, such
as 8:7, edit the core's `video.json`:

1. Open `Cores/GuardianSoul.PlayStation/video.json` on the SD card.
2. In every entry with `"aspect_w": 4` and `"aspect_h": 3`, change the two
   numbers to the shape you want, for example `8` and `7`. Leave the other
   entries alone: they are the Fill and Widescreen modes.
3. In the core, set Picture Mode to Original or Crop Overscan. It now shows your shape.

A core update replaces `video.json`, so make the edit again after updating.

## Analogizer

The core supports RndMnkIII's [Analogizer](https://github.com/RndMnkIII/Analogizer) adapter in the
cartridge slot. Plug it in before starting the core.

Set up video and controllers with the [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox), a
separate core whose settings are shared by the cores that support the Analogizer. Without its settings file, or with the
Analogizer switched off there, this core uses only the Pocket. Change the settings before you start a game.

- **Video** sends the picture to a TV or monitor: RGBS, RGsB, YPbPr, Y/C NTSC or Y/C PAL at 15 kHz. The
  Toolbox's scandoubler modes all give RGBHV at 31 kHz (every line doubled) for VGA monitors, without scanlines.
- **Controllers** on the adapter's SNAC port: choose a PlayStation controller type and port 1, port 2 or both.
  Digital pads, DualShock (with rumble), NeGcon, mouse and the Multitap work. Ports set to SNAC no longer use the
  Pocket's own controls.

Two settings are in this core's own Core Settings, under **Analogizer Options**:

- **Memory Card** uses the real memory card or PocketStation in the adapter's card slot instead of the card file on
  the SD card. It also works without SNAC controllers: then you play with the Pocket's controls and only
  the cards are real. The Analogizer has to be switched on in the Toolbox.
- **YPbPr 480p** doubles every line for 31 kHz displays. It needs Video on YPbPr in the Toolbox.
- **Both** switches both on.

At 31 kHz (RGBHV or YPbPr 480p), high-resolution (480i) screens show both halves of each picture on the same lines, so
fine lines and small text can shimmer up and down by one line.

More about the adapter:

- **Multitap**: a Multitap on a SNAC port gives that port four controllers and four card slots (A-D), up
  to eight players in games that support it with a Multitap on each port. Slots B-D always use the real
  cards in the tap; Analogizer Options decides slot A:

  | Analogizer Options | Slot A | Slots B-D |
  | --- | --- | --- |
  | Off or YPbPr 480p | The card file on the SD card | Real cards in the tap |
  | Memory Card or Both | Real card in the tap | Real cards in the tap |

- **Other controllers**: wheels, analog joysticks and the Justifier light gun are connected the same way and should work,
  but they haven't been tested yet.
- **GunCon**: the GunCon needs the console's sync signal. The core puts it on the Pocket's link port, so you need an [Analogizer PSX SNAC Sync Cable](https://analogizer-fpga.com/en/products/analogizer-psx-snac-sync-cable).

## Memory cards

Memory card 1 is saved to the SD card, one card per game (multi-disc games
share one), in `Saves/playstation/`. A game's first card starts blank and
formatted.

A save made in the game is also written to the SD card a few seconds
after the game writes it, which should keep it if the core crashes or the
Pocket loses power. Quitting through the Pocket menu writes the card too
and is still the safest way to stop playing. To use a card from another emulator,
copy its raw 128 KB image (`.mcr` or `.sav`) over the game's `.sav` file.

## Save states (Memories)

The core supports the Pocket's Memories. To save the game exactly where it
is, press the Analogue button and Up on the D-Pad together. To load a
Memory, open **Memories** in the Pocket menu. Sleep works too: the Pocket
makes a Memory before it sleeps and loads it when it wakes.

What to expect:

- **The screen freezes while saving. This is intentional.** After you
  save, picture and sound stop and "State saved" stays on screen. The game
  resumes by itself after up to about 30 seconds; you don't need to press
  anything. Wait for the game to move again before you quit or sleep.
- **Why the game is paused.** Writing a Memory to the SD card takes the
  Pocket a while, and during that time it can't read the game's disc. If
  the game kept running and needed to load something from the disc, it
  would wait for data that never comes and hang. In Crash Bandicoot, for
  example, that happens when you walk on into the next part of a level
  while the save is still being written. Pausing the game until the
  Memory is written prevents this.
- **Why it takes that long.** A PlayStation Memory holds the console's
  main memory, video memory and sound memory. The core compresses every
  Memory to about half its size (about 2 MB), but that is still much
  larger than for cartridge systems, and the Pocket writes Memories to the SD card at about 0.1 MB/s
  for every core.
- **The first save takes a bit longer.** The first time you save after
  starting a game, "State saved" can appear late, and the controls don't
  respond for a moment before it does. This is normal.
- **Loading takes several seconds.** Waking from Sleep takes longer: the
  screen can stay black while the core finds the game's disc again, and the
  game can take up to about a minute and a half to appear. Give it that
  time before you press anything or turn the Pocket off.
- **Memories and Sleep are off with Boot Mode 8 MB RAM.** Saving or loading
  a Memory shows "State failed" and the game carries on.
- **Memories are per core, not per game.** The Pocket lists the Memories of
  every PlayStation game together. Loading a Memory from another game is
  refused ("State failed") and the game you are playing carries on.
- **Discs are swapped automatically.** Loading a Memory puts the disc it
  was made on back in the drive, so in a multi-disc game you don't need
  Swap Discs first. The Swap Discs setting keeps showing the disc from
  before, because a core can't change it. To switch to the disc the
  setting already shows, pick another disc first, then the one you want.
- **A save at a busy moment can fail** with "State failed". The game is not
  touched; save again.
- **A damaged Memory is refused.** Each Memory carries a checksum; one that
  was changed or cut short on its way to or from the SD card is refused
  ("State failed") instead of loaded, and the game carries on.

Memories and memory cards are separate:

- A Memory doesn't contain the memory card, and loading one never changes
  the card.
- If you saved to the memory card after making a Memory and then load that
  Memory, the game may still remember the card as it was. Let the game
  look at the card again (for example by opening its save or load screen)
  before you save to it.
- Memories are not a replacement for memory card saves. A Memory made with
  one version of the core may be refused by another, so keep your progress
  on the memory card too.

## Timing accuracy

With Turbo Mode off, the core runs each part of the console at the speed
measured on a real PlayStation (a PAL SCPH-5502): CPU and memory, GPU
drawing, DMA, the CD drive, the video decoder, the GTE, timers and the
sound chip. The measurements and how close the core is are in
[TIMING.md](TIMING.md). Where the console and the core still differ, the
core errs on the fast side, so games don't slow down.

A PlayStation has separate memory chips for the CPU's main memory, the
GPU's video memory and the sound chip's memory, so each part can use its own
memory at the same time. The Pocket has fewer memory chips, so the core
shares them: the CPU's main memory and the sound memory sit on one chip, and
the video memory on another. When several parts want the same chip at once,
for example the CPU running the game while the CD streams data and the sound
chip plays music, they have to take turns. The core schedules those turns so
each part gets the console's timing; in the test disc's busiest mix the CPU
keeps up with a real console. Turbo Mode removes the remaining waits.

## Building from source

See [BUILDING.md](BUILDING.md).

## How this was made

This core was written with heavy use of AI coding assistants. OpenAI Codex
and Anthropic Claude wrote most of the new HDL, build scripts, tests and
documentation. A human maintainer directed the work, made the design
decisions and tested every build on real hardware. The upstream code it
builds on (MiSTer PSX, the PS-FPGA GTE and the other projects below) was
written by its human authors.

AI-written changes are checked by simulation against the upstream cores and
by hardware tests. Even so, review it with that origin in mind.

## Credits

The main projects this core builds on. Every third-party part, with its
license, is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

- [MiSTer PSX core](https://github.com/MiSTer-devel/PSX_MiSTer) by Robert
  Peip ([FPGAzumSpass](https://github.com/RobertPeip)) and contributors: the PlayStation itself.
- [PS-FPGA](https://github.com/PS-FPGA/ps-fpga) GTE by Romain Piquois
  (Laxer3a).
- [pocket_sotn](https://github.com/akoaysigod/pocket_sotn) by akoaysigod: the
  memory card slot settings, and the idea of which Pocket memory chip holds
  which part of the console's memory. This core first had the chips the other
  way round; swapping them was faster.
- [Mednafen](https://mednafen.github.io/) by the Mednafen team, through
  [Beetle PSX](https://github.com/libretro/beetle-psx-libretro): the video
  decoder's structure and arithmetic.
- kuba-j (MiSTer PSX commit `1e6494c`), based on psyz by Xeeynamo and the
  emu-russia MDEC die analysis: the video decoder's bit-exact arithmetic, so
  FMVs match a real PlayStation.
- [SERV](https://github.com/olofk/serv) by Olof Kindgren: the small RISC-V CPU
  that reads cue files in the core.
- Adam Gastineau ([agg23](https://github.com/agg23)) and [MIRLO64](https://github.com/tortugaveloz/MIRLO64)
  by [tortuga](https://github.com/tortugaveloz): Pocket platform glue and audio output.
- [RndMnkIII](https://github.com/RndMnkIII) for helping out with the [Analogizer](https://github.com/RndMnkIII/Analogizer) support.

## Contributors

- [bhendo](https://github.com/bhendo): found that an odd number of lines per
  frame causes the red line at the top of the screen, and fixed it by keeping
  every frame's line count even
  ([issue #5](https://github.com/GuardianSoul/openfpga-PlayStation/issues/5)).
- [OperationNT414C](https://github.com/OperationNT414C): asked for Restart Game
  and for multi-disc games with any file names through `.m3u` playlists
  ([issue #25](https://github.com/GuardianSoul/openfpga-PlayStation/issues/25)).

## License

The core is licensed under the [GNU GPL version 2](LICENSE). Files written
for this project are also available under the [MIT license](licenses/MIT.txt)
unless their header says otherwise. Third-party parts keep their own terms;
see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Not affiliated with Sony Interactive Entertainment or Analogue.
"PlayStation" is a trademark of Sony Interactive Entertainment.
