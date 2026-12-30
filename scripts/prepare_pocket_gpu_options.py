#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Apply GPU fixes and optional picture settings to a fresh v0.6.5 release tree.

Use the unmodified project/ and repo/ of the corresponding source archive.
The original sources are never overwritten. The new controls reuse the
existing Dithering address and keep its default (console dithering).
"""

import argparse
import json
from pathlib import Path
import re
import shutil

import prepare_pocket_gpu_projection as uv
from prepare_pocket_gpu_mark import compact_mark
from prepare_pocket_gpu_rom import assemble

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / 'rtl' / 'pocket'


def replace(text, old, new):
    if text.count(old) != 1:
        raise ValueError('Expected one v0.6.5 anchor: ' + old[:90])
    return text.replace(old, new)


def large_draws(text):
    """Bound progress extensions for large textured polygons in v0.6.5."""
    marker = "   signal wdLfsr"
    text = replace(
        text,
        marker,
        """   -- pocket-large-draw: track actual textured pixels issued by
   -- PROCPIXELS. Preserve a hard limit even if broken logic keeps
   -- issuing pixels forever. No change to normal rasterization.
   signal wdTexel, wdProgress : std_logic := '0';
   signal wdExtra : unsigned(1 downto 0) := "00";
"""
        + marker,
    )
    reset = "            earlyRd <= '0'; -- gpu-poly-early-reset:"
    text = replace(
        text,
        reset,
        """            wdTexel <= '0'; wdProgress <= '0'; wdExtra <= "00";
"""
        + reset,
    )
    low = "            pipeline_new         <= '0';"
    text = replace(text, low, low + "\n            wdTexel <= '0';")
    high = "                        pipeline_texture     <= rec_texture;"
    text = replace(text, high, high + "\n                        wdTexel <= rec_texture;")
    idle = "               wdLfsr <= (others => '0'); wdSat <= '0';"
    text = replace(
        text,
        idle,
        idle
        + """
               wdProgress <= '0'; wdExtra <= "00";""",
    )
    return replace(
        text,
        """               if (wdLfsr = x"80000") then wdSat <= '1'; end if;""",
        """
               -- Terminal state shifts back to zero on the next edge.
               -- Require a textured pixel in this window to grant another.
               if (wdLfsr = x"80000") then
                  wdProgress <= '0';
                  if ((wdProgress = '1' or wdTexel = '1') and wdExtra /= "11") then
                     wdExtra <= wdExtra + 1;
                  else
                     wdSat <= '1';
                  end if;
               else
                  wdProgress <= wdProgress or wdTexel;
               end if;""",
    )


def clip(a, b):
    a = replace(
        a,
        '      REPRODUCIBLEGPUTIMING: in  std_logic;',
        "      paceOn               : in  std_logic := '1'; -- pocket-turbo-clip\n      REPRODUCIBLEGPUTIMING: in  std_logic;",
    )
    needle = "   xStartC <= xStart(43 downto 32) and signed'(11 downto 0 => not xStart(43));"
    a = replace(
        a,
        needle,
        """   -- Shorten only invisible work. The row bases in CALCLINE and the
   -- pixel counter must use the same starting coordinate. Keep the
   -- original read origin and length for blending and mask tests.
   process (clk2x) begin
      if rising_edge(clk2x) then
         if (state = IDLE) then clipFast <= not paceOn; end if;
      end if;
   end process;
   clipLeft <= al_b(clipFast = '1' and xStart(43 downto 32) < to_integer(drawingAreaLeft));
   rowHidden <= al_b(clipLeft = '1' and xEnd(43 downto 32) <= to_integer(drawingAreaLeft));
   xStartC <= signed(resize(drawingAreaLeft,12))
      when clipLeft = '1' and rec_transparency = '0' and DrawPixelsMask = '0' else
      xStart(43 downto 32) and signed'(11 downto 0 => not xStart(43));""",
    )
    a = replace(
        a,
        '   signal xStartC, xNx ',
        '''   signal clipFast            : std_logic := '0';
   signal clipLeft, rowHidden : std_logic;
   signal xStartC, xNx ''',
    )
    a = replace(
        a,
        '                  xStop <= xEnd(43 downto 32);',
        '''                  -- xStop is exclusive, the drawing area inclusive.
                  if (clipFast = '1' and xEnd(43 downto 32) > to_integer(drawingAreaRight)) then
                     xStop <= signed(resize(drawingAreaRight,12)) + 1;
                  else
                     xStop <= xEnd(43 downto 32);
                  end if;''',
    )
    needle = "if (xEnd(43 downto 32) <= 0) then"
    if a.count(needle) != 2:
        raise ValueError('expected two synchronized skip tests')
    a = a.replace(needle, "if (xEnd(43 downto 32) <= 0 or rowHidden = '1') then")
    b = replace(
        b,
        '   igpu_poly : entity work.gpu_poly\n   port map\n   (',
        '   igpu_poly : entity work.gpu_poly\n   port map\n   (\n      paceOn               => paceOn, -- pocket-turbo-clip',
    )
    # Do not route the clipped span start through the pixel incrementer.
    a = replace(
        a,
        """   process (all) variable a : signed(11 downto 0); variable ld : std_logic; begin
      ld := al_b(state = PREPARELINE);
      for i in 0 to 11 loop a(i) := (ld and xStartC(i)) or (not ld and xPos(i)); end loop;
      xNx <= a + signed'('0' & not ld);
   end process;""",
        """   -- Only advancing an active span needs a carry chain. A clipped
   -- first column goes directly to the right boundary comparison.
   xNx <= xStartC when state = PREPARELINE else xPos + 1;""",
    )
    same_edge = "xStart(43 downto 32) = xEnd(43 downto 32)"
    if a.count(same_edge) != 2:
        raise ValueError('Expected two empty span comparisons')
    a = a.replace(same_edge, "xLong(43 downto 32) = xShort(43 downto 32)")
    return a, b


