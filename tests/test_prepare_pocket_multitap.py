# SPDX-License-Identifier: GPL-2.0-only
"""Exercise the Dock multitap preparation on a synthetic 0.6.5 source tree."""

from contextlib import redirect_stderr
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import prepare_pocket_multitap as step


# Only the lines consumed by the text transforms are needed.
PORTS = ''.join(
    f'      {name} : in  std_logic;\n' for name in ('multitap', 'multitapDigital', 'multitapAnalog')
)
FILES = {
    'apf_top.qsf': '''set_global_assignment -name SEED 3
set_global_assignment -name NUM_PARALLEL_PROCESSORS 8
set_global_assignment -name SYSTEMVERILOG_FILE "save-states/core_top.sv" -library work
set_global_assignment -name VHDL_FILE "joypad_card1.vhd" -library work
''',
    'pocket.sdc': 'derive_clock_uncertainty\n',
    'save-states/core_top.sv': '''    // "Enable DualShock" menu checkbox
    wire pad_dualshock;
    psx_pocket_analog pad2_analog (.dualshock_setting(cont2_key[31:28]!=4'h0),
        .config_in(13'h0),.dualshock(pad2_present),.sticks(pad2_sticks),.config_out());
    .pad2_present(pad2_present),
''',
    'save-states/psx_mister_psx_top_resource.vhd': '''    pad2_present : in std_logic;
        multitap => '0',
        multitapDigital => '0',
        multitapAnalog => '0',
'''
    + ''.join(
        f"    joypad{pad}.{key} <= '0';\n"
        for pad in (3, 4)
        for key in ['PadPortEnable'] + [name for name, bit in step.KEYS]
    )
    + ''.join(
        f"    joypad{pad}.Analog{axis} <= (others=>'0');\n"
        for pad in (3, 4)
        for axis in ('1X', '1Y', '2X', '2Y')
    ),
    'dma-fresh-gate/psx_top.vhd': PORTS
    + '''      multitap             => multitap,
      multitapDigital      => multitapDigital,
      multitapAnalog       => multitapAnalog,
''',
    'joypad_card1.vhd': PORTS
    + '''architecture arch of joypad is
   ijoypad_pad : entity work.joypad_pad
      isMultitap           => multitap,
      multitapDigital      => multitapDigital,
      multitapAnalog       => multitapAnalog,
      selected => selectedPort, isActive => isActivePad, receiveValid => receiveValidPad,
      receiveBuffer => receiveBufferPad, ack => ackPad,
''',
    'joypad_pad_table.vhd': '''-- Table-driven
library IEEE;
entity joypad_pad is
DIGITAL_HOLD : boolean := true);
      DSAltSwitchMode      : in  std_logic;
      portNr               : in integer range 0 to 1;
      padMode              : out std_logic_vector(1 downto 0);
architecture table of joypad_pad is
type tbits is array (0 to 1)
         t(ak(r, K_42)) := w(S_ID_READ, true, R_CONST, id);
-- ROM address '1' & state(5:0) & class(1:0), the same word four times.
for k in 0 to 3 loop t(ab(s, k)) := v; end loop;
make_rom; -- words 0..499: the reply table, never written; 500..511: the 0x4D mapping (pad-map-rom)
-- pad-map-rom: the 0x4D mapping (6 bytes per port) in the reply ROM's words 500..511, second port
signal mapLow   : std_logic_vector(3 downto 0);
signal mapValid : std_logic_vector(15 downto 0) := (others => '0');   -- slots 4..15 are used
padMode <= dsAnalogMode(1) & dsAnalogMode(0);
joypad <= joypad1 when portNr = 0 else joypad2;
romAddr(1 downto 0) <= classWord(1 downto 0);
mapLow  <= std_logic_vector(unsigned(state(3 downto 0)) + 15) when portNr = 0 else
              std_logic_vector(unsigned(state(3 downto 0)) + 5);
   mapAddr <= "11111" & mapLow;   -- 500 + portNr * 6 + (state - S_F) in the 0x4D states
         end if; -- ce
''',
}


def settings():
    return {
        'interact': {
            'magic': 'APF_VER_1',
            'variables': [
                {
                    'id': 54,
                    'address': '0x50000038',
                    'name': 'Speed',
                    'type': 'list',
                    'defaultval': 2,
                    'options': [{'value': 2, 'name': '2x'}],
                },
                {
                    'id': 55,
                    'address': '0x50000040',
                    'name': 'Enable DualShock',
                    'type': 'check',
                    'defaultval': 0,
                    'persist': True,
                    'value_off': 0,
                    'value': 1,
                },
                {
                    'id': 56,
                    'address': '0x50000044',
                    'name': 'Mute',
                    'type': 'check',
                    'value_off': 0,
                    'value': 1,
                },
                *({'id': n, 'name': f'Option {n}', 'defaultval': n} for n in range(13)),
            ],
        }
    }


