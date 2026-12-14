"""Resolve tools from PATH or this project's optional local installs."""
from pathlib import Path
import os
import shutil

ROOT = Path(__file__).resolve().parents[1]
# Local tool installs live under build/, which a worktree (.claude/worktrees/NAME) does not have: also look in the
# main checkout it belongs to, or in PSX_POCKET_DATA.
BASES = [ROOT] + ([Path(os.environ['PSX_POCKET_DATA'])] if os.environ.get('PSX_POCKET_DATA') else []) + \
        ([ROOT.parents[2]] if ROOT.parent.name == 'worktrees' and ROOT.parents[1].name == '.claude' else [])


def find_tool(name):
    found = shutil.which(name)
    if found:
        return found
    locations = {
        'iverilog': 'build/tools/iverilog/bin/iverilog',
        'vvp': 'build/tools/iverilog/bin/vvp',
        'ghdl': 'build/tools/ghdl/ghdl-mcode-6.0.0-ubuntu24.04-x86_64/bin/ghdl',
        # Quartus Standard 25.1 in its default per-user place (ROOT / an absolute path is that path).
        'quartus_sh': str(Path.home() / 'altera/25.1std/quartus/bin/quartus_sh'),
        'tclsh': str(Path.home() / 'altera/25.1std/quartus/bin/tclsh'),
        'verilator': 'build/tools/oss-cad-suite/bin/verilator',
    }
    if name in locations:
        for base in BASES:
            candidate = base / locations[name]
            if candidate.is_file() and os.access(candidate, os.X_OK):
                return str(candidate)
    return None