# Cancel aborted pixel strobes and palette transactions, but complete tag invalidations.
EDITS = (
    (
        "gpu-recip/gpu_poly.vhd",
        "            dreqHold <= '0';\n",
        "            -- gpu-abort-pulses: drop the interrupted packet's one-clock strobes\n"
        "            drawModeNew <= '0';\n"
        "            textPalNew <= '0';\n"
        "            pipeline_new <= '0';\n",
        "            wdTexel <= '0'; wdProgress <= '0'; wdExtra <= \"00\";\n",
    ),
    (
        "gpu-tag-lookahead/gpu_pixelpipeline.vhd",
        "            stage1_valid   <= '0';\n",
        "            -- gpu-abort-pulses: flush stage 2 and the saved stall input\n"
        "            stage2_valid   <= '0';\n"
        "            pipeline_stall_1 <= '0';\n"
        "            textPalReq <= '0';\n"
        "            textPalRest <= (others => '0');\n"
        "            -- Generation 1 is reused only after all old tags are cleared.\n"
        "            if (state = CLEARTAGS) then state <= CLEARTAGS; end if;\n",
        "            stage3_valid   <= '0';\n",
    ),
    (
        "gpu-tag-lookahead/gpu_pixelpipeline.vhd",
        "            if (clearCachePalette = '1') then\n",
        "               textPalReq       <= '0';\n",
        "               textPalFetched   <= '0';\n",
    ),
    (
        "save-states/gpu.vhd",
        "               GPUSTAT_ReadyRecCmd    <= '1';\n            end if;\n",
        "            -- GP1(01h) also invalidates the CLUT, including when idle.\n"
        "            if (drawer_reset = '1') then pipeline_clearCachePalette <= '1'; end if;\n",
        "            if (softReset = '1') then\n"
        "               proc_idle              <= '1'; proc_idle_pace <= '1';\n",
    ),
)


def smooth_top(text):
    text = replace(text, 'wire [17:0] video_dpx;', 'wire [18:0] video_dpx;')
    text = replace(
        text,
        '    wire apf_swap=',
        """    // 0 off, 1 original, 3 GPU dithering plus mild output smoothing.
    reg smooth_set=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000050)
        smooth_set<=bridge_wr_data[1]|bridge_wr_data[9]|bridge_wr_data[17]|bridge_wr_data[25];
    (* async_reg="true", preserve, dont_merge *) reg [1:0] smooth_sync=2'b00;
    reg smooth_frame=1'b0;
    always @(posedge video_rgb_clock) begin
        smooth_sync<={smooth_sync[0],smooth_set};
        if (psx_vblank) smooth_frame<=smooth_sync[1];
    end
    wire apf_swap=""",
    )
    return replace(
        text,
        '.dpx_in(video_dpx),',
        '.dpx_in(video_dpx[17:0]), .rgb555(video_dpx[18]), .smooth_frame(smooth_frame),',
    )


def smooth_bus(text):
    # Tag the pixel in the same clock and pipeline stage as the RGB word.
    # The stock video_fb24 signal is qualified with fast mode and unsuitable.
    text, n = re.subn(
        r'((?:videoout|video)_dpx +: out std_logic_vector\()17 downto 0\)', r'\g<1>18 downto 0)', text
    )
    if n != 1:
        raise ValueError('Unexpected video pixel bus')
    return text


