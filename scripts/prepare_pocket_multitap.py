#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Add a virtual Dock multitap to the exact released 0.6.5 Quartus project.

This late prepare step operates on a NEW copy of the extracted source archive.
The existing pad2_analog handshake and its 13 ns payload constraint also
carry controllers 3 and 4. Leave the direct controller table, SIO/card
timing and pinned references intact.
"""

import argparse
import json
from pathlib import Path
import re
import shutil

from prepare_pocket_pad2 import KEYS

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / 'rtl' / 'pocket'


def replace(text, old, new):
    if text.count(old) != 1:
        raise ValueError('Expected one v0.6.5 anchor: ' + old[:90])
    return text.replace(old, new)


def top_text(text):
    first = text.index('    // "Enable DualShock" menu checkbox')
    last = text.index('    wire pad_dualshock;', first)
    text = (
        text[:first]
        + """    // --dock-tap: 0 digital, 1 DualShock, 2/4 digital tap, 3/5 DualShock tap.
    wire dualshock_setting, pad2_attached;
    wire [100:0] tap_packet, tap_snapshot;
    psx_pocket_tap_inputs_ds tap_inputs (
        .clk_74a(clk_74a), .bridge_wr(bridge_wr), .bridge_addr(bridge_addr), .bridge_wr_data(bridge_wr_data),
        .cont2_key(cont2_key), .cont3_key(cont3_key), .cont4_key(cont4_key),
        .cont3_joy(cont3_joy), .cont4_joy(cont4_joy),
        .dualshock_setting(dualshock_setting), .pad2_attached(pad2_attached), .tap_packet(tap_packet));
"""
        + text[last:]
    )
    text = replace(
        text,
        'psx_pocket_analog pad2_analog (',
        "psx_pocket_analog #(.PASS_CONFIG(1),.CONFIG_W(101),.CONFIG_RESET(101'b0)) pad2_analog (",
    )
    text = replace(text, ".dualshock_setting(cont2_key[31:28]!=4'h0)", ".dualshock_setting(pad2_attached)")
    text = replace(
        text,
        ".config_in(13'h0),.dualshock(pad2_present),.sticks(pad2_sticks),.config_out()",
        ".config_in(tap_packet),.dualshock(pad2_present),.sticks(pad2_sticks),.config_out(tap_snapshot)",
    )
    return replace(
        text,
        '.pad2_present(pad2_present),',
        """.pad2_present(pad2_present),