class PrepareMultitap(unittest.TestCase):
    @unittest.skipUnless(shutil.which('tclsh'), 'requires tclsh')
    def test_margin_by_stage(self):
        with tempfile.TemporaryDirectory() as d:
            work = Path(d)
            scope = 'check.tcl'
            (work / scope).write_text('puts $pocket_cpu_hold_ns\n')
            for tool, target in [('quartus_fit', '0.16'), ('quartus_sta', '0.08'), ('quartus_map', '0.08')]:
                with self.subTest(tool=tool):
                    script = f'set ::TimeQuestInfo(nameofexecutable) {tool}\n' + step.cpu_hold_sdc(scope)
                    result = subprocess.run(
                        ['tclsh'], input=script, cwd=work, capture_output=True, text=True, check=True
                    )
                    self.assertEqual(result.stderr, '')
                    self.assertEqual(result.stdout.strip(), target)

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.source = Path(tmp.name) / 'release'
        self.project = self.source / 'project'
        self.menu = Path(tmp.name) / 'interact.json'
        self.menu.write_text(json.dumps(settings(), indent=2) + '\n')
        self.out = Path(tmp.name) / 'prepared'
        for name, text in FILES.items():
            path = self.project / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)

    def prepare(self, *options):
        argv = [
            'prepare_pocket_multitap.py',
            str(self.source),
            str(self.out),
            '--interact',
            str(self.menu),
            *options,
        ]
        with patch.object(sys, 'argv', argv):
            step.main()

    def test_controller_options_and_original_settings(self):
        self.prepare()
        expected = settings()
        names = [
            'Digital',
            'DualShock',
            'Tap 1 Digital',
            'Tap 1 DualShock',
            'Tap 2 Digital',
            'Tap 2 DualShock',
        ]
        expected['interact']['variables'][1] = {
            'id': 55,
            'address': '0x50000040',
            'name': 'Controller / Multitap',
            'type': 'list',
            'defaultval': 0,
            'persist': True,
            'options': [{'value': i, 'name': names[i]} for i in (0, 1, 2, 4, 3, 5)],
        }
        self.assertEqual((self.out / 'interact.json').read_text(), json.dumps(expected, indent=2) + '\n')
        self.assertEqual(self.menu.read_text(), json.dumps(settings(), indent=2) + '\n')
        for name, text in FILES.items():
            self.assertEqual((self.project / name).read_text(), text, name)
        project = self.out / 'project'
        self.assertEqual((project / 'pocket.sdc').read_text(), FILES['pocket.sdc'])
        self.assertEqual((project / 'joypad_pad_table.vhd').read_text(), FILES['joypad_pad_table.vhd'])
        qsf = (project / 'apf_top.qsf').read_text()
        self.assertIn('-name SEED 5\n', qsf)
        self.assertIn('-name NUM_PARALLEL_PROCESSORS 1\n', qsf)
        for name in (
            'joypad_pocket_tap.vhd',
            'joypad_pocket_tap_ds.vhd',
            'psx_pocket_tap_inputs.sv',
            'psx_pocket_tap_inputs_ds.sv',
        ):
            self.assertEqual(qsf.count(f'"{name}"'), 1)
            self.assertTrue((project / name).read_text().endswith((step.RTL / name).read_text()))
        self.assertIn('entity joypad_tap4_pad is', (project / 'joypad_pocket_tap_ds.vhd').read_text())
        self.assertIn('.dock_tap(tap_snapshot[36:34])', (project / 'save-states/core_top.sv').read_text())
        self.assertIn(
            'joypad4.KeyStart <= pad4_input(15);',
            (project / 'save-states/psx_mister_psx_top_resource.vhd').read_text(),
        )
        self.assertIn('snac1 => snacPort1, snac2 => snacPort2', (project / 'joypad_card1.vhd').read_text())

    def test_explicit_build_options(self):
        self.prepare('--seed', '7', '--jobs', '2', '--extra-hold')
        project = self.out / 'project'
        qsf = (project / 'apf_top.qsf').read_text()
        self.assertIn('-name SEED 7\n', qsf)
        self.assertIn('-name NUM_PARALLEL_PROCESSORS 2\n', qsf)
        self.assertEqual(
            (project / 'pocket.sdc').read_text(),
            FILES['pocket.sdc'] + step.cpu_hold_sdc('pocket_cpu_hold_scope.tcl'),
        )
        self.assertTrue((project / 'pocket_cpu_hold_scope.tcl').is_file())
        with self.assertRaises(FileExistsError):
            self.prepare()

    def test_changed_or_ambiguous_menu(self):
        for change in (
            {'id': 20},
            {'address': '0x50000004'},
            {'type': 'list'},
            {'defaultval': 1},
            {'value_off': 1},
            {'value': 2},
            {},
        ):
            items = settings()['interact']['variables']
            items[1].update(change)
            if not change:
                items.append(items[1].copy())
            before = json.dumps(items)
            with self.subTest(change=change), self.assertRaises(ValueError):
                step.menu({'interact': {'variables': items}})
            self.assertEqual(json.dumps(items), before)

    def test_invalid_builds_leave_no_output(self):
        for option in ('--seed', '--jobs'):
            with self.subTest(option=option), redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                self.prepare(option, '0')
        for path, text in [
            ('apf_top.qsf', 'set_global_assignment -name SEED 3\n'),
            ('joypad_card1.vhd', PORTS),
            ('other.sdc', 'set_clock_uncertainty 0.1\n'),
        ]:
            target = self.project / path
            target.write_text(FILES.get(path, '') + text)
            with self.subTest(path=path), self.assertRaises(ValueError):
                self.prepare('--extra-hold')
            self.assertFalse(self.out.exists())
            target.write_text(FILES.get(path, ''))
        (self.project / 'db').mkdir()
        with self.assertRaises(ValueError):
            self.prepare()
        self.assertFalse(self.out.exists())


if __name__ == '__main__':
    unittest.main()
