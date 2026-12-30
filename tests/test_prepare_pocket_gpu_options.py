# SPDX-License-Identifier: GPL-2.0-only
"""Check GPU option encoding and preparation guards with synthetic inputs."""
from copy import deepcopy
from io import StringIO
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import prepare_pocket_gpu_options as gpu  # noqa: E402


def menu_document():
    items = [{'id': i, 'name': f'Other {i}', 'defaultval': i} for i in range(15)]
    items.insert(7, {
        'id': 60, 'address': '0x50000050', 'name': 'Dithering', 'type': 'check',
        'defaultval': 1, 'value_off': 0, 'value': 1, 'persist': True,
    })
    return {'interact': {'magic': 'APF_VER_1', 'variables': items}}


class PocketGPUOptions(unittest.TestCase):
    @unittest.skipUnless(shutil.which('tclsh'), 'requires tclsh')
    def test_margin_by_stage(self):
        with tempfile.TemporaryDirectory() as d:
            work = Path(d)
            scope = 'check.tcl'
            (work / scope).write_text('puts $pocket_cpu_hold_ns\n')
            for tool, target in [('quartus_fit', '0.16'), ('quartus_sta', '0.08'), ('quartus_map', '0.08')]:
                with self.subTest(tool=tool):
                    script = f'set ::TimeQuestInfo(nameofexecutable) {tool}\n' + gpu.cpu_hold_sdc(scope)
                    result = subprocess.run(
                        ['tclsh'], input=script, cwd=work, capture_output=True, text=True, check=True
                    )
                    self.assertEqual(result.stderr, '')
                    self.assertEqual(result.stdout.strip(), target)

    def test_setup_program_is_repeatable_and_fits_the_rom(self):
        template = (gpu.RTL / 'psx_perspective.sv.in').read_text()
        rtl = gpu.assemble(template)
        self.assertEqual(rtl, gpu.assemble(template))
        words = [line.strip() for line in rtl.splitlines() if line.strip().startswith('code[')]
        self.assertTrue(0 < len(words) <= 512)
        for n, line in enumerate(words):
            self.assertTrue(line.startswith(f"code[{n}] = 16'h"))
        self.assertTrue(words[-1].endswith('// ACCEPT'))
        self.assertNotIn('/*OPCODES*/', rtl)
        self.assertNotIn('/*ROM*/', rtl)
        with self.assertRaises(ValueError):
            gpu.assemble(rtl)

    def test_only_dithering_changes_and_original_remains_default(self):
        base = [(0, 'Off'), (1, 'Original'), (3, 'Smooth')]
        for perspective in (False, True):
            with self.subTest(perspective=perspective):
                document = menu_document()
                expected = deepcopy(document)
                choices = base.copy()
                if perspective:
                    choices.extend((value + 4, name + ' + Perspective') for value, name in base)
                expected['interact']['variables'][7] = {
                    'id': 60, 'address': '0x50000050', 'type': 'list', 'persist': True,
                    'name': 'Dithering / Perspective' if perspective else 'Dithering',
                    'defaultval': 1, 'options': [{'value': v, 'name': n} for v, n in choices],
                }
                self.assertEqual(gpu.menu(document, perspective), expected)
                self.assertTrue(all(len(name) <= 23 for _, name in choices))

    def test_rejects_changed_menu_layout_or_encoding(self):
        for change in ({'id': 0}, {'id': 61}, {'address': '0x50000054'}, {'type': 'list'},
                       {'defaultval': 0}, {'value_off': 1}, {'value': 3}):
            document = menu_document()
            document['interact']['variables'][7].update(change)
            before = deepcopy(document)
            with self.subTest(change=change), self.assertRaises(ValueError):
                gpu.menu(document, True)
            self.assertEqual(document, before)
        document = menu_document()
        document['interact']['variables'].pop()
        with self.assertRaises(ValueError):
            gpu.menu(document, False)

    def test_video_tag_requires_exactly_one_pixel_bus(self):
        for name in ('video_dpx', 'videoout_dpx'):
            bus = f'{name} : out std_logic_vector(17 downto 0)'
            widened = bus.replace('17', '18')
            self.assertEqual(gpu.smooth_bus(bus), widened)
            for changed in (widened, bus + '\n' + bus):
                with self.subTest(changed=changed), self.assertRaises(ValueError):
                    gpu.smooth_bus(changed)

    def test_output_inside_source_and_compiled_projects_fail_before_copying(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / 'source'
            project = source / 'project'
            project.mkdir(parents=True)
            settings = source / 'interact.json'
            with self.assertRaisesRegex(ValueError, 'outside'):
                gpu.prepare(source, project / 'out', settings, 5, 1, False, False)
            output = Path(tmp) / 'out'
            for marker in ('db', 'output_files'):
                (project / marker).mkdir()
                with self.subTest(marker=marker), self.assertRaisesRegex(ValueError, 'clean'):
                    gpu.prepare(source, output, settings, 5, 1, False, False)
                self.assertFalse(output.exists())
                (project / marker).rmdir()

    def test_cli_defaults_and_opt_ins(self):
        argv = ['prepare', 'source', 'out', '--interact', 'settings']
        options = ['--seed', '7', '--jobs', '2', '--extra-hold', '--perspective']
        for flags, expected in [([], (5, 1, False, False)),
                                (['--perspective'], (5, 1, False, True)),
                                (options, (7, 2, True, True))]:
            with self.subTest(flags=flags), patch.object(sys, 'argv', argv + flags):
                with patch.object(gpu, 'prepare') as prepare:
                    gpu.main()
                prepare.assert_called_once_with(Path('source'), Path('out'), Path('settings'), *expected)
        for option in ('--seed', '--jobs'):
            with self.subTest(option=option), patch.object(sys, 'argv', argv + [option, '0']):
                with patch.object(sys, 'stderr', StringIO()), self.assertRaises(SystemExit) as error:
                    gpu.main()
                self.assertEqual(error.exception.code, 2)


if __name__ == '__main__':
    unittest.main()
