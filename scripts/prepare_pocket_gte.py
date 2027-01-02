#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Build a separate GTE test project from the combined 0.6.5 source.

No changes to the release sources or the ordinary build. See sim/pocket/gte/README.md
for prerequisites and the missing features of this experimental target.
"""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile

import prepare_pocket_gte_wiring as wiring

RTL = Path(__file__).resolve().parents[1] / 'rtl/pocket/gte'
BLOCKS = (
    'psx_zip_z.sv',
    'psx_projected_fifo.sv',
    'psx_vertex_sampler.sv',
    'psx_vertex_shader.sv',
    'psx_uv_ratio.sv',
)
OLD_SHADER = 'project/psx_perspective.sv'
# SHA-256 of (sorted path, NUL, raw SHA-256 of contents) for all project and
# repo inputs except the unused quad shader, which has two implementations.
# Pin each input to its own output. The second pair includes the registered
# SDRAM-ready signal from #50, which changes only save-states/core_top.sv.
PROJECTS = {
    '797c2056e8ef4a02b2297be283103992eac5b6ac782a5a4b683e4f4d30f1661c':
        '21fc491a981b9e7a2dc97a2ce8f206fb0b7084a29a76b999798959a47016c1f2',
    '135af6dfc5e05c0f9008b86648a606b332a54b5a53ede8079c843552d69ab421':
        'f64c3f2aeb355e4d5efac60c1f29781badc5ac31a753c1373a154238085f5325',
}
MENU = 'c4547778506eabcdafb2bd0f18bdc6231cbbe6e01f32470a230b3019e7bf582f'


def fingerprint(tree):
    paths = []
    for name in ('project', 'repo'):
        directory = tree / name
        if directory.is_symlink() or not directory.is_dir():
            raise ValueError('Missing clean ' + name + ' directory')
        for path in directory.rglob('*'):
            if path.is_symlink() or not (path.is_dir() or path.is_file()):
                raise ValueError('Unexpected file type: ' + str(path))
            if path.is_file():
                paths.append(path.relative_to(tree).as_posix())
    digest = hashlib.sha256()
    for rel in sorted(paths):
        if rel != OLD_SHADER:
            digest.update(rel.encode() + b'\0' + hashlib.sha256((tree / rel).read_bytes()).digest())
    return digest.hexdigest()


def menu(data):
    if hashlib.sha256(data).hexdigest() != MENU:
        raise ValueError('Need the combined 0.6.5 multitap and GPU menu')
    doc = json.loads(data)
    entries = doc['interact']['variables']
    settings = {item['id']: item for item in entries}
    # No Analogizer, SNAC or fast forward. Keep the default positions and all
    # six controller choices. Platform menu defaults are indices, not payloads.
    entries.remove(settings[62])
    for key in (63, 64):
        settings[key]['options'] = settings[key]['options'][:4]
    dither = settings[60]
    base = dither['options'][:3]
    dither['options'] = base.copy()
    for bits, caption in [(4, ' + GTE textures'), (12, ' + GTE + edges')]:
        for option in base:
            dither['options'].append({'value': option['value'] | bits, 'name': option['name'] + caption})
    for item in entries:
        options = item.get('options', [])
        if len(options) > 16 or any(len(x['name']) > 23 for x in [item] + options):
            raise ValueError('Pocket menu limits exceeded')
    return (json.dumps(doc, indent=2) + '\n').encode()


def prepare(source, output):
    source = source.resolve(strict=True)
    if output.is_symlink() or output.exists() or source in output.resolve().parents:
        raise ValueError('Choose a new output directory outside the input tree')
    expected = PROJECTS.get(fingerprint(source))
    if not (source / OLD_SHADER).is_file() or expected is None:
        raise ValueError('Need the clean combined 0.6.5 sources, seed 5 and one worker')
    settings = menu((source / 'interact.json').read_bytes())
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as temporary:
        staged = Path(temporary) / 'prepared'
        project = staged / 'project'
        shutil.copytree(source / 'project', project, ignore=shutil.ignore_patterns('psx_perspective.sv'))
        shutil.copytree(source / 'repo', staged / 'repo')
        for name in ('LICENSE', 'THIRD_PARTY_NOTICES.md'):
            shutil.copyfile(source / name, staged / name)
        shutil.copytree(source / 'licenses', staged / 'licenses')
        for block in BLOCKS:
            shutil.copyfile(RTL / block, project / block)
        wiring.projection(project)
        wiring.transport(project)
        wiring.raster(project)
        wiring.resources(project)
        wiring.constraints(project)
        (staged / 'interact.json').write_bytes(settings)
        if fingerprint(staged) != expected:
            raise ValueError('The generated sources differ from the tested project')
        staged.rename(output)
    return expected


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='clean output from the combined preparation steps')
    parser.add_argument(
        'output', type=Path, help='new directory for the separate test project and interact.json'
    )
    args = parser.parse_args()
    digest = prepare(args.source, args.output)
    print('GTE test project', args.output, digest)