.dock_tap(tap_snapshot[36:34]),
.pad4_input({tap_snapshot[100:69],tap_snapshot[33:17]}),
.pad3_input({tap_snapshot[68:37],tap_snapshot[16:0]}),""",
    )


def wrapper_text(text):
    text = replace(
        text,
        '    pad2_present : in std_logic;',
        """    pad2_present : in std_logic;
    dock_tap : in std_logic_vector(2 downto 0);
    pad3_input, pad4_input : in std_logic_vector(48 downto 0);""",
    )
    for pad in (3, 4):
        for name, bit in (*KEYS, ('PadPortEnable', 16)):
            key = f'    joypad{pad}.{name} <= '
            text = replace(text, key + "'0';", key + f'pad{pad}_input({bit});')
        for i, name in enumerate(('Analog1X', 'Analog1Y', 'Analog2X', 'Analog2Y')):
            lo = 17 + i * 8
            key = f'joypad{pad}.{name} <= '
            value = f'signed((not pad{pad}_input({lo + 7})) & pad{pad}_input({lo + 6} downto {lo}));'
            text = replace(text, key + "(others=>'0');", key + value)
    return replace(
        text,
        """        multitap => '0',
        multitapDigital => '0',
        multitapAnalog => '0',""",
        '        dock_tap => dock_tap,',
    )


def tap_port(text):
    # These three upstream flags were tied low, and the release pad table
    # ignores them. Replace the unused wiring with a named port selector.
    text, count = re.subn(
        r'^      multitap +: in  std_logic;\n      multitapDigital +: in  std_logic;\n'
        r'      multitapAnalog +: in  std_logic;',
        '      dock_tap             : in  std_logic_vector(2 downto 0);',
        text,
        flags=re.M,
    )
    if count != 1:
        raise ValueError('Unexpected PSX multitap ports')
    return text


def psx_text(text):
    return replace(
        tap_port(text),
        """      multitap             => multitap,
      multitapDigital      => multitapDigital,
      multitapAnalog       => multitapAnalog,""",
        '      dock_tap             => dock_tap,',
    )


def sio_text(text):
    text = replace(
        tap_port(text),
        'architecture arch of joypad is',
        """architecture arch of joypad is
   signal directSelected, directActive, directValid, directAck : std_logic;
   signal tapActive, tapValid, tapAck : std_logic;
   signal directData, tapData : std_logic_vector(7 downto 0);""",
    )
    text = replace(
        text,
        """      isMultitap           => multitap,
      multitapDigital      => multitapDigital,
      multitapAnalog       => multitapAnalog,""",
        """      isMultitap           => '0',
      multitapDigital      => '0',
      multitapAnalog       => '0',""",
    )
    for name, target in (
        ('selectedPort', 'directSelected'),
        ('isActivePad', 'directActive'),
        ('receiveValidPad', 'directValid'),
        ('receiveBufferPad', 'directData'),
        ('ackPad', 'directAck'),
    ):
        text = replace(text, '=> ' + name + ',', '=> ' + target + ',')
    return replace(
        text,
        '   ijoypad_pad : entity work.joypad_pad',
        """   -- --dock-tap: retain the stock pad table and the stock SIO/card timing.
   isActivePad      <= directActive or tapActive;
   receiveValidPad  <= directValid or tapValid;
   receiveBufferPad <= directData or tapData;
   ackPad           <= directAck or tapAck;

   idock_tap : entity work.joypad_pocket_tap_ds
   port map (
      clk1x => clk1x, ce => ce, reset => reset, dock_tap => dock_tap,
      snac1 => snacPort1, snac2 => snacPort2,
      joypad1 => joypad1, joypad2 => joypad2, joypad3 => joypad3, joypad4 => joypad4,
      portNr => portNr, selected => selectedPort, actionNext => actionNextPad,
      transmitting => transmitting, transmitValue => transmitValue,
      slotIdle => not (isActiveMem1 or isActiveMem2),
      directSelected => directSelected, isActive => tapActive,
      receiveValid => tapValid, receiveBuffer => tapData, ack => tapAck
   );

   ijoypad_pad : entity work.joypad_pad""",
    )


def tap_table(text):
    """Only virtual tap banks opt in. Ordinary pads keep the original ROM."""
    text = replace(
        text,
        'DIGITAL_HOLD : boolean := true);',
        'DIGITAL_HOLD : boolean := true; TAP_PAD : boolean := false);',
    )
    text = replace(
        text,
        '      DSAltSwitchMode      : in  std_logic;',
        """      tap_clear            : in  std_logic_vector(1 downto 0) := "00";
      DSAltSwitchMode      : in  std_logic;""",
    )
    # The pad shifts out its ID before it can know to reject the incoming byte.
    text = replace(
        text,
        '         t(ak(r, K_42)) := w(S_ID_READ, true, R_CONST, id);',
        """         if TAP_PAD and v / 4 = 1 then
            for k in 0 to 15 loop t(ak(r, k)) := w(S_IDLE, false, R_CONST, id); end loop;
         end if;
         t(ak(r, K_42)) := w(S_ID_READ, true, R_CONST, id);""",
    )
    # The 4D write data share ROM slots 500..511. Clearing only their six
    # validity bits per controller restores FF reads without clearing RAM.
    return replace(
        text,
        '         end if; -- ce',
        """            if TAP_PAD then
               for slot in 0 to 1 loop
                  if tap_clear(slot) = '1' then
                     dsConfigMode(slot)    <= '0';
                     dsAnalogMode(slot)    <= '0';
                     dsAnalogLock(slot)    <= '0';
                     analogLevelSeen(slot) <= '0';
                     mapValid(9 + 6*slot downto 4 + 6*slot) <= (others => '0');
                  end if;
               end loop;
            end if;
         end if; -- ce""",
    )


def engine(pad):
    # Keep the controller ROM generator, control logic and cycle timing of
    # the upstream source. The ordinary joypad_pad entity stays untouched.
    v = (
        pad[: pad.index('-- Table-driven')]
        + """-- Tap-only four-slot specialization of joypad_pad_table.vhd.
