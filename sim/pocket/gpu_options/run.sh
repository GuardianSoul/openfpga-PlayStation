#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Run against the generated release project, without modifying build inputs.
set -euo pipefail
input=$(realpath -e "${1:?Specify the directory containing project/ and repo/}")
cd "$(dirname "$0")"
repo=$(realpath -e ../../..)
src="$input/project"
out=$(mktemp -d)
echo "Simulation directory: $out"
sim="$out/translated"
run() {
    local log="$out/$1.log"
    shift
    "$@" >"$log" 2>&1 || { tail -n 24 "$log" >&2; exit 1; }
}
smooth() {
    local top=$1
    shift
    run "$top" iverilog -g2012 -s "$top" -o "$out/$top.vvp" "$src/psx_pocket_smooth.sv" "$@" "../$top.sv"
    vvp "$out/$top.vvp" | tee "$out/$top.txt"
    grep -q '^PASS ' "$out/$top.txt"
}
sed 's/module psx_apf_video_wide /module psx_apf_video_stock /' \
    "$input/repo/rtl/pocket/psx_apf_video_wide.sv" > "$out/stock.sv"
smooth tb_pocket_smooth
smooth tb_pocket_smooth_video "$out/stock.sv" "$src/psx_apf_video_wide.sv"
uv=()
mode=basic
if [[ -e "$src/psx_perspective.sv" ]]; then
    mode=projection
    uv=("$src/psx_perspective.sv" "$src/psx_uv_ratio.sv")
    run uv-build verilator --cc --exe --build -j 1 -Wall --top-module psx_perspective --Mdir "$out/uv" \
        -CFLAGS '-std=c++17' "${uv[@]}" "$PWD/../tb_psx_perspective.cpp"
    "$out/uv/Vpsx_perspective"
    uv+=(-DPOCKET_UV)
fi
run translate python3 -B translate.py "$input" "$repo" "$sim"
python3 -B harness.py "$sim"
run rtl verilator --cc -j 1 --top-module handshake --Mdir "$out/obj" \
    --max-num-width 131072 -Wno-fatal -Wno-PINMISSING -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
    "$sim/gpu-sim.v" "$PWD/simip.sv" "$repo/sim/reference/mister_memory_models.sv" \
    "$input/repo/references/Laxer3a_PSX/hdlGPU/rtl/dual_clock_fifo.sv" \
    "$src/config-cdc/video/psx_video_config_cdc.sv" "${uv[@]}" "$sim/handshake.sv" \
    --exe -CFLAGS '-std=c++17' "$PWD/test.cpp"
run build make -C "$out/obj" -f Vhandshake.mk -j1 Vhandshake
"$out/obj/Vhandshake" "$mode"
