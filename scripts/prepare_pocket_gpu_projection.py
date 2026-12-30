# SPDX-License-Identifier: GPL-2.0-only
"""Route the projective UV engine through the existing polygon pipeline."""


def one(s, a, b):
    if s.count(a) != 1:
        raise ValueError('version mismatch ' + a[:50])
    return s.replace(a, b)


def gpu(s):
    i = s.index('   igpu_poly : entity work.gpu_poly')
    end = s.index('   );', i)
    q = s[i:end]
    q = one(
        q,
        'textureFilter        => textureFilter,',
        """textureFilter        => "00",
      quad_enable          => textureFilter(0),""",
    )
    q = one(q, 'pipeline_stall       =>', 'stall_in             =>')
    return s[:i] + q + s[end:]


def poly(s):
    s = one(
        s,
        '      pipeline_stall       : in  std_logic;',
        """      stall_in             : in  std_logic;
      quad_enable          : in  std_logic;""",
    )
    s = one(s, '      REQUESTTEXTURE,', '      REQUESTTEXTURE,\n      QUAD_SETUP,')
    s = one(
        s,
        '   signal cse_gradDiff :',
        """   component psx_perspective is
      port (
         clk, reset, ce, clear, enable : in std_logic;
         load_pos, load_uv : in std_logic;
         corner : in std_logic_vector(1 downto 0);
         position : in std_logic_vector(23 downto 0);
         texture_uv : in std_logic_vector(15 downto 0);
         busy, active : out std_logic;
         start_row, step : in std_logic;
         first_x : in std_logic_vector(9 downto 0);
         first_y : in std_logic_vector(8 downto 0);
         hold, use_uv : out std_logic;
         u, v : out std_logic_vector(7 downto 0)
      );
   end component;
   signal pipeline_stall, quad_busy, quad_hold, quad_use, quad_start, quad_step, quad_clear : std_logic;
   signal quad_u, quad_v : std_logic_vector(7 downto 0);
   signal cse_gradDiff :""",
    )
    s = one(
        s,
        '   -- poly-core: the core vertex,',
        """   -- Pause pixel issue, every gradient and both edge walkers together.
   -- The projection pipeline has its own prefetch before the first dot.
   pipeline_stall <= stall_in or (quad_hold and al_b(state = PROCPIXELS));
   quad_start <= al_b(state = PREPARELINE);
   quad_step <= al_b(state = PROCPIXELS) and pfGo;
   quad_clear <= al_b(state = IDLE);
   homography : psx_perspective
      port map (clk => clk2x, reset => reset, ce => ce, clear => quad_clear,
         enable => quad_enable, load_pos => vertexWritePos, load_uv => vertexWriteUV,
         corner => vertexWrite, position => positionInput, texture_uv => fifo_data(15 downto 0),
         busy => quad_busy, active => open, start_row => quad_start, step => quad_step,
         first_x => std_logic_vector(xStartC(9 downto 0)),
         first_y => std_logic_vector(to_signed(yCoord, 12)(8 downto 0)),
         hold => quad_hold, use_uv => quad_use, u => quad_u, v => quad_v);

   -- poly-core: the core vertex,""",
    )
    a = s.index('               when REQUESTTEXTURE =>')
    b = s.index('               when ISSUE_READ1 =>', a)
    body = one(
        s[a:b],
        'state    <= ISSUE;',
        """if (rec_quad = '1' and quad_enable = '1') then
                           state <= QUAD_SETUP;
                        else
                           state <= ISSUE;
                        end if;""",
    )
    body += """
               when QUAD_SETUP =>
                  if (wdSat = '0') then
                     if (quad_busy = '1') then state <= QUAD_SETUP;
                     else state <= ISSUE;
                     end if;
                  end if;

"""
    s = s[:a] + body + s[b:]
    return one(
        s,
        """                        pipeline_u           <= work_U(19 downto 12);
                        pipeline_v           <= work_V(19 downto 12);""",
        """                        if quad_use = '1' then
                           pipeline_u <= unsigned(quad_u);
                           pipeline_v <= unsigned(quad_v);
                        else
                           pipeline_u <= work_U(19 downto 12);
                           pipeline_v <= work_V(19 downto 12);
                        end if;""",
    )


def wrapper(s):
    s = one(
        s,
        '    dither_off : in',
        """    perspective_on : in std_logic := '0';
    dither_off : in""",
    )
    return one(s, 'textureFilter => "00",', """textureFilter => '0' & perspective_on,""")


def top(s):
    mark = '    psx_mister_psx_top_resource psx ('
    return one(
        s,
        mark,
        """    // The same menu uses bit 2 for optional projective UV on large quads.
    // The GPU samples the synchronized bit at the last UV of a packet.
    reg quad_menu=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000050)
        quad_menu<=bridge_wr_data[2]|bridge_wr_data[10]|bridge_wr_data[18]|bridge_wr_data[26];
    (* async_reg="true", preserve, dont_merge *) reg [1:0] quad_cdc=2'b00;
    always @(posedge clk2x) quad_cdc<={quad_cdc[0],quad_menu};
    wire perspective_on=quad_cdc[1];
    psx_mister_psx_top_resource psx (.perspective_on(perspective_on),""",
    )


def sdc(s):
    if 'quad_cdc' in s:
        raise ValueError('Existing Quad perspective timing constraint')
    return (
        s
        + """
# Bound only the asynchronous menu level into the first synchronizer flop.
# The second stage and all logic it drives retain full synchronous timing.
set_max_delay 13.0 -from [get_registers {*|quad_menu}] -to [get_registers {*|quad_cdc[0]}]
set_min_delay -13.0 -from [get_registers {*|quad_menu}] -to [get_registers {*|quad_cdc[0]}]
"""
    )


def qsf(s):
    if 'psx_perspective' in s:
        raise ValueError('Duplicate Quad perspective source')
    return (
        s
        + """
set_global_assignment -name SYSTEMVERILOG_FILE "psx_uv_ratio.sv" -library work
set_global_assignment -name SYSTEMVERILOG_FILE "psx_perspective.sv" -library work
"""
    )
