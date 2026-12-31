# SPDX-License-Identifier: GPL-2.0-only
"""Synthetic checks for the optional GTE build. No release archive needed."""

import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
import prepare_pocket_gte as gte


class GtePreparation(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.src = self.root / 'source'
        for key in ('project', 'repo'):
            (self.src / key).mkdir(parents=True)
        (self.src / gte.OLD_SHADER).write_text('quad')
        (self.src / 'project/apf_top.qsf').write_text('test')
        (self.src / 'repo/base.v').write_text('test')

    def test_excluded_quad_only(self):
        original = gte.fingerprint(self.src)
        (self.src / gte.OLD_SHADER).write_text('another schedule')
        self.assertEqual(original, gte.fingerprint(self.src))
        for name in ('project/apf_top.qsf', 'repo/base.v'):
            path = self.src / name
            path.write_text('modified')
            self.assertNotEqual(original, gte.fingerprint(self.src))
            path.write_text('test')
        (self.src / 'project/other.sv').touch()
        self.assertNotEqual(original, gte.fingerprint(self.src))

    def test_refuse_existing_or_nested_output(self):
        for out in (self.src, self.src / 'new', self.root):
            with self.assertRaisesRegex(ValueError, 'outside'):
                gte.prepare(self.src, out)
        self.assertFalse((self.src / 'new').exists())

    def test_refuse_unrelated_sources(self):
        with self.assertRaisesRegex(ValueError, 'clean combined'):
            gte.prepare(self.src, self.root / 'new')
        self.assertFalse((self.root / 'new').exists())
        with self.assertRaisesRegex(ValueError, 'multitap and GPU'):
            gte.menu(b'{}')

    def test_unique_anchors(self):
        for data in ('', 'abcabc'):
            with self.assertRaises(ValueError):
                gte.wiring.change(data, 'abc', 'x')
        self.assertEqual(gte.wiring.after('abc', 'b', 'x'), 'abxc')
        self.assertEqual(gte.wiring.before('abc', 'b', 'x'), 'axbc')

    def test_controls_and_defaults(self):
        def choice(key, values, default):
            return {
                'id': key,
                'name': 'Setting',
                'defaultval': default,
                'options': [{'value': i, 'name': str(i)} for i in values],
            }

        original = [
            choice(60, [0, 1, 3, 4, 5, 7], 1),
            choice(55, [0, 1, 2, 4, 3, 5], 0),
            choice(62, [0, 1], 0),
            choice(63, [0, 1, 2, 3, 5, 4], 2),
            choice(64, [0, 1, 2, 3, 5, 4], 2),
        ]
        data = json.dumps({'interact': {'variables': original}}).encode()
        with patch.object(gte, 'MENU', hashlib.sha256(data).hexdigest()):
            entries = json.loads(gte.menu(data))['interact']['variables']
        self.assertEqual([i['id'] for i in entries], [60, 55, 63, 64])
        self.assertEqual(entries[1], original[1])
        self.assertEqual([i['value'] for i in entries[0]['options']], [0, 1, 3, 4, 5, 7, 12, 13, 15])
        self.assertEqual(entries[0]['options'][entries[0]['defaultval']]['value'], 1)
        for stick in entries[2:]:
            self.assertEqual(stick['defaultval'], 2)
            self.assertEqual([i['value'] for i in stick['options']], [0, 1, 2, 3])


if __name__ == '__main__':
    unittest.main()
