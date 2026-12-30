#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath -e "${1:?Provide the prepared build directory}")
stock=$(realpath -e "${2:?Provide the released project directory}/pal-line-rate/gpu_videoout_async.vhd")
support=$(cd "$here/../../.." && pwd)
p=$src/project
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
# Keep the original entity, only rename it to distinguish the two instances.
python3 - "$stock" <<'PY'
from pathlib import Path
import sys
s=Path(sys.argv[1]).read_text()
s=s[s.rindex('library IEEE;',0,s.index('entity gpu_videoout_async is')):]
assert s.count('entity gpu_videoout_async is')==1
Path('reference.vhd').write_text(s.replace('gpu_videoout_async','reference_videoout'))
PY
opts=(--std=08 -frelaxed)
ghdl -a "${opts[@]}" --work=altera_mf "$support"/sim/reference/altera_mf_altsyncram_model.vhd
ghdl -a "${opts[@]}" --work=mem "$p/dpram-sdp/pocket_dpram_sdp.vhd"
ghdl -a "${opts[@]}" "$p"/{fill-display/pGPU,dpram-sdp/pocket_dpram_sdp,dpram-sdp/sources/1/gpu_dither}.vhd \
  "$here/bridge.vhd" "$p/pal-line-rate/gpu_videoout_async.vhd" reference.vhd "$here/tb_format.vhd"
ghdl -r "${opts[@]}" tb_format --ieee-asserts=disable
