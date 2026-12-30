#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Wrap the GPU at its command bus. The prepared RTL and translation stay unchanged."""

from pathlib import Path
import re, sys

sim = Path(sys.argv[1])
src = (sim / 'gpu.v').read_text()
# Match the reference RAM models, which have permanently enabled CS.
assert src.count('.cs_a(') == src.count('.cs_b(') == 2
src, n = re.subn(r"    \.cs_[ab]\(1'b1\),\n", "", src)
assert n == 4
(sim / 'gpu-sim.v').write_text(src)
gpu = src[src.index('module gpu\n') :]
head = gpu[: gpu.index(');')]
pins = re.findall(r'\b(input|output)\s+(?:\[\d+:\d+\]\s+)?(\w+)', head)
conn = set(
    'clk2x clk2xindex clk1x ce reset bus_addr bus_datawrite bus_write bus_stall texturefilter paceon notexture vram_dout_ready vram_busy vram_burstcnt vram_rd vram_we errorpoly errorgpu errorfifo'.split()
)
links = []
for mode, port in pins:
    name = port.lower()
    if name in conn:
        val = name
        conn.remove(name)
    elif mode == 'output':
        continue
    elif name == 'clkvid':
        val = 'clk1x'
    elif name == 'vram_dout':
        val = "64'h8421842184218421"
    elif name == 'ditheroff':
        val = "1'b1"
    else:
        val = "'0"
    links.append(f'    .{port}({val})')
assert not conn, conn
wrapper = Path('handshake.sv.in').read_text().replace('/*ports*/', ',\n'.join(links))
(sim / 'handshake.sv').write_text(wrapper)
