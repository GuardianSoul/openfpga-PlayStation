#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Run the multitap and SIO regression against the smaller GTE build."""

import argparse
import json
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'scripts'))
import prepare_pocket_gte as gte


def run(combined, prepared, checkout, card):
    sys.path.insert(0, str(checkout / 'scripts'))
    import run_pocket_multitap as tap

    # The normal multitap test expects the 16 settings of the full build.
    # Validate both menus and check that exactly one entry was removed.
    original = combined / 'interact.json'
    tap.check_menu(original)
    full = original.read_bytes()
    expected = gte.menu(full)

    def check_alternate(path):
        if path.read_bytes() != expected:
            raise ValueError('Unexpected GTE menu')

        def by_id(data):
            settings = json.loads(data)['interact']['variables']
            items = {v['id']: v for v in settings}
            if len(items) != len(settings):
                raise ValueError('Duplicate setting')
            return items

        old, new = by_id(full), by_id(expected)
        if len(new) != 15 or set(new) != set(old) - {62}:
            raise ValueError('Expected only Analogizer removed')
        if any(new[k] != old[k] for k in new if k not in (60, 63, 64)):
            raise ValueError('Unexpected change outside rendering and stick shortcuts')
        print('PASS GTE menu, 15 entries with identical multitap options', flush=True)

    with tempfile.TemporaryDirectory() as work, patch.object(tap, 'check_menu', check_alternate):
        tap.run(prepared, Path(work), [], card)
    print('PASS controller regression')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('combined', type=Path)
    parser.add_argument('prepared', type=Path)
    parser.add_argument('--tap', type=Path, default=ROOT, help='multitap checkout if separate')
    parser.add_argument('--card-switch', action='store_true')
    args = parser.parse_args()
    run(args.combined.resolve(), args.prepared.resolve(), args.tap.resolve(), args.card_switch)