def smooth_source(text):
    # Carry the actual read format along with pixelData. A mid-line depth
    # change can precede the end of the pixel that was already being read.
    marker = '   signal pixelData_R         : std_logic_vector'
    text = replace(text, marker, "   signal smooth555           : std_logic := '0';\n" + marker)
    for state in ('READ16', 'READ24_0', 'READ24_8', 'READ24_16', 'READ24_24'):
        marker = '                     when ' + state + ' =>\n'
        flag = (
            (
                'not (videoout_settings.render24 or (videoout_settings.GPUSTAT_VerRes and '
                'videoout_settings.GPUSTAT_VertInterlace))'
            )
            if state == 'READ16'
            else "'0'"
        )
        text = replace(text, marker, marker + f'                        smooth555 <= {flag};\n')
    return replace(
        smooth_bus(text),
        '                        videoout_dpx(17)    <=',
        """                        -- Bit 18 is set only for a drawn progressive RGB555 pixel.
                        -- The existing full-bus clear covers blanking, overlays, and fast forward marks.
                        videoout_dpx(18) <= smooth555 and not (videoout_settings.GPUSTAT_ColorDepth24 or videoout_settings.render24
                                              or (videoout_settings.GPUSTAT_VerRes and videoout_settings.GPUSTAT_VertInterlace));
                        videoout_dpx(17)    <=""",
    )


def smooth_lines(text):
    text = replace(
        text,
        '    input wire [23:0] rgb_in,',
        """    input wire rgb555, smooth_frame,
    input wire [23:0] rgb_in,""",
    )
    text = replace(
        text,
        '    wire pic_px=',
        """    // Keep auto-crop, CRC, and interlaced data completely on the raw path.
    wire [23:0] display_rgb;
    psx_pocket_smooth smooth_output (
        .clk(clk), .ce(ce), .active(active && !blank && !os_line && !dispblank),
        .enabled(smooth_frame), .rgb555(rgb555 && !dpx_in[16]),
        .source_rgb(rgb_in), .display_rgb(display_rgb));
    wire pic_px=""",
    )
    text = replace(text, ': rgb_in;   // vo-deint2', ': display_rgb;   // vo-deint2')
    return replace(text, "24'h0 : rgb_in;", "24'h0 : display_rgb;")


def add_smooth(files, qsf, project):
    files['save-states/core_top.sv'] = smooth_top(files['save-states/core_top.sv'])
    for path in ('save-states/psx_mister_psx_top_resource.vhd', 'dma-fresh-gate/psx_top.vhd'):
        files[path] = smooth_bus(files[path])
    files['save-states/gpu.vhd'] = smooth_bus((project / 'save-states/gpu.vhd').read_text())
    output = 'pal-line-rate/gpu_videoout_async.vhd'
    files[output] = smooth_source((project / output).read_text())
    for path, transform in (
        ('../repo/references/PSX_MiSTer/rtl/gpu_videoout.vhd', smooth_bus),
        ('../repo/rtl/pocket/psx_apf_video_wide.sv', smooth_lines),
    ):
        # Keep all upstream files intact and add project-local variants.
        dest = Path(path).name
        files[dest] = transform((project / path).read_text())
        qsf = replace(qsf, '"' + path + '"', '"' + dest + '"')
    files['psx_pocket_smooth.sv'] = (RTL / 'psx_pocket_smooth.sv').read_text()
    files['pocket.sdc'] = (
        (project / 'pocket.sdc').read_text()
        + """
# smooth display: one level to the first stage of the video synchronizer.
set_false_path -to [get_registers {*|smooth_sync[0]}]
"""
    )
    line = 'set_global_assignment -name SYSTEMVERILOG_FILE "psx_apf_video_wide.sv" -library work'
    return replace(qsf, line, line.replace('psx_apf_video_wide.sv', 'psx_pocket_smooth.sv') + '\n' + line)


def menu(document, perspective):
    items = document['interact']['variables']
    if len(items) != 16 or len({i['id'] for i in items}) != 16:
        raise ValueError('Unexpected release menu')
    (dither,) = [v for v in items if v['id'] == 60 and v['address'] == '0x50000050']
    if dither['type'] != 'check' or (
        dither['defaultval'],
        dither.get('value_off'),
        dither.get('value'),
    ) != (1, 0, 1):
        raise ValueError('Dithering setting has changed')
    del dither['value_off'], dither['value']
    dither.update(
        name='Dithering',
        type='list',
        options=[
            {'value': 0, 'name': 'Off'},
            {'value': 1, 'name': 'Original'},
            {'value': 3, 'name': 'Smooth'},
        ],
    )
    if perspective:
        dither['name'] = 'Dithering / Perspective'
        dither['options'] += [
            dict(value=v, name=n)
            for v, n in [
                (4, 'Off + Quad perspective'),
                (5, 'Original + Quad perspective'),
                (7, 'Smooth + Quad perspective'),
            ]
        ]
    return document


