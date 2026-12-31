# SPDX-License-Identifier: GPL-2.0-only
"""Check that staging is fail-closed without a release source archive."""

from hashlib import sha256
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import prepare_gpu_rows as rows


class RowProject(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.source, self.out = root / "source", root / "out"
        project = self.source / "project"
        self.qsf = project / "apf_top.qsf"
        self.poly = project / rows.POLY
        self.parent = project / rows.GPU
        for name in (self.poly, self.parent):
            name.parent.mkdir(parents=True)
        self.parent.write_text("original")
        self.poly.write_text(
            "            end case;\n         \n         end if;\n         \n      end if;\n"
            "   end process;\n\n\nend architecture;"
        )
        self.qsf.write_text(
            "".join(
                f'set_global_assignment -name VHDL_FILE "{name}" -library work\n'
                for name in (rows.GPU, rows.POLY)
            )
            + "set_global_assignment -name SEED 7\nset_global_assignment -name NUM_PARALLEL_PROCESSORS 8\n"
        )

    def test_no_overwrite_or_nesting(self):
        for dest in (self.source, self.source.parent, self.source / "more"):
            with self.assertRaisesRegex(ValueError, "outside"):
                rows.prepare(self.source, dest)
        self.assertFalse((self.source / "more").exists())

    def test_unknown_polygon(self):
        with self.assertRaisesRegex(ValueError, "Unknown polygon"):
            rows.prepare(self.source, self.out)
        self.assertFalse(self.out.exists())

    def test_reject_changed_project(self):
        self.qsf.write_text(self.qsf.read_text() * 2)
        with self.assertRaisesRegex(ValueError, "assignments"):
            rows.prepare(self.source, self.out)
        self.assertFalse(self.out.exists())

    def test_guard_only(self):
        before = self.poly.read_bytes()
        original_settings = self.qsf.read_bytes()
        with patch.object(rows, "KNOWN", {sha256(before).hexdigest()}):
            with self.assertRaisesRegex(ValueError, "SEED"):
                rows.prepare(self.source, self.out, seed=0)
            with self.assertRaisesRegex(ValueError, "processor|NUM_PARALLEL_PROCESSORS"):
                rows.prepare(self.source, self.out, jobs=-1)
            rows.prepare(self.source, self.out, seed=5, jobs=1)
            project = self.out / "project"
            self.assertEqual((project / rows.GPU).read_bytes(), self.parent.read_bytes())
            self.assertIn("pipeline_new <= '0';", (project / rows.POLY).read_text())
            settings = (project / self.qsf.name).read_text()
            self.assertIn("SEED 5\n", settings)
            self.assertIn("NUM_PARALLEL_PROCESSORS 1\n", settings)
            with self.assertRaisesRegex(ValueError, "already applied"):
                rows.prepare(self.out, self.source.parent / "again")
        self.assertEqual(self.poly.read_bytes(), before)
        self.assertEqual(self.qsf.read_bytes(), original_settings)


if __name__ == "__main__":
    unittest.main()