-- All slots share the serial engine. Configuration, analog mode, lock,
-- analog-level history and six 0x4D map bytes remain private to each slot.
-- The controller table still requires three setup clocks per byte.
"""
        + pad[pad.index('library IEEE;') :]
    )
    edits = [
        ('entity joypad_pad is', 'entity joypad_tap4_pad is'),
        ('architecture table of joypad_pad is', 'architecture table of joypad_tap4_pad is'),
        (
            'tap_clear            : in  std_logic_vector(1 downto 0) := "00"',
            'tap_clear            : in  std_logic_vector(3 downto 0) := "0000"',
        ),
        (
            'portNr               : in integer range 0 to 1;',
            'portNr               : in integer range 0 to 3;',
        ),
        (
            'padMode              : out std_logic_vector(1 downto 0);',
            'padMode              : out std_logic_vector(3 downto 0);',
        ),
        (
            'padMode <= dsAnalogMode(1) & dsAnalogMode(0);',
            'padMode <= dsAnalogMode(3) & dsAnalogMode(2) & dsAnalogMode(1) & dsAnalogMode(0);',
        ),
        ('type tbits is array (0 to 1)', 'type tbits is array (0 to 3)'),
        ('joypad <= joypad1 when portNr = 0 else joypad2;', 'joypad <= joypad1;'),
        (
            "-- ROM address '1' & state(5:0) & class(1:0), the same word four times.",
            """-- ROM address '1' & state(5:0) & class(1) & '0'. The odd words
   -- in this half are available for mapping RAM on the second port.""",
        ),
        (
            'for k in 0 to 3 loop t(ab(s, k)) := v; end loop;',
            'for k in 0 to 1 loop t(ab(s, 2*k)) := v; end loop;',
        ),
        (
            'make_rom; -- words 0..499: the reply table, never written; 500..511: the 0x4D mapping (pad-map-rom)',
            'make_rom; -- reply table plus the 0x4D mappings',
        ),
        (
            'romAddr(1 downto 0) <= classWord(1 downto 0);',
            '''romAddr(1)          <= classWord(1);
   romAddr(0)          <= classWord(0) and not readState(6);''',
        ),
        (
            "-- pad-map-rom: the 0x4D mapping (6 bytes per port) in the reply ROM's words 500..511, second port",
            "-- 0x4D maps use odd words 449..511, disjoint from every table lookup.",
        ),
        (
            'signal mapLow   : std_logic_vector(3 downto 0);',
            'signal mapLow   : std_logic_vector(4 downto 0);',
        ),
        (
            """signal mapValid : std_logic_vector(15 downto 0) := (others => '0');   -- slots 4..15 are used""",
            """signal mapValid : std_logic_vector(31 downto 0) := (others => '0');""",
        ),
        (
            '''mapLow  <= std_logic_vector(unsigned(state(3 downto 0)) + 15) when portNr = 0 else
              std_logic_vector(unsigned(state(3 downto 0)) + 5);
   mapAddr <= "11111" & mapLow;   -- 500 + portNr * 6 + (state - S_F) in the 0x4D states''',
            '''-- Low three state bits are distinct across the six consecutive map states.
   mapLow  <= std_logic_vector(to_unsigned(portNr, 2)) & state(2 downto 0);
   mapAddr <= "111" & mapLow & '1';''',
        ),
        ('for slot in 0 to 1 loop', 'for slot in 0 to 3 loop'),
        ('mapValid(9 + 6*slot downto 4 + 6*slot)', 'mapValid(7 + 8*slot downto 8*slot)'),
    ]
    for before, after in edits:
        v = replace(v, before, after)
    return v


def menu(document):
    items = document['interact']['variables']
    if len(items) != 16 or len({i['id'] for i in items}) != 16:
        raise ValueError('Unexpected release menu')
    (entry,) = [v for v in items if v['id'] == 55 and v['address'] == '0x50000040']
    if entry['type'] != 'check' or (entry['defaultval'], entry.get('value_off'), entry.get('value')) != (
        0,
        0,
        1,
    ):
        raise ValueError('Controller setting has changed')
    del entry['value_off'], entry['value']
    entry.update(
        name='Controller / Multitap',
        type='list',
        options=[
            {'value': 0, 'name': 'Digital'},
            {'value': 1, 'name': 'DualShock'},
            {'value': 2, 'name': 'Tap 1 Digital'},
            {'value': 4, 'name': 'Tap 2 Digital'},
            {'value': 3, 'name': 'Tap 1 DualShock'},
            {'value': 5, 'name': 'Tap 2 DualShock'},
        ],
    )
    return document


def cpu_hold_sdc(scope):
    # Tighten the router's target without changing the reported margin.
    return (
        '\nset pocket_cpu_hold_ns 0.08\n'
        '# The router gets 80 ps more margin. TimeQuest still checks the\n'
        '# ordinary extra 80 ps on top of derived device uncertainty.\n'
        'if {$::TimeQuestInfo(nameofexecutable) eq "quartus_fit"} {\n'
        '    set pocket_cpu_hold_ns 0.16\n'
        '}\n'
        f'source "{scope}"\n'
    )


def prepare(source, out, settings, seed, jobs, extra_hold):
    if source.resolve() in out.resolve().parents:
        raise ValueError('Put output outside the input tree')
    project = source / 'project'
    transforms = {
        'save-states/core_top.sv': top_text,
        'save-states/psx_mister_psx_top_resource.vhd': wrapper_text,
        'dma-fresh-gate/psx_top.vhd': psx_text,
        'joypad_card1.vhd': sio_text,
    }
    files = {path: transform((project / path).read_text()) for path, transform in transforms.items()}
    qsf = (project / 'apf_top.qsf').read_text()
    qsf = replace(qsf, '-name SEED 3\n', f'-name SEED {seed}\n')
    qsf = replace(qsf, '-name NUM_PARALLEL_PROCESSORS 8\n', f'-name NUM_PARALLEL_PROCESSORS {jobs}\n')
    for names, before, kind in (
        (
            ('psx_pocket_tap_inputs.sv', 'psx_pocket_tap_inputs_ds.sv'),
            'save-states/core_top.sv',
            'SYSTEMVERILOG',
        ),
        (('joypad_pocket_tap.vhd', 'joypad_pocket_tap_ds.vhd'), 'joypad_card1.vhd', 'VHDL'),
    ):
        anchor = f'set_global_assignment -name {kind}_FILE "{before}" -library work'
        for name in names:
            files[name] = (RTL / name).read_text()
            qsf = replace(qsf, anchor, anchor.replace(before, name) + '\n' + anchor)

    # Reuse the release table only as generator input. Ordinary pads
    # continue to compile from the unmodified joypad_pad_table.vhd.
    pad = (project / 'joypad_pad_table.vhd').read_text()
    wrapper = 'joypad_pocket_tap_ds.vhd'
    files[wrapper] = engine(tap_table(pad)) + '\n' + files[wrapper]
    document = menu(json.loads(settings.read_text()))
    if extra_hold:
        # Optionally tighten setup-independent hold checks on the related
        # CPU clocks using the repository's original, additive policy.
        constraints = (project / 'pocket.sdc').read_text()
        if constraints.count('derive_clock_uncertainty') != 1 or any(
            re.search(r'^\s*(?:set|remove)_clock_uncertainty\b', path.read_text(), re.M)
            for path in source.rglob('*.sdc')
        ):
            raise ValueError('Unexpected clock uncertainty in the source project')
        scope = 'pocket_cpu_hold_scope.tcl'
        files[scope] = (ROOT / 'scripts' / scope).read_text()
        files['pocket.sdc'] = constraints + cpu_hold_sdc(scope)
    files['apf_top.qsf'] = qsf
    if (project / 'db').exists() or (project / 'output_files').exists():
        raise ValueError('Use a clean release source archive as the input')
    shutil.copytree(source, out)
    for path, content in files.items():
        (out / 'project' / path).write_text(content)
    (out / 'interact.json').write_text(json.dumps(document, indent=2) + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='0.6.5 source root containing project/ and repo/')
    parser.add_argument('output', type=Path, help='new folder for the generated project and menu')
    parser.add_argument('--interact', type=Path, required=True, help='original 0.6.5 interact.json')
    parser.add_argument('--seed', type=int, default=5)
    parser.add_argument('--jobs', type=int, default=1)
    parser.add_argument(
        '--extra-hold', action='store_true', help='require 80 ps more hold margin on CPU clocks'
    )
    args = parser.parse_args()
    if args.seed < 1 or args.jobs < 1:
        parser.error('Seed and job count must be positive')
    prepare(args.source, args.output, args.interact, args.seed, args.jobs, args.extra_hold)


if __name__ == '__main__':
    main()