def cpu_hold_sdc(scope):
    # Tighten the router's target without changing the reported margin.
    return (
        '\nset pocket_cpu_hold_ns 0.08\n'
        '# The router gets 80 ps more margin. TimeQuest still checks the\n'
        '# ordinary extra 80 ps on top of derived device uncertainty.\n'
        'if {$::TimeQuestInfo(nameofexecutable) eq "quartus_fit"} {\n'
        '    set pocket_cpu_hold_ns 0.16\n'
        '}\n'
        f'source "{scope}"\n'
    )


def prepare(source, out, settings, seed, jobs, extra_hold, perspective):
    if source.resolve() in out.resolve().parents:
        raise ValueError('Put output outside the input tree')
    project = source / 'project'
    if (project / 'db').exists() or (project / 'output_files').exists():
        raise ValueError('Use a clean release project')
    document = menu(json.loads(settings.read_text()), perspective)
    top = 'save-states/core_top.sv'
    wrapper = 'save-states/psx_mister_psx_top_resource.vhd'
    main = 'dma-fresh-gate/psx_top.vhd'
    gpu = 'save-states/gpu.vhd'
    poly = 'gpu-recip/gpu_poly.vhd'
    video = 'pal-line-rate/gpu_videoout_async.vhd'
    files = {p: (project / p).read_text() for p in (top, wrapper, main, poly)}
    qsf = (project / 'apf_top.qsf').read_text()
    qsf = replace(qsf, '-name SEED 3\n', f'-name SEED {seed}\n')
    qsf = replace(qsf, '-name NUM_PARALLEL_PROCESSORS 8\n', f'-name NUM_PARALLEL_PROCESSORS {jobs}\n')
    qsf = add_smooth(files, qsf, project)
    files[video] = compact_mark(files[video])
    files[poly], files[gpu] = clip(large_draws(files[poly]), files[gpu])

    if extra_hold:
        # Optionally tighten setup-independent hold checks on the related
        # CPU clocks using the repository's original, additive policy.
        constraints = files['pocket.sdc']
        if constraints.count('derive_clock_uncertainty') != 1 or any(
            re.search(r'^\s*(?:set|remove)_clock_uncertainty\b', path.read_text(), re.M)
            for path in source.rglob('*.sdc')
        ):
            raise ValueError('Unexpected clock uncertainty in the source project')
        scope = 'pocket_cpu_hold_scope.tcl'
        files[scope] = (ROOT / 'scripts' / scope).read_text()
        files['pocket.sdc'] = constraints + cpu_hold_sdc(scope)

    if perspective:
        files[poly] = uv.poly(files[poly])
        files[gpu] = uv.gpu(files[gpu])
        files[wrapper] = uv.wrapper(files[wrapper])
        files[top] = uv.top(files[top])
        files['pocket.sdc'] = uv.sdc(files['pocket.sdc'])
        qsf = uv.qsf(qsf)
        files['psx_perspective.sv'] = assemble((RTL / 'psx_perspective.sv.in').read_text())
        files['psx_uv_ratio.sv'] = (RTL / 'psx_uv_ratio.sv').read_text()
    files['apf_top.qsf'] = qsf

    # Keep the incoming line endings for the unmodified pipeline source.
    data = {name: value.encode('utf8') for name, value in files.items()}
    for name, before, patch, after in EDITS:
        text = data[name] if name in data else (project / name).read_bytes()
        newline = b'\r\n' if b'\r\n' in text else b'\n'
        anchor = (before + after).encode('ascii').replace(b'\n', newline)
        if text.count(anchor) != 1:
            raise ValueError(f'Unexpected reset branch in {name}')
        update = (before + patch + after).encode('ascii').replace(b'\n', newline)
        data[name] = text.replace(anchor, update)

    shutil.copytree(source, out)
    for path, content in data.items():
        (out / 'project' / path).write_bytes(content)
    (out / 'interact.json').write_text(json.dumps(document, indent=2) + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='0.6.5 source root containing project/ and repo/')
    parser.add_argument('output', type=Path, help='new folder for the generated project and menu')
    parser.add_argument('--interact', type=Path, required=True, help='original 0.6.5 interact.json')
    parser.add_argument('--seed', type=int, default=5)
    parser.add_argument('--jobs', type=int, default=1)
    parser.add_argument(
        '--extra-hold', action='store_true', help='require 80 ps more hold margin on CPU clocks'
    )
    parser.add_argument(
        '--perspective',
        action='store_true',
        help='include the optional projective UV engine and menu entries',
    )
    args = parser.parse_args()
    if args.seed < 1 or args.jobs < 1:
        parser.error('Seed and job count must be positive')
    prepare(
        args.source, args.output, args.interact, args.seed, args.jobs, args.extra_hold, args.perspective
    )


if __name__ == '__main__':
    main()
