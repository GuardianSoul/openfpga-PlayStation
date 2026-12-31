# SPDX-License-Identifier: GPL-2.0-only
"""Changes to *generated* VHDL and SystemVerilog in the 0.6.5 GTE test project.

Keep the original source locations for the CPU, SDRAM controller and GPU.
Only prepare_pocket_gte.py should call these functions, on a checked private
copy. The final project hash also covers the unchanged files.
"""


def change(text, old, new):
    if text.count(old) != 1:
        raise ValueError("Expected exactly one occurrence of " + repr(old[:100]))
    return text.replace(old, new)


def after(text, anchor, extra):
    return change(text, anchor, anchor + extra)


def before(text, anchor, extra):
    return change(text, anchor, extra + anchor)


def projection(project):
    """Observe projected coordinates before truncation and carry the tag beside the CPU data."""
    path = project / "gte-mac-ram/GTERegs.sv"
    text = path.read_text()
    text = before(
        text, '\tinput         i_clk,\n', '    input wire vertex_busy, output wire [24:0] vertex_meta,\n'
    )
    text = before(
        text,
        'endmodule\n',
        """\

psx_projected_fifo capture (
    .clk(i_clk), .ce(i_ce), .reset(!i_nRst), .busy(vertex_busy),
    .cpu_write(i_WritReg), .wr_addr(i_regID), .rd_addr(i_readRegID),
    .push_z(p_wb.pushZ), .push_x(p_wb.pushX), .push_y(p_wb.pushY),
    .h(H), .z(gteWR.OTZV), .fraction(gteWR.MAC0[15:12]),
    .clipped(|gteWR.updateFlags[2:1]), .meta(vertex_meta)
);
""",
    )
    path.write_text(text)

    path = project / "gte-mac-ram/GTEEngine.sv"
    text = path.read_text()
    text = before(text, '\tinput         i_clk,\n', '    output wire [24:0] vertex_meta,\n')
    text = after(
        text,
        'PocketGTERegs GTERegs_inst (\n',
        '    .vertex_busy(o_executing), .vertex_meta(vertex_meta),\n',
    )
    path.write_text(text)

    path = project / "psx/psx_top/gte-multicycle/laxer_mister_adapter.sv"
    text = path.read_text()
    text = before(text, '    input wire gte_readEna,\n', '    output reg [15:0] gte_depth,\n')
    text = change(
        text,
        '    PocketGTEEngine engine(\n',
        """\
    wire [24:0] vertex_meta;
    wire [9:0] coded;
    psx_zip_z #(.BITS(10)) pack_depth(
        .z(vertex_meta[15:0]), .present(vertex_meta[24]), .clipped(1'b0),
        .encoded(coded), .stored(10'b0), .valid(), .depth()
    );
    PocketGTEEngine engine(
        .vertex_meta(vertex_meta),
""",
    )
    text = change(
        text,
        '        if (!reset && ce && gte_readEna) gte_readData <= asynchronous_read;\n',
        """\
        if (reset) gte_depth <= 0;
        else if (ce && gte_readEna) begin
            gte_readData <= asynchronous_read;
            gte_depth <= {(|coded) ? {vertex_meta[23:21],vertex_meta[19:17]} : 6'b0, coded};
        end
""",
    )
    path.write_text(text)

    path = project / "psx/psx_top/gte-adapter/gte.vhd"
    text = path.read_text()
    text = after(
        text,
        '      gte_readAddr         : in  unsigned(5 downto 0);\n',
        '      gte_depth            : out std_logic_vector(15 downto 0);\n',
    )
    text = after(
        text,
        '            gte_readAddr : in std_logic_vector(5 downto 0);\n',
        '            gte_depth : out std_logic_vector(15 downto 0);\n',
    )
    text = before(
        text,
        '        gte_readData=>read_data, gte_readEna=>gte_readEna,\n',
        '        gte_depth=>gte_depth,\n',
    )
    path.write_text(text)

    path = project / "lwlr-bytes/cpu.vhd"
    text = path.read_text()
    text = after(
        text,
        '      gte_readAddr          : out unsigned(5 downto 0);\n',
        """\
      gte_depth             : in  std_logic_vector(15 downto 0);
      mem_depth             : out std_logic_vector(15 downto 0);
""",
    )
    text = before(
        text,
        '   signal executeStalltype             : CPU_EXESTALLTYPE;\n',
        """\
   signal depth_swc2     : std_logic := '0';
   signal depth_held     : std_logic_vector(15 downto 0) := (others => '0');
""",
    )
    text = before(
        text,
        'begin \n',
        """\
   -- SPDX-License-Identifier: GPL-2.0-only
   -- Optional provenance for GTE SXY -> MFC2 -> integer register -> SW.
   subtype gpr_z is std_logic_vector(15 downto 0);
   constant gpr_none : gpr_z := (others => '0');
   type gpr_tags is array (0 to 31) of gpr_z;
   signal gpr_bank1, gpr_bank2 : gpr_tags := (others => gpr_none);
   attribute ramstyle of gpr_bank1 : signal is "MLAB, no_rw_check";
   attribute ramstyle of gpr_bank2 : signal is "MLAB, no_rw_check";
   signal gpr_live : std_logic_vector(31 downto 0) := (others => '0');
   signal gpr_q1, gpr_q2, gpr_result, gpr_wb, gpr_store : gpr_z := gpr_none;
   signal gpr_v1, gpr_v2, gpr_pending, gpr_got : std_logic := '0';
   signal gpr_flush, gpr_clear : std_logic := '1';

   -- Mirror the value1/value2 selections, including the MFC2 delay slot.
   -- The late RAM bypass must shadow any older, tagged register value.
   impure function gpr_operand(src : unsigned(4 downto 0); v : std_logic; q : gpr_z)
      return gpr_z is
   begin
      if src = 0 then
         return gpr_none;
      elsif resultTarget = src and resultWriteEnable = '1' and execute_lastreadCOP = '0' then
         return gpr_result;
      elsif lateReadTarget = src and lateReadBypass = '1' and blockLoadforward = '0' then
         return gpr_none;
      elsif writebackTarget = src and writebackWriteEnable = '1' and blockLoadforward = '0' then
         return gpr_wb;
      elsif v = '1' then
         return q;
      end if;
      return gpr_none;
   end function;

   -- SPDX-License-Identifier: GPL-2.0-only
   -- Committed scratchpad provenance. One word for each aligned CPU word.
   type sc_tags is array (0 to 255) of gpr_z;
   signal sc_ram : sc_tags;
   attribute ramstyle of sc_ram : signal is "M10K, no_rw_check";
   signal sc_walk : unsigned(8 downto 0) := (others => '0');
   signal sc_clear, sc_ready, sc_we, sc_take, sc_equal : std_logic;
   signal sc_sw, sc_lw, sc_prior : std_logic := '0';
   signal sc_wa, sc_recent : std_logic_vector(7 downto 0);
   signal sc_wd, sc_q, sc_forward, sc_word : gpr_z;

""",
    )
    text = after(
        text,
        '   mem_dataWrite     <= mem4_dataWrite;\n',
        """\
   -- SPDX-License-Identifier: GPL-2.0-only
   -- These tags are disposable hints. Kill the pipeline and the shadow file
   -- even when a restore or a trap arrives while the CPU is stalled.
   gpr_flush <= '1' when reset = '1' or SS_reset = '1' or SS_wren_CPU = '1' or
                   SS_wren_SCP = '1' or
                   ss_regs_loading = '1' or ss_regs_load = '1' or exception /= 0 or
                   exceptionNew /= 0 or irqHilo = '1' or irqGte = '1' or dbeHit = '1' or
                   dbeFire = '1' or decodeFlushed = '1' or decodeFetchErr = '1' or
                   decodeException = '1' or exceptionTrap = '1' else '0';

   -- Use the same write edge and port arbitration as the real register file.
   -- Late memory data and restored register data never supply a tag.
   process(clk1x)
      variable w : natural range 0 to 31;
   begin
      if falling_edge(clk1x) then
         w := to_integer(unsigned(regs_address_a));
         if regs_wren_a = '1' then
            gpr_bank1(w) <= gpr_wb;
            gpr_bank2(w) <= gpr_wb;
         end if;
         if gpr_clear = '1' or reset = '1' then
            gpr_live <= (others => '0');
         elsif regs_wren_a = '1' then
            gpr_live(w) <= not (lateReadWrite or ss_regs_load);
         end if;
      end if;
   end process;

   process(clk1x)
      variable left_z, right_z : gpr_z;
   begin
      if rising_edge(clk1x) then
         gpr_clear <= gpr_flush;
         if rf_rd = '1' then
            gpr_q1 <= gpr_bank1(to_integer(unsigned(rf_a1)));
            gpr_q2 <= gpr_bank2(to_integer(unsigned(rf_a2)));
         end if;
         if gpr_flush = '1' then
            gpr_v1 <= '0';
            gpr_v2 <= '0';
            gpr_result <= gpr_none;
            gpr_wb <= gpr_none;
            gpr_store <= gpr_none;
            gpr_pending <= '0';
            gpr_got <= '0';
         elsif ce = '1' then
            if stall = 0 then
               gpr_v1 <= gpr_live(to_integer(unsigned(rf_a1)));
               gpr_v2 <= gpr_live(to_integer(unsigned(rf_a2)));
               left_z := gpr_operand(decodeSource1, gpr_v1, gpr_q1);
               right_z := gpr_operand(decodeSource2, gpr_v2, gpr_q2);

               -- Aligned SW only. SWL/SWR with all four lanes are excluded.
               gpr_store <= gpr_none;
               if decodeOP = 16#2B# and EXEMemWriteEnable = '1' then
                  gpr_store <= right_z;
               end if;

               -- Propagate only explicit identity copies. MFC2 results are
               -- hidden from the next instruction's result-forwarding path.
               gpr_result <= gpr_none;
               gpr_pending <= '0';
               gpr_got <= '0';
               if EXEresultWriteEnable = '1' and EXEresultLoad = '1' and EXEresultTarget /= 0 then
                  if decodeOP = 16#12# and decodeSource1 = 0 and decodeRD(4 downto 2) = 3
                        and EXElastreadCOP = '1' then
                     gpr_pending <= '1';
                     if stallNew3 = '0' and EXEgteLate = '0' and gte_readEna = '1' and
                        gte_readAddr = decode_gte_readAddr then
                        gpr_got <= '1';
                     end if;
                  elsif decodeOP = 0 and decodeShamt = 0 then
                     if decodeFunct = 16#21# or decodeFunct = 16#25# then  -- ADDU, OR
                        if decodeSource1 = 0 then gpr_result <= right_z;
                        elsif decodeSource2 = 0 then gpr_result <= left_z; end if;
                     elsif decodeFunct = 0 and decodeSource1 = 0 then  -- SLL 0
                        gpr_result <= right_z;
                     end if;
                  elsif (decodeOP = 9 or decodeOP = 16#0D#) and decodeImmData = 0 then
                     gpr_result <= left_z;  -- ADDIU, ORI
                  end if;
               end if;

               -- Writeback uses the same enabled read as resultData. A read
               -- issued on the GTE's last clock is repeated in execute.
               gpr_wb <= gpr_none;
               if sc_take = '1' then
                  gpr_wb <= sc_word;
               elsif resultWriteEnable = '1' and resultTarget /= 0 and
                     executeException = '0' and executeReadEnable = '0' then
                  if gpr_pending = '1' and execute_lastreadCOP = '1' then
                     if execute_gteLate = '1' then
                        if gte_readEna = '1' and gte_readAddr = execute_gte_readAddr then
                           gpr_wb <= gte_depth;
                        end if;
                     elsif gpr_got = '1' then
                        gpr_wb <= depth_held;
                     end if;
                  else
                     gpr_wb <= gpr_result;
                  end if;
               end if;
            elsif executeStalltype = EXESTALLTYPE_GTE and gte_readEna = '1' then
               -- The original depth_held and resultData update on this edge.
               gpr_got <= '0';
               if gte_readAddr = execute_gte_readAddr then gpr_got <= '1'; end if;
            end if;
         end if;
      end if;
   end process;

   -- SPDX-License-Identifier: GPL-2.0-only
   -- Clear all words after reset or a state write. No CPU stall is needed.
   -- Exceptions cancel in-flight provenance but preserve committed words.
   sc_clear <= reset or SS_reset or SS_wren_CPU or SS_wren_SCP or ss_regs_loading or ss_regs_load;
   sc_ready <= sc_walk(8) and not sc_clear;
   sc_wa <= std_logic_vector(sc_walk(7 downto 0)) when sc_ready = '0' else scratchpad_address_a;
   sc_we <= '1' when sc_ready = '0' or
                      (ce = '1' and scratchpad_wren_a /= "0000") else '0';

   -- Follow the accepted physical byte writes. Every unqualified write
   -- invalidates its word, including KSEG0 aliases and isolated-cache writes.
   sc_wd <= mem_depth when sc_ready = '1' and sc_sw = '1' and
                executeMemWriteEnable = '1' and executeReadEnable = '0' and
                executeMemWriteAddr(31 downto 10) = 16#7E000# and
                scratchpad_wren_a = "1111" and cop0_SR(16) = '0' and
                gpr_flush = '0' and executeException = '0' and SS_rden_SCP = '0'
            else gpr_none;

   -- Read on the address calculation edge. The real byte banks use clk2x
   -- after this edge. Forward a colliding write explicitly, so the value
   -- returned by the tag RAM in mixed-port read-during-write is irrelevant.
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         if sc_we = '1' then
            sc_ram(to_integer(unsigned(sc_wa))) <= sc_wd;
         end if;
         if ce = '1' and stall = 0 then
            sc_q <= sc_ram(to_integer(EXEMemAddr(9 downto 2)));
            sc_prior <= sc_we;
            sc_recent <= sc_wa;
            sc_forward <= sc_wd;
         end if;
      end if;
   end process;

   process(clk1x)
   begin
      if rising_edge(clk1x) then
         if sc_clear = '1' then
            sc_walk <= (others => '0');
         elsif sc_walk(8) = '0' then
            sc_walk <= sc_walk + 1;
         end if;
         if sc_ready = '0' or gpr_flush = '1' or SS_rden_SCP = '1' then
            sc_lw <= '0';
            sc_sw <= '0';
         elsif ce = '1' and stall = 0 then
            sc_lw <= '0';
            sc_sw <= '0';
            if cop0_SR(16) = '0' and EXEMemAddr(1 downto 0) = "00" then
               if decodeOP = 16#23# and EXEReadEnable = '1' then
                  sc_lw <= '1';
               elsif (decodeOP = 16#2B# or decodeOP = 16#3A#) and EXEMemWriteEnable = '1' then
                  sc_sw <= '1';
               end if;
            end if;
         end if;
      end if;
   end process;

   sc_equal <= '1' when sc_prior = '1' and sc_recent = scratchpad_address_b else '0';
   sc_word <= sc_forward when sc_equal = '1' else sc_q;
   sc_take <= '1' when sc_lw = '1' and sc_ready = '1' and SS_rden_SCP = '0' and
                cop0_SR(16) = '0' and executeReadEnable = '1' and executeGTEReadEnable = '0' and
                executeLoadType = LOADTYPE_DWORD and executeMemWriteEnable = '0' and
                executeReadAddress(31 downto 10) = 16#7E000# and executeReadAddress(1 downto 0) = "00" and
                resultTarget /= 0 and executeException = '0' and gpr_flush = '0'
              else '0';

   -- Follow the enabled GTE read selected by SWC2. Address, privilege,
   -- annulment, exception and byte qualification stay with the real store.
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         if reset = '1' then
            depth_swc2 <= '0';
            depth_held <= (others => '0');
         elsif ce = '1' then
            if stall = 0 then
               if decodeOP = 16#3A# then depth_swc2 <= '1';
               else depth_swc2 <= '0'; end if;
               depth_held <= gte_depth;
            elsif executeStalltype = EXESTALLTYPE_GTE and gte_readEna = '1' then
               depth_held <= gte_depth;
            end if;
         end if;
      end if;
   end process;
   mem_depth <= gpr_store when depth_swc2 = '0' else
                gte_depth when execute_gteLate = '1' else depth_held;
""",
    )
    path.write_text(text)


def transport(project):
    """Follow full-word stores through memory and back through GPU DMA."""
    path = project / "rde-reg/memorymux.vhd"
    text = path.read_text()
    text = before(
        text,
        '      mem_in_writeMask     : in  std_logic_vector(3 downto 0); \n',
        """\
      mem_in_depth         : in  std_logic_vector(15 downto 0);
      ram_depth            : out std_logic_vector(15 downto 0) := (others => '0');
""",
    )
    text = change(
        text,
        '   signal writeFifo_Din          : std_logic_vector(69 downto 0);\n',
        """\
   signal live_depth, selected_depth : std_logic_vector(15 downto 0);
   signal writeFifo_Din          : std_logic_vector(85 downto 0);
""",
    )
    text = change(
        text,
        '   signal writeFifo_Dout         : std_logic_vector(69 downto 0);\n',
        '   signal writeFifo_Dout         : std_logic_vector(85 downto 0);\n',
    )
    text = before(
        text,
        "         if (en_rdw_norm = '1') then ram_dataWrite <= mem_dataWrite;\n",
        """\
         if reset = '1' then
            ram_depth <= (others => '0');
         elsif en_rdw_norm = '1' and mem_rnw = '0' then
            ram_depth <= selected_depth;
         elsif en_rdw_norm = '1' or en_rdw_ss = '1' then
            ram_depth <= (others => '0');
         end if;
""",
    )
    text = change(text, '      DATAWIDTH         => 70,\n', '      DATAWIDTH         => 86,\n')
    text = change(
        text,
        '   writeFifo_Din <= mem_in_writeMask & std_logic_vector(mem_in_reqsize) & std_logic_vector(mem_in_addressData) & mem_in_dataWrite;\n',
        """\
   -- Extend every entry, including untagged and MMIO writes, to keep
   -- FIFO and bypass payloads paired through stalls and DMA priority.
   live_depth <= mem_in_depth when reset = '0' and ce = '1' and mem_in_request = '1' and
                    mem_in_rnw = '0' and mem_in_isData = '1' and mem_in_writeMask = "1111"
                 else (others => '0');
   selected_depth <= writeFifo_Dout(85 downto 70) when writeFifo_Empty = '0' else live_depth;
   writeFifo_Din <= live_depth & mem_in_writeMask & std_logic_vector(mem_in_reqsize) & std_logic_vector(mem_in_addressData) & mem_in_dataWrite;
""",
    )
    path.write_text(text)

    path = project / "spu-voice-sets/psx_core_memory.sv"
    text = path.read_text()
    text = after(
        text,
        '    input  wire  [1:0] ram_cntDMA,\n',
        """\
    input  wire [15:0] ram_depth,
    output wire [15:0] dma_depth,
""",
    )
    text = after(
        text,
        '        // channel 2: main RAM writes\n',
        "        .ch2_depth(ram_dma ? 16'd0 : ram_depth), .vertex_flush(cpu_reset), .dma_depth(dma_depth),\n",
    )
    path.write_text(text)

    path = project / "sdram-step-onehot/psx_sdram_ctrl.sv"
    text = path.read_text()
    text = change(
        text,
        '    output reg          dmafifo_read = 0\n',
        """\
    output reg          dmafifo_read = 0,
    input  wire [15:0]   ch2_depth,
    input  wire         vertex_flush,
    output reg  [15:0]   dma_depth = 0
""",
    )
    text = before(
        text,
        'endmodule\n',
        """\
    // Direct-mapped depth mirror for physical byte addresses below 4 MiB.
    // Zero is invalid. The sideband observes the production CL3 scheduler.
    // No new signals participate in SDRAM control or DMA data selection.
    localparam VERTEX_SUPPORTED = CAS_LATENCY == 3 && OPEN_ROW == 1 && SPU_FIRST == 1;
    reg        vertex_scrub = 1'b1;
    reg [11:0]  vertex_cursor = 0;
    wire       vertex_reset = vertex_flush || init || init_q || !SDRAM_EN;
    wire       vertex_blocked = vertex_scrub || vertex_reset || !VERTEX_SUPPORTED;
    always @(posedge clk) begin
        if (vertex_reset) begin
            vertex_scrub <= 1'b1;
            vertex_cursor <= 0;
        end else if (vertex_scrub) begin
            vertex_cursor <= vertex_cursor + 1'b1;
            if (&vertex_cursor) vertex_scrub <= 1'b0;
        end
    end

    // Capture with the CL3 request address, then with the selected access.
    // ch1 and ch2 share one parked address in this controller. A flush
    // cancels metadata even for an operation left parked across the scrub.
    reg [15:0] vertex_park, vertex_selected;
    reg       vertex_read_armed, vertex_read_live;
    always @(posedge clk) begin
        if (vertex_blocked) begin
            vertex_park <= 0;
            vertex_selected <= 0;
            vertex_read_armed <= 0;
            vertex_read_live <= 0;
        end else begin
            if (after_base && ch2_req) vertex_park <= ch2_depth;
            if (after_base && ch1_req) vertex_read_armed <= 1'b1;
            if (!busy) begin
                vertex_selected <= vertex_park;
                vertex_read_live <= vertex_read_armed;
            end
        end
    end

    // One retirement per word at WRITE hi. Use the current registered
    // address even when the next FIFO word chains on this very edge.
    wire vertex_low = addr[26:22] == 0;
    wire vertex_write = ready && op == OP_WRITE && st_oh[3] && vertex_low && |wbe;
    wire vertex_cpu = !from_fifo && !ch3_write && (&wbe) && addr[1:0] == 0;
    // Adjacent words share a slot. The tag retains the lower word bit.
    wire [11:0] vertex_waddr = vertex_scrub ? vertex_cursor : addr[14:3];
    wire vertex_install = vertex_cpu && |vertex_selected[9:0];
    wire [5:0] vertex_phase = vertex_install ? vertex_selected[15:10] : 6'b0;
    wire [23:0] vertex_wdata = vertex_scrub ? 24'd0 :
                          {addr[21:15], addr[2], vertex_phase, vertex_cpu ? vertex_selected[9:0] : 10'd0};

    // q_v follows an actual READ by one edge. addr is now the registered
    // base even on an immediate row hit. The column adds modulo 256 words.
    wire [7:0] vertex_col = {q_line[5:0], q_first} + {6'b0, q_index};
    wire [11:0] vertex_raddr = {addr[14:12], q_line[7:6], vertex_col[7:1]};
    (* ramstyle = "M10K, no_rw_check" *) reg [23:0] vertex_ram [0:4095];
    reg [23:0] vertex_rd;
    reg [7:0] vertex_tag;
    reg vertex_lookup;
    // The SDRAM scheduler uses consecutive steps 2 and 3, including
    // chained writes. An unrelated untagged store must not evict a
    // vertex just because both words occupy the same mirror index.
    // A valid new vertex may replace the resident one unconditionally.
    wire vertex_probe = ready && op == OP_WRITE && st_oh[2];
    wire vertex_commit = vertex_write && (vertex_install ||
                                          vertex_rd[23:16] == {addr[21:15], addr[2]});
    always @(posedge clk) begin
        if (vertex_scrub || vertex_commit) vertex_ram[vertex_waddr] <= vertex_wdata;
        vertex_rd <= vertex_ram[vertex_probe ? addr[14:3] : vertex_raddr];
        vertex_tag <= {addr[21:15], vertex_col[0]};
        // Ignore mixed-port read-during-write data under all conditions.
        vertex_lookup <= !vertex_blocked && !vertex_write && !vertex_probe && vertex_low &&
                         vertex_read_live && q_v && q_kind == K_DMA && q_index <= q_cnt;
    end

    // The synchronous lookup is aligned with rd_dma[0]. Its comparison
    // and the three remaining shifts arrive with rd_dma[4] / ev_dma_word.
    (* altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *)
    reg [63:0] vertex_pipe;
    always @(posedge clk) begin
        vertex_pipe[15:0] <= vertex_lookup && vertex_rd[23:16] == vertex_tag
                          ? vertex_rd[15:0] : 16'b0;
        vertex_pipe[63:16] <= vertex_pipe[47:0];
    end

    // Mirror the data ring and its simultaneous same-slot forwarding.
    // While scrubbing, old responses drain to zero under the same clocks.
    wire [15:0] vertex_word = vertex_blocked ? 16'b0 : vertex_pipe[63:48];
    (* ramstyle = "MLAB, no_rw_check" *) reg [15:0] vertex_ring [0:15];
    reg [15:0] vertex_head, vertex_forward;
    always @(posedge clk) begin
        if (ev_dma_word) vertex_ring[dma_w] <= vertex_word;
        vertex_head <= vertex_ring[dma_r];
        vertex_forward <= vertex_word;
    end
    always @(posedge clk_base) begin
        if (!x_dma_wr || vertex_blocked) dma_depth <= 0;
        else dma_depth <= dmaq_byp ? vertex_forward : vertex_head;
    end

""",
    )
    path.write_text(text)

    path = project / "dma-chop-hold-all/dma.vhd"
    text = path.read_text()
    text = after(
        text,
        '      dma_reqprocessed     : in  std_logic;\n',
        """\
      dma_depth            : in  std_logic_vector(15 downto 0);
      DMA_GPU_depth        : out std_logic_vector(15 downto 0) := (others => '0');
""",
    )
    text = before(
        text,
        '               dev_write <= dma_data;\n',
        """\
               -- The FIFO is used for SPU. Only channel 2 direct words
               -- can reach the GPU. Discard header, idle and invalid tokens.
               if dma_wr = '1' and activeChannel = 2 and useDataDirect = '1' and toDevice = '1' then
                  DMA_GPU_depth <= dma_depth;
               else DMA_GPU_depth <= (others => '0'); end if;
""",
    )
    path.write_text(text)

    path = project / "dma-fresh-gate/psx_top.vhd"
    text = path.read_text()
    text = before(
        text,
        '      ram_dataWrite         : out std_logic_vector(31 downto 0);\n',
        """\
      ram_depth             : out std_logic_vector(15 downto 0);
      dma_depth             : in std_logic_vector(15 downto 0);
""",
    )
    text = after(
        text,
        '   signal DMA_GPU_readEna        : std_logic;\n',
        '   signal DMA_GPU_depth, gte_depth, mem_depth : std_logic_vector(15 downto 0);\n',
    )
    text = before(
        text, '      dma_data             => dma_data,\n', '      dma_depth            => dma_depth,\n'
    )
    text = before(
        text,
        """\
      DMA_GPU_write        => DMA_GPU_write,\x20\x20\x20
      DMA_GPU_read         => DMA_GPU_read,\x20\x20\x20
""",
        '      DMA_GPU_depth        => DMA_GPU_depth,\n',
    )
    text = before(
        text,
        """\
      DMA_GPU_write        => DMA_GPU_write,\x20\x20\x20
      DMA_GPU_read         => DMA_GPU_read,\x20\x20
""",
        '      DMA_GPU_depth        => DMA_GPU_depth,\n',
    )
    text = before(
        text,
        '      ram_dataWrite        => ram_cpu_dataWrite,\n',
        """\
      ram_depth            => ram_depth,
      mem_in_depth         => mem_depth,
""",
    )
    text = after(
        text,
        '      gte_readAddr      => gte_readAddr, \n',
        """\
      gte_depth         => gte_depth,
      mem_depth         => mem_depth,
""",
    )
    text = after(
        text, '      gte_readAddr         => gte_readAddr, \n', '      gte_depth            => gte_depth,\n'
    )
    path.write_text(text)

    path = project / "save-states/psx_mister_psx_top_resource.vhd"
    text = path.read_text()
    text = after(
        text, "    perspective_on : in std_logic := '0';\n", "    projected_edges : in std_logic := '0';\n"
    )
    text = before(
        text,
        '    ram_dataWrite : out std_logic_vector(31 downto 0);\n',
        """\
    ram_depth : out std_logic_vector(15 downto 0);
    dma_depth : in std_logic_vector(15 downto 0);
""",
    )
    text = change(
        text,
        "        textureFilter => '0' & perspective_on,\n",
        '        textureFilter => projected_edges & perspective_on,\n',
    )
    text = before(
        text,
        '        ram_dataWrite => ram_dataWrite,\n',
        '        ram_depth => ram_depth, dma_depth => dma_depth,\n',
    )
    path.write_text(text)


def raster(project):
    """Keep the ordinary affine path. Use the projected geometry only for a complete match."""
    path = project / "save-states/gpu.vhd"
    text = path.read_text()
    text = after(
        text,
        '      DMA_GPU_readEna      : in  std_logic;\n',
        '      DMA_GPU_depth        : in  std_logic_vector(15 downto 0);\n',
    )
    text = after(
        text,
        '   signal fifoIn_reset              : std_logic; \n',
        """\
   signal depth_din, depth_dout : std_logic_vector(15 downto 0);
   signal full_din, full_dout : std_logic_vector(47 downto 0);
""",
    )
    text = before(
        text,
        '   iSyncFifo_IN: entity mem.SyncFifo\n',
        """\
   -- Keep extension bits in the same FIFO. The data path and count
   -- still advance only with the original full/empty and reset rules.
   full_din <= depth_din & fifoIn_Din;
   depth_dout <= full_dout(47 downto 32);
   fifoIn_Dout <= full_dout(31 downto 0);
""",
    )
    text = change(text, '      DATAWIDTH        => 32,\n', '      DATAWIDTH        => 48,\n')
    text = change(text, '      Din      => fifoIn_Din,     \n', '      Din      => full_din,     \n')
    text = change(text, '      Dout     => fifoIn_Dout,    \n', '      Dout     => full_dout,    \n')
    text = before(
        text,
        '               fifoIn_Din <= bus_dataWrite;\n',
        "               depth_din <= (others => '0');\n",
    )
    text = before(
        text,
        '               fifoIn_Din <= DMA_GPU_write;\n',
        '               depth_din <= DMA_GPU_depth;\n',
    )
    text = change(
        text,
        '      quad_enable          => textureFilter(0),\n',
        """\
      fifo_depth           => depth_dout,
      quad_enable          => textureFilter(0),
      edge_enable          => textureFilter(1),
""",
    )
    path.write_text(text)

    path = project / "gpu-recip/gpu_poly.vhd"
    text = path.read_text()
    text = change(
        text,
        '      quad_enable          : in  std_logic;\n',
        """\
      fifo_depth           : in  std_logic_vector(15 downto 0);
      quad_enable          : in  std_logic;
      edge_enable          : in  std_logic;
""",
    )
    text = change(
        text,
        """\
   component psx_perspective is
      port (
         clk, reset, ce, clear, enable : in std_logic;
         load_pos, load_uv : in std_logic;
         corner : in std_logic_vector(1 downto 0);
         position : in std_logic_vector(23 downto 0);
         texture_uv : in std_logic_vector(15 downto 0);
         busy, active : out std_logic;
""",
        """\
   component psx_vertex_sampler is
      port (
         clk, reset, ce, clear, launch, enabled, quad, second, load_pos : in std_logic;
         corner : in std_logic_vector(1 downto 0);
         fifo_depth : in std_logic_vector(15 downto 0);
         gate_x, gate_y : in std_logic_vector(10 downto 0);
         x0, y0 : in std_logic_vector(11 downto 0);
         ex1, ey1, ex2, ey2 : in std_logic_vector(12 downto 0);
         uv0, uv1, uv2 : in std_logic_vector(15 downto 0);
         eligible, busy : out std_logic;
""",
    )
    text = change(
        text,
        '         u, v : out std_logic_vector(7 downto 0)\n',
        """\
         u, v : out std_logic_vector(7 downto 0);
         span_take : in std_logic;
         span_mode, span_valid, span_idle : out std_logic;
         span_first, span_limit : out std_logic_vector(10 downto 0);
         span_row : out std_logic_vector(8 downto 0)
""",
    )
    text = after(
        text,
        """\
      );
   end component;
""",
        """\
   signal span_mode, span_valid, span_idle : std_logic;
   signal span_first, span_limit : std_logic_vector(10 downto 0);
   signal span_row : std_logic_vector(8 downto 0);
   signal depth_command, depth_eligible, edge_command : std_logic := '0';
   signal span_loaded : std_logic;
   signal color_steep : std_logic := '0';

   -- Preserve the original low 20 bits for all integer geometry.
   -- For a moving Gouraud triangle the two high bits distinguish
   -- negative, ordinary and overbright Q12 light values.
   function shade(value : unsigned(21 downto 0); motion : std_logic) return unsigned is
      variable c : unsigned(7 downto 0);
   begin
      c := value(19 downto 12);
      if motion = '1' then
         if value(21) = '1' then c := x"00";
         elsif value(20) = '1' then c := x"FF";
         end if;
      end if;
      return c;
   end function;
""",
    )
    text = change(text, '      QUAD_SETUP,\n', '      QUAD_SETUP, PHASEROW,\n')
    text = change(
        text,
        """\
   signal dxR                 : unsigned(19 downto 0) := (others => '0');\x20
   -- dyR: gpu-dy-ram entry\x20
   signal dxG                 : unsigned(19 downto 0) := (others => '0');\x20
   -- dyG: gpu-dy-ram entry
   signal dxB                 : unsigned(19 downto 0) := (others => '0');\x20
   -- dyB: gpu-dy-ram entry
   signal dxU                 : unsigned(19 downto 0) := (others => '0');\x20
   -- dyU: gpu-dy-ram entry
   signal dxV                 : unsigned(19 downto 0) := (others => '0');\x20
""",
        """\
   signal dxR                 : unsigned(21 downto 0) := (others => '0');\x20
   -- dyR: gpu-dy-ram entry\x20
   signal dxG                 : unsigned(21 downto 0) := (others => '0');\x20
   -- dyG: gpu-dy-ram entry
   signal dxB                 : unsigned(21 downto 0) := (others => '0');\x20
   -- dyB: gpu-dy-ram entry
   signal dxU                 : unsigned(21 downto 0) := (others => '0');\x20
   -- dyU: gpu-dy-ram entry
   signal dxV                 : unsigned(21 downto 0) := (others => '0');\x20
""",
    )
    text = change(
        text,
        "   signal mulOp1              : unsigned(19 downto 0) := (others => '0');\n",
        "   signal mulOp1              : unsigned(21 downto 0) := (others => '0');\n",
    )
    text = change(
        text,
        """\
   signal work_R              : unsigned(19 downto 0);\x20\x20\x20
   signal work_G              : unsigned(19 downto 0);\x20\x20\x20
   signal work_B              : unsigned(19 downto 0);\x20\x20\x20
   signal work_U              : unsigned(19 downto 0);\x20\x20\x20
   signal work_V              : unsigned(19 downto 0);\x20
""",
        """\
   signal work_R              : unsigned(21 downto 0);\x20\x20\x20
   signal work_G              : unsigned(21 downto 0);\x20\x20\x20
   signal work_B              : unsigned(21 downto 0);\x20\x20\x20
   signal work_U              : unsigned(21 downto 0);\x20\x20\x20
   signal work_V              : unsigned(21 downto 0);\x20
""",
    )
    text = change(
        text,
        """\
           operand : in std_logic_vector(19 downto 0);
           value   : out std_logic_vector(19 downto 0));
   end component;
   type tWork is array(0 to 4) of std_logic_vector(19 downto 0);
""",
        """\
           operand : in std_logic_vector(21 downto 0);
           value   : out std_logic_vector(21 downto 0));
   end component;
   type tWork is array(0 to 4) of std_logic_vector(21 downto 0);
""",
    )
    text = change(
        text,
        '   type tGradRam is array(0 to 15) of unsigned(19 downto 0);\n',
        '   type tGradRam is array(0 to 15) of unsigned(21 downto 0);\n',
    )
    text = change(
        text,
        "   signal gradRead            : unsigned(19 downto 0) := (others => '0');\n",
        "   signal gradRead            : unsigned(21 downto 0) := (others => '0');\n",
    )
    text = change(
        text,
        """\
   signal mulOutP             : signed(32 downto 0);
   signal mulOut              : unsigned(19 downto 0);
""",
        """\
   signal mulOutP             : signed(34 downto 0);
   signal mulOut              : unsigned(21 downto 0);
""",
    )
    text = change(
        text,
        """\
   quad_clear <= al_b(state = IDLE);
   homography : psx_perspective
      port map (clk => clk2x, reset => reset, ce => ce, clear => quad_clear,
         enable => quad_enable, load_pos => vertexWritePos, load_uv => vertexWriteUV,
         corner => vertexWrite, position => positionInput, texture_uv => fifo_data(15 downto 0),
         busy => quad_busy, active => open, start_row => quad_start, step => quad_step,
""",
        """\
   -- A late menu write must never redirect a partially drawn primitive.
   -- An unselected or rejected primitive never asserts span_loaded.
   -- Changing each corner by at most 0.9375 in X and Y can
   -- extrapolate the old color plane. Slopes in [-128,128)
   -- limit that excursion to 240 levels before rounding and
   -- the signed 10.12 accumulator then has enough headroom.
   process(clk2x)
   begin
      if rising_edge(clk2x) then
         if ce = '1' then
            if state = ISSUE then
               color_steep <= '0';
            elsif gradAct = '1' and gradOutIdx < 6 then
               if gradOutQ(31 downto 19) /= 0 and gradOutQ(31 downto 19) /= -1 then
                  color_steep <= '1';
               end if;
            end if;
         end if;
      end if;
   end process;
   span_mode <= edge_command and span_loaded and (not rec_shading or not color_steep);
   quad_clear <= al_b(state = IDLE or state = ISSUE or state = WAITIMING);
   geometry : psx_vertex_sampler
      port map (clk => clk2x, reset => reset, ce => ce, clear => quad_clear,
         launch => al_b(state = SORTVERTICES), enabled => depth_command, quad => rec_quad,
         second => loadSecond, load_pos => vertexWritePos, corner => vertexWrite,
         gate_x => fifo_data(10 downto 0), gate_y => fifo_data(26 downto 16),
         fifo_depth => fifo_depth, x0 => std_logic_vector(to_signed(vt(0).x,12)),
         y0 => std_logic_vector(to_signed(vt(0).y,12)), ex1 => std_logic_vector(eX10),
         ey1 => std_logic_vector(eY10), ex2 => std_logic_vector(eX20), ey2 => std_logic_vector(eY20),
         uv0 => std_logic_vector(vt(0).v) & std_logic_vector(vt(0).u), uv1 => std_logic_vector(vt(1).v) & std_logic_vector(vt(1).u),
         uv2 => std_logic_vector(vt(2).v) & std_logic_vector(vt(2).u), eligible => depth_eligible,
         busy => quad_busy, start_row => quad_start, step => quad_step,
""",
    )
    text = change(
        text,
        '         hold => quad_hold, use_uv => quad_use, u => quad_u, v => quad_v);\n',
        """\
         hold => quad_hold, use_uv => quad_use, u => quad_u, v => quad_v,
         span_take => al_b(state = PHASEROW), span_mode => span_loaded,
         span_valid => span_valid, span_idle => span_idle,
         span_first => span_first, span_limit => span_limit, span_row => span_row);
""",
    )
    text = change(
        text,
        "         if (gradWe = '1') then gradRam(to_integer(gradOutIdx)) <= unsigned(gradOutQ(19 downto 0)); end if;\n",
        "         if (gradWe = '1') then gradRam(to_integer(gradOutIdx)) <= unsigned(gradOutQ(21 downto 0)); end if;\n",
    )
    text = change(
        text,
        '   mulOut  <= unsigned(mulOutP(19 downto 0));\n',
        '   mulOut  <= unsigned(mulOutP(21 downto 0));\n',
    )
    text = change(
        text,
        '   process (all) variable c, d : std_logic_vector(19 downto 0); begin\n',
        '   process (all) variable c, d : std_logic_vector(21 downto 0); begin\n',
    )
    text = change(
        text,
        """\
         c := wkCol(lane) & x"800";
         for i in 0 to 19 loop
""",
        """\
         c := "00" & wkCol(lane) & x"800";
         for i in 0 to 21 loop
""",
    )
    text = change(
        text,
        "   pfLLo <= ('0' & pNext, '0' & pNext, '0' & points);\n",
        "   pfLLo <= (others => '0' & points);\n",
    )
    text = change(
        text,
        '         pfLow(k) <= l + b;\n',
        """\
         -- A line launch excludes LCALC1, so pNext is points - 1 modulo 1024.
         -- Use this lane's existing decrement and discard the line's borrow.
         if k < 2 then
            b := (others => pfNz(k) or lDivGo);
            l := l + b;
            l(10) := l(10) and not lDivGo;
            pfLow(k) <= l;
         else
            pfLow(k) <= l + b;
         end if;
""",
    )
    text = before(
        text,
        """\
         end if;
         if (pfPxEn = '1') then xPos <= xNx; xPosInLeft <= xNxL; xPosInRight <= xNxR; end if; -- held-regs2
""",
        """\
         end if;
         -- Load the integer edges where the original row machinery
         -- expects them. A clipped or exhausted draw emits the stop row.
         if (ce = '1' and reset = '0' and state = PHASEROW) then
            if (span_valid = '1') then
               yCoord <= to_integer(unsigned(span_row));
               if (facing = '1') then
                  xLong(43 downto 32) <= signed('0' & span_first);
                  xShort(43 downto 32) <= signed('0' & span_limit);
               else
                  xLong(43 downto 32) <= signed('0' & span_limit);
                  xShort(43 downto 32) <= signed('0' & span_first);
               end if;
            else
               yCoord <= 512;
               xLong(43 downto 32) <= (others => '0');
               xShort(43 downto 32) <= (others => '0');
            end if;
""",
    )
    text = change(
        text,
        """\
         if (weR = '1') then dxR <= unsigned(gradOutQ(19 downto 0)); end if;
         if (weG = '1') then dxG <= unsigned(gradOutQ(19 downto 0)); end if;
         if (weB = '1') then dxB <= unsigned(gradOutQ(19 downto 0)); end if;
         if (weU = '1') then dxU <= unsigned(gradOutQ(19 downto 0)); end if;
         if (weV = '1') then dxV <= unsigned(gradOutQ(19 downto 0)); end if;
""",
        """\
         if (weR = '1') then dxR <= unsigned(gradOutQ(21 downto 0)); end if;
         if (weG = '1') then dxG <= unsigned(gradOutQ(21 downto 0)); end if;
         if (weB = '1') then dxB <= unsigned(gradOutQ(21 downto 0)); end if;
         if (weU = '1') then dxU <= unsigned(gradOutQ(21 downto 0)); end if;
         if (weV = '1') then dxV <= unsigned(gradOutQ(21 downto 0)); end if;
""",
    )
    text = after(
        text,
        '                     rec_shading       <= fifo_data(28);\n',
        """\
                     edge_command      <= edge_enable;
                     depth_command     <= quad_enable and fifo_data(26) and not fifo_data(25);
""",
    )
    text = change(
        text,
        """\
                        if (rec_quad = '1' and quad_enable = '1') then
                           state <= QUAD_SETUP;
                        else
                           state <= ISSUE;
                        end if;\x20\x20
""",
        '                        state <= ISSUE;\n',
    )
    text = change(
        text,
        '                     else state <= ISSUE;\n',
        '                     else state <= PREPAREHALF;\n',
    )
    text = change(
        text,
        '                  state     <= SORT_ADDR;\n',
        """\
                  -- The GTE unit latches the unsorted edges and UVs here.
                  state <= SORT_ADDR;
""",
    )
    text = change(
        text,
        """\
\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20

                        state <= PREPAREHALF;
""",
        """\
\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20\x20

                        -- Projection starts only for textured triangles. Complete
                        -- all affine products before waiting for the first row.
                        if (quad_busy = '1') then state <= QUAD_SETUP;
                        else state <= PREPAREHALF; end if;
""",
    )
    text = before(
        text,
        "               when PREPAREDECMODE => if (wdSat = '0' or isLine = '1') then state <= PREPAREDECMODE; end if;\n",
        """\
                  if (span_mode = '1') then
                     -- The walker emits both halves in increasing Y order.
                     firsthalf <= '0';
                     secondhalf <= '0';
                     yBound <= 512;
                     decMode <= 0;
                     state <= PHASEROW;
                  end if;

               when PHASEROW =>
                  if (wdSat = '0') then
                     if (span_valid = '1' or span_idle = '1') then state <= PREPARELINE;
                     else state <= PHASEROW; end if;
                  end if;

""",
    )
    text = change(
        text,
        """\
                  if (skip = '1') then
                     state  <= PREPARELINE;
""",
        """\
                  if (skip = '1') then
                     if (span_mode = '1') then state <= PHASEROW; else state <= PREPARELINE; end if;
""",
    )
    text = change(
        text,
        """\
                           state  <= PREPARELINE;
                        else
                           state  <= PREPARELINE;
""",
        """\
                           if (span_mode = '1') then state <= PHASEROW; else state <= PREPARELINE; end if;
                        else
                           if (span_mode = '1') then state <= PHASEROW; else state <= PREPARELINE; end if;
""",
    )
    text = change(
        text,
        """\
                        pipeline_cr          <= work_R(19 downto 12);
                        pipeline_cg          <= work_G(19 downto 12);
                        pipeline_cb          <= work_B(19 downto 12);
""",
        """\
                        pipeline_cr          <= shade(work_R, span_mode and rec_shading);
                        pipeline_cg          <= shade(work_G, span_mode and rec_shading);
                        pipeline_cb          <= shade(work_B, span_mode and rec_shading);
""",
    )
    path.write_text(text)

    path = project / "psx_gpu_work_dsp.sv"
    text = path.read_text()
    text = change(
        text,
        """\
    input wire [19:0] operand,
    output wire [19:0] value
""",
        """\
    input wire [21:0] operand,
    output wire [21:0] value
""",
    )
    text = change(
        text,
        """\
    // A hard load constant at bit20 vanishes in the consumed low20 bits.
    wire [63:0] accumulator;
    assign value = accumulator[19:0];
""",
        """\
    // A hard load constant at bit22 vanishes in the consumed low22 bits.
    wire [63:0] accumulator;
    assign value = accumulator[21:0];
""",
    )
    text = change(
        text,
        """\
    assign value = accumulator[21:0];
    altera_mult_add #(
        .selected_device_family("Cyclone V"),
        .dedicated_multiplier_circuitry("YES"),
        .number_of_multipliers(1), .width_a(20), .width_b(2),
""",
        """\
    assign value = accumulator[21:0];
    altera_mult_add #(
        .selected_device_family("Cyclone V"),
        .dedicated_multiplier_circuitry("YES"),
        .number_of_multipliers(1), .width_a(22), .width_b(2),
""",
    )
    text = change(
        text,
        """\
        .loadconst_value(20), .use_sload_accum_port("YES"),
        .output_register("CLOCK0")
    ) work (
        .dataa(operand), .datab($signed({subtract, 1'b1})), .result(accumulator),
""",
        """\
        .loadconst_value(22), .use_sload_accum_port("YES"),
        .output_register("CLOCK0")
    ) work (
        .dataa(operand), .datab($signed({subtract, 1'b1})), .result(accumulator),
""",
    )
    path.write_text(text)

    path = project / "psx_uv_ratio.sv"
    text = path.read_text()
    text = change(
        text,
        '// Last step of a perspective interpolator.\n',
        '// Last step of a perspective interpolator, isolated arithmetic experiment.\n',
    )
    text = change(
        text,
        """\
    // Combined remainder and quotient. Each bit step consumes the most
    // significant unprocessed dividend bit and appends one quotient bit.
    function automatic [27:0] divide_step(input [27:0] qr, input [19:0] den);
        // With remainder < den the difference is in [-den,den).
        // Bit 20 is its sign despite the unsigned dividend.
        reg [20:0] diff;
        begin
            diff = qr[27:7] - {1'b0,den};
            divide_step = {diff[20] ? qr[26:7] : diff[19:0], qr[6:0], ~diff[20]};
""",
        """\
    // Non-restoring division. After the first trial qr[0] is the
    // previous quotient bit. When zero the stored high part encodes
    // r-den instead of r. In that case add the divisor after doubling.
    // The trial lies in [-den,den) and bit 20 is its sign.
    function automatic [27:0] trial_step(input [27:0] qr, input [19:0] den, input first);
        reg [20:0] diff;
        reg subtract;
        begin
            subtract = first | qr[0];
            diff = qr[27:7] + ({1'b0,den} ^ {21{subtract}}) + {20'b0,subtract};
            trial_step = {diff[19:0],qr[6:0],~diff[20]};
""",
    )
    text = change(
        text,
        """\
            a <= divide_step(qu[i],d[i]);
            b <= divide_step(qv[i],d[i]);
""",
        """\
            a <= trial_step(qu[i],d[i],i==0);
            b <= trial_step(qv[i],d[i],i==0);
""",
    )
    path.write_text(text)


def resources(project):
    """Make room in the separate build. Preserve the memory card and four Dock pad routes."""
    path = project / "save-exp1-pinned/psx_save_exp1.sv"
    text = path.read_text()
    text = change(
        text,
        """\
    output reg  [7:0]  bus_dataRead = 8'd0,
    output reg         trap = 1'b0,
""",
        """\
    output wire  [7:0]  bus_dataRead,
    output wire         trap,
""",
    )
    text = change(
        text, "    output reg         save_mode = 1'b0,\n", '    output wire         save_mode,\n'
    )
    text = change(
        text, "    output reg         cd_freeze = 1'b0,\n", '    output wire         cd_freeze,\n'
    )
    text = change(
        text,
        """\
    output reg  [2:0]  set_sel = 3'd0,
    output reg  [7:0]  set_data = 8'd0,
""",
        """\
    output wire  [2:0]  set_sel,
    output wire  [7:0]  set_data,
""",
    )
    text = change(text, "    output reg         spu_hold = 1'b0,\n", '    output wire         spu_hold,\n')
    text = change(
        text,
        """\
    output reg         spu_ss_rden = 1'b0,
    output reg         spu_ss_wren = 1'b0,
    input  wire [31:0] spu_ss_rdata,
    output reg         spuram_req = 1'b0,
    output reg         spuram_rnw = 1'b1,
""",
        """\
    output wire         spu_ss_rden,
    output wire         spu_ss_wren,
    input  wire [31:0] spu_ss_rdata,
    output wire         spuram_req,
    output wire         spuram_rnw,
""",
    )
    text = change(text, "    output reg         mdec_tap = 1'b0,\n", '    output wire         mdec_tap,\n')
    text = change(
        text,
        """\
    output reg         savestate_start_ack = 1'b0,
    output reg         savestate_start_busy = 1'b0,
    output reg         savestate_start_ok = 1'b0,
    output reg         savestate_start_err = 1'b0,
    input  wire        savestate_load,
    output reg         savestate_load_ack = 1'b0,
    output reg         savestate_load_busy = 1'b0,
    output reg         savestate_load_ok = 1'b0,
    output reg         savestate_load_err = 1'b0,
""",
        """\
    output wire         savestate_start_ack,
    output wire         savestate_start_busy,
    output wire         savestate_start_ok,
    output wire         savestate_start_err,
    input  wire        savestate_load,
    output wire         savestate_load_ack,
    output wire         savestate_load_busy,
    output wire         savestate_load_ok,
    output wire         savestate_load_err,
""",
    )
    text = change(
        text,
        """\
    output reg  [2:0]  disc_set = 3'd0,
    output reg         disc_set_tgl = 1'b0,
    output reg         disc_silent = 1'b0,
""",
        """\
    output wire  [2:0]  disc_set,
    output wire         disc_set_tgl,
    output wire         disc_silent,
""",
    )
    text = change(
        text,
        """\
    output reg  [7:0]  cfg_set = 8'd0,
    output reg         cfg_set_tgl = 1'b0,
""",
        """\
    output wire  [7:0]  cfg_set,
    output wire         cfg_set_tgl,
""",
    )
    text = change(
        text,
        """\
    output reg         overflow_clear = 1'b0
);
    assign savestate_supported = 1'b1;
    assign savestate_addr = SAVE_BASE;
    assign savestate_maxloadsize = SAVE_SIZE;

    // ------------------------------------------------------------------
    // APF side (clk_74a): one request at a time
    // ------------------------------------------------------------------
    reg req_seen_2x = 1'b0, fin_tgl_2x = 1'b0, fin_ok_2x = 1'b0;
    reg start_d = 1'b0, load_d = 1'b0;
    reg req_tgl_74 = 1'b0, req_load_74 = 1'b0;   // request toggle and its kind (held)
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [1:0] s74_fin = 2'b00;
    reg fin_seen_74 = 1'b0;
    reg held_load_74 = 1'b0;   // a load answered in reset, not run yet
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [1:0] held_2x = 2'b00;   // ss-wake-early
    always @(posedge clk2x) held_2x <= {held_2x[0], held_load_74};
    assign trap_force = held_2x[1];
    wire busy_74 = savestate_start_busy || savestate_load_busy || held_load_74;
    always @(posedge clk_74a) begin
        start_d <= savestate_start; load_d <= savestate_load;
        savestate_start_ack <= 1'b0; savestate_load_ack <= 1'b0;
        s74_fin <= {s74_fin[0], fin_tgl_2x};
        if (savestate_start && !start_d) begin
            savestate_start_ack <= 1'b1;   // (a second save while one runs: only acked)
            if (!busy_74 && !refuse) begin
                savestate_start_busy <= 1'b1; savestate_start_ok <= 1'b0; savestate_start_err <= 1'b0;
                req_load_74 <= 1'b0; req_tgl_74 <= !req_tgl_74;
            end else if (!savestate_start_busy) begin
                savestate_start_ok <= 1'b0; savestate_start_err <= 1'b1;
            end
        end else if (savestate_load && !load_d) begin
            savestate_load_ack <= 1'b1;   // (a second load while one runs: only acked)
            if (!busy_74 && !refuse) begin
                savestate_load_busy <= !core_held; held_load_74 <= core_held;
                savestate_load_ok <= core_held; savestate_load_err <= 1'b0;
                req_load_74 <= 1'b1; req_tgl_74 <= !req_tgl_74;
            end else if (!savestate_load_busy && !held_load_74) begin
                savestate_load_ok <= 1'b0; savestate_load_err <= 1'b1;
            end
        end
        if (s74_fin[1] != fin_seen_74) begin
            fin_seen_74 <= s74_fin[1];
            held_load_74 <= 1'b0;
            if (savestate_start_busy) begin
                savestate_start_busy <= 1'b0; savestate_start_ok <= fin_ok_2x; savestate_start_err <= !fin_ok_2x;
            end
            if (savestate_load_busy) begin
                savestate_load_busy <= 1'b0; savestate_load_ok <= fin_ok_2x; savestate_load_err <= !fin_ok_2x;
            end
        end
    end

    // ------------------------------------------------------------------
    // clk2x: request state, bus registers
    // ------------------------------------------------------------------
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [1:0] s2x_req = 2'b00;
    reg want_save = 1'b0, want_load = 1'b0;
    // save-trap-timeout: clk2x of a running core with the trap up and not taken; after the time-out the
    // trap is down and retry_wait runs as a grace for an ACK of a trap taken just before
    // timer-lfsr: the trap's age steps through a 28-bit XNOR LFSR (taps 28, 25); trap_aged is its state after 2^27 steps.
    // It is only read together with trap, which falls in the clock that sees it.
    reg [TRAP_AGE_BITS:0] trap_age = 0;
    wire trap_aged = trap_age == 28'h8000000;   // ss-trap-long: the state after 2^28 - 2 steps (3.96 s)
    generate if (TRAP_AGE_BITS != 27) begin : g_timer_lfsr_width psx_timer_lfsr_constant_is_for_another_width bad(); end endgenerate
    reg trap_tout = 1'b0;
    reg wake_req = 1'b0;   // wake-hold: the running request is a wake's load (no time-out)
    reg wr_d = 1'b0;
    // timer-lfsr2: retry_wait steps through a 17-bit XNOR LFSR (taps 17, 14); timer-zero: from 0 while retry_run is high; RETRY_LAST
    // is its state 65,534 steps after 0 (16'd1 of the first text's 16'hFFFF)
    reg [16:0] retry_wait = 17'd0; reg retry_run = 1'b0;
    localparam [16:0] RETRY_LAST = 17'h1ff80;
    reg [7:0] page_lo = 8'd0; reg [2:0] page_hi = 3'd0;
    reg [11:0] size_pages = 12'd2048;
    // pages, set by the routine before FINISH and held until the next
    // request (read on clk_74a as it is; SDC max delay)
    assign savestate_size = {9'd0, size_pages, 11'd0};
    wire wr_edge = bus_write && !wr_d && (trap || cpu_trap_ctx);   // save-exp1-wrgate (SAVE-12): only the routine writes
    wire reg_area = bus_addr[12] && bus_addr[11] && bus_addr[10:6] == 5'd0;
    wire page_area = bus_addr[12] && !bus_addr[11];

    // Both ROMs in one 1024 x 40 ROM (4 M10K in 256 x 40 mode): entry i
    // holds word i of the first ROM (0x0000-0x0FFF) in bits 31:0 and byte i
    // of the second (0x1C00-0x1FFF) in bits 39:32, so the second ROM takes
    // the bits a 32-bit ROM leaves unused. Read every clock; the byte is
    // picked from the current address like the other sources.
    reg [39:0] rom [0:1023];
    initial if (ROM_HEX != "") $readmemh(ROM_HEX, rom);
    reg [39:0] rom_q = 40'd0;
    always @(posedge clk2x) rom_q <= rom[bus_addr[12] ? bus_addr[9:0] : bus_addr[11:2]];
    wire [7:0] rom2_q = rom_q[39:32];
    wire [7:0] rom1_q = rom_q[8*bus_addr[1:0] +: 8];
    // save-rom-ext: one more M10K (1024 x 8) in the second ROM's window 0x1C00-0x1FFF while rom_bank
    // (SAVE_MODE write bit 1) is set. Read every clock with the second ROM's address bits.
    reg [1:0] rom_bank = 2'b00;   // ss-cd-audio: bit 0 the extension in the window, bit 1 its upper 1 KiB
    wire [7:0] ext_q;
    psx_save_rom_ext #(.HEX(EXT_HEX)) rom_ext (.clk(clk2x), .addr({rom_bank[1], bus_addr[9:0]}), .q(ext_q));
    wire [7:0] page_q;
    // page word cp_word, valid from the second clk2x edge after it is set:
    // aux_req and spuram_req are registered, so a request started on the
    // edge that sets cp_word reaches its consumer when cp_q is valid
    wire [31:0] cp_q;
    reg [8:0] cp_word = 9'd0;      // copy word, SPU RAM word, SPU port address
    wire cp_we;
    reg [31:0] cp_wd;
    // The page as the MiSTer dpram_dif (altsyncram): two behavioural write
    // ports were built from registers (2026-10-18 Fit).
    dpram_dif #(.addr_width_a(11), .data_width_a(8), .addr_width_b(9), .data_width_b(32)) page (
        .clock_a(clk2x), .clken_a(1'b1), .address_a(bus_addr[10:0]), .data_a(bus_dataWrite),
        .wren_a(wr_edge && page_area), .q_a(page_q),
        .clock_b(clk2x), .clken_b(1'b1), .address_b(cp_word), .data_b(cp_wd), .wren_b(cp_we), .q_b(cp_q));

    reg cp_busy = 1'b0;
    // the SPU savestate port is unused (constant outputs)
    reg ss_tgl = 0, ss_wr = 0, ss_seen1 = 0, ss_ack1 = 0, ss_ack2 = 0, ss_ack3 = 0;
    wire ss_busy = ss_tgl != ss_ack3;
    wire ss_store = ss_ack2 != ss_ack3 && !ss_wr;
    reg [8:0] ss_adr_1x = 0;
    assign spu_ss_adr = ss_adr_1x;
    assign spu_ss_wdata = cp_q;
    always @(posedge clk1x) begin
        ss_adr_1x <= cp_word;
        spu_ss_rden <= 0; spu_ss_wren <= 0;
        if (reset_2x || core_reset) begin ss_seen1 <= ss_tgl; ss_ack1 <= ss_tgl; end   // save-core-reset
        else begin
            if (ss_tgl != ss_seen1) begin
                ss_seen1 <= ss_tgl;
                if (ss_wr) spu_ss_wren <= 1; else spu_ss_rden <= 1;
            end
            ss_ack1 <= ss_seen1;
        end
    end
    // save-disc-id
    reg [23:0] disc_id = 24'd0;
    always @(posedge clk1x) if (trackinfo_write) begin
        if (trackinfo_addr == 9'd0) disc_id[23:20] <= trackinfo_data[3:0];
        if (trackinfo_addr == 9'd1) disc_id[19:0] <= trackinfo_data[19:0];
    end
    wire [7:0] disc_id_q = bus_addr[1] ? (bus_addr[0] ? 8'd0 : disc_id[23:16]) : bus_addr[0] ? disc_id[15:8] : disc_id[7:0];
    // save-checksum: rotated sum of the copy engine's buffer words, read at 0x1830-0x1833; bit 31 reads
    // flipped while a load request is open and the card slot has dropped a bridge word
    reg [31:0] cs = 32'd0;
    // the word goes through a register first (cs_w, taken every clk2x, no enable) and is added one clk2x
    // later (cs_v): aux_dout comes from the psram's clock and drives one flop here, never the adder
    reg [31:0] cs_w = 32'd0;
    reg cs_v = 1'b0;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [1:0] s2x_ovf = 2'b00;
    wire [31:0] cs_rd = {cs[31] ^ (want_load && s2x_ovf[1]), cs[30:0]};
    wire [7:0] cs_q = cs_rd[8*bus_addr[1:0] +: 8];
    // Read selects are mutually exclusive, including the legacy aliases.
    wire base_read = reg_area && bus_addr[5:4] == 2'b00;
    wire tap_read = reg_area && bus_addr[5:4] == 2'b01;
    wire high_read = reg_area && bus_addr[5];
    wire mdec_data_read = high_read && bus_addr[2];
    wire disc_id_read = high_read && !bus_addr[2] && bus_addr[3];
    wire checksum_read = high_read && bus_addr[4] && !bus_addr[3] && !bus_addr[2];
    wire status_read = high_read && !bus_addr[4] && !bus_addr[3] && !bus_addr[2];
    wire rom_extension_read = bus_addr[12] && bus_addr[11] && bus_addr[10];
    wire page_read = bus_addr[12] && !reg_area && !rom_extension_read;
    // ss-cd-audio: 0x1840-0x184F (the staging page's unused alias before)
    wire audio_read = bus_addr[12:4] == 9'h184;
    wire [127:0] audio_bytes = {48'd0, 8'h01, 7'd0, cd_audio[64], cd_audio[63:0]};

    reg [7:0] base_status;
    always @(*) case (bus_addr[3:0])
        4'd8:    base_status = {4'd0, timer_flags[3:0]};
        4'd9:    base_status = {4'd0, timer_flags[7:4]};
        4'd10:   base_status = {4'd0, timer_flags[11:8]};
        4'd11:   base_status = {5'd0, disc};
        4'd12:   base_status = {4'd0, cue_busy_s[1], rd_last, rd_seen, spu_quiet};
        default: base_status = {5'd0, want_load, want_save, cp_busy};
    endcase

    wire [127:0] tap_bytes = {cd_state, gpu_ranges};
    // area061-save-readmux: one mux tree; the selects above are mutually exclusive
    reg [7:0] reg_q;
    always @(*) begin
        case (bus_addr[5:4])
            2'b00: reg_q = base_status;
            2'b01: reg_q = tap_bytes[8*bus_addr[3:0] +: 8];
            default:
                if (bus_addr[2])
                    reg_q = !bus_addr[0] ? mdec_q[7:0] : ss_adr_1x[0] ? mdec_q[23:16] : mdec_q[15:8];
                else if (bus_addr[3]) reg_q = disc_id_q;
                else if (bus_addr[4]) reg_q = cs_q;
                else case (bus_addr[1:0])
                    2'd0: reg_q = {6'd0, mdec_q[25:24]};
                    2'd1: reg_q = cfg;   // ss-cfg-hdr: CFG
                    2'd2: reg_q = {7'd0, ss_busy};
                    2'd3: reg_q = {6'd0, disc_wrong, disc_settled};
                    default: reg_q = 8'd0;
                endcase
        endcase
    end

    always @(*) begin
        // area061-exp1-gate: outside the save routine EXP1 reads as an empty port (0xFF, MiSTer psx_top)
        bus_dataRead = !(trap || cpu_trap_ctx) ? 8'hFF
                     : !bus_addr[12] ? rom1_q
                     : rom_extension_read ? (rom_bank[0] ? ext_q : rom2_q)
                     : reg_area ? reg_q : audio_read ? audio_bytes[8*bus_addr[3:0] +: 8] : page_q;
    end

    // ------------------------------------------------------------------
    // copy engine: 512 words between the page and the save buffer
    // ------------------------------------------------------------------
    reg cp_dir = 1'b0;             // 0 page -> buffer, 1 buffer -> page
    reg [1:0] cp_st = 2'd0;
    reg own_req = 1'b0;            // a copy word is on the aux port
    reg up_go = 1'b0;              // a card access is on the aux port
    // save-readout-hold: a bridge read of the save window (the slot's aux read, address bit 20) was on the
    // aux port since the last SPU_HOLD write; read as bit 1 of 0x180C
    reg rd_seen = 1'b0;
    // save-readout-end: a read of the Memory's last page since the last SPU_HOLD write (0x180C bit 2);
    // the cue reader's command in flight, synchronised (bit 3)
    reg rd_last = 1'b0;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg [1:0] cue_busy_s = 2'b00;
    always @(posedge clk2x) cue_busy_s <= {cue_busy_s[0], cue_busy};
    localparam CP_IDLE = 2'd0, CP_AUX = 2'd2;
    // SPU RAM mode: the two halfwords of each word through the SPU's RAM port
    reg sp_hi = 1'b0;
    reg sp_tgl = 1'b0, sp_seen1 = 1'b0, sp_pend = 1'b0, sp_done1 = 1'b0, sp_done2 = 1'b0, sp_done3 = 1'b0;
    reg [15:0] sp_q1 = 16'd0, sp_lo = 16'd0;
    // save-sp-far-edge: sp_q1 as the rising clk2x edge sees it, loaded on the falling edge between
    reg [15:0] sp_qf = 16'd0;
    always @(negedge clk2x) sp_qf <= sp_q1;
    reg [1:0] sp_st = 2'd0;
    localparam SP_WAIT = 2'd2;
    wire sp_done = sp_done3 != sp_done2;
    assign spuram_adr = {page_lo, cp_word, sp_hi, 1'b0};
    assign spuram_wdata = sp_hi ? cp_q[31:16] : cp_q[15:0];
    always @(posedge clk1x) begin
        spuram_req <= 1'b0;
        if (sp_tgl != sp_seen1) begin sp_seen1 <= sp_tgl; spuram_req <= 1'b1; sp_pend <= 1'b1; end
        // done also pulses for the SPU's own accesses: count only ours
        if (spuram_done && sp_pend) begin sp_q1 <= spuram_rdata; sp_done1 <= !sp_done1; sp_pend <= 1'b0; end
        if (core_reset) begin sp_seen1 <= sp_tgl; sp_pend <= 1'b0; spuram_req <= 1'b0; end   // save-core-reset
    end
    // the card goes first when both want the port
    wire up_start  = up_req && !up_go && !own_req;
    wire own_start = cp_st == CP_AUX && !own_req && !up_go && !up_start;

    assign aux_req  = own_req || up_go;
    assign aux_we   = own_req ? !cp_dir : up_we;
    assign aux_addr = own_req ? {1'b1, page_hi, page_lo, cp_word} : up_addr;
    assign aux_din  = own_req ? cp_q : up_din;
    assign up_dout  = aux_dout;
    assign up_done  = up_go && aux_done;

    // page writes of the copy engine: a buffer word, two SPU RAM halfwords
    wire buf_store = own_req && aux_done && cp_dir;
    wire sp_store = sp_st == SP_WAIT && sp_done && spuram_rnw && sp_hi;
    assign cp_we = buf_store || sp_store || ss_store;
    always @(*) cp_wd = cp_st == CP_AUX ? aux_dout : sp_st != CP_IDLE ? {sp_qf, sp_lo} : spu_ss_rdata;

    // save-core-reset
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
    reg [2:0] s2x_core = 3'b000;
    wire core_edge = s2x_core[1] && !s2x_core[2];
    reg cp_stop = 1'b0;            // the copy ends with the buffer word on the aux port
    always @(posedge clk2x) begin
        s2x_core <= {s2x_core[1:0], core_reset};
        s2x_ovf <= {s2x_ovf[0], overflow};   // save-checksum
        cs_w <= cp_dir ? aux_dout : cp_q;
        cs_v <= own_req && aux_done && !reset_2x && !(wr_edge && reg_area && bus_addr[5] && bus_addr[4] && !bus_addr[3] && !bus_addr[2]);
        overflow_clear <= wr_edge && reg_area && !bus_addr[5] && !bus_addr[4] && bus_addr[3:0] == 4'd3 && !bus_dataWrite[2];
        s2x_req <= {s2x_req[0], req_tgl_74};
        sp_done2 <= sp_done1; sp_done3 <= sp_done2;
        ss_ack2 <= ss_ack1; ss_ack3 <= ss_ack2;
        wr_d <= bus_write;
        if (reset_2x) begin
            trap <= 1'b0; want_save <= 1'b0; want_load <= 1'b0; set_sel <= 3'd0; retry_run <= 1'b0; save_mode <= 1'b0; rom_bank <= 2'b00; cd_freeze <= 1'b0;
            cp_busy <= 1'b0; cp_st <= CP_IDLE; own_req <= 1'b0; up_go <= 1'b0;
            trap_age <= 0; trap_tout <= 1'b0;   // save-trap-timeout
            wake_req <= 1'b0;   // wake-hold
            spu_hold <= 1'b0; mdec_tap <= 1'b0; sp_st <= CP_IDLE; disc_silent <= 1'b0; cp_stop <= 1'b0;
            ss_ack2 <= ss_tgl; ss_ack3 <= ss_tgl;
        end else begin
            // a new APF request
            if (s2x_req[1] != req_seen_2x) begin
                req_seen_2x <= s2x_req[1];
                want_load <= req_load_74; want_save <= !req_load_74; trap <= 1'b1;
                wake_req <= req_load_74 && s2x_core[1];   // wake-hold: a load that came in reset (a wake)
            end
            if (retry_run && !(trap_tout && core_paused)) begin
                retry_wait <= {retry_wait[15:0], ~^{retry_wait[16], retry_wait[13]}};
                if (retry_wait == RETRY_LAST) begin
                    retry_run <= 1'b0;
                    if (trap_tout) begin   // save-trap-timeout: no ACK in the grace: the request ends with an error
                        trap_tout <= 1'b0; fin_ok_2x <= 1'b0; fin_tgl_2x <= !fin_tgl_2x; want_save <= 1'b0; want_load <= 1'b0;
                    end else trap <= 1'b1;
                end
            end
            // save-trap-timeout: the trap's age (0 while it is down), held while the core is paused
            trap_age <= !trap ? 0 : (!cpu_trap_ctx && !core_paused && !s2x_core[1] && !wake_req) ? {trap_age[26:0], ~^{trap_age[27], trap_age[24]}} : trap_age;   // ss-trap-hold: not while the CPU runs the routine   // wake-hold: not while the core is held in reset, never for a wake's load
            if (trap && trap_aged) begin trap <= 1'b0; trap_tout <= 1'b1; retry_wait <= 17'd0; retry_run <= 1'b1; end
            if (wr_edge && reg_area && !bus_addr[5] && !bus_addr[4] && bus_addr[3:0] == 4'd14) begin save_mode <= bus_dataWrite[0]; rom_bank <= bus_dataWrite[2:1]; end   // save-rom-ext
            if (wr_edge && reg_area && !bus_addr[5] && !bus_addr[4] && bus_addr[3:0] == 4'd15) cd_freeze <= bus_dataWrite[0];
            if (wr_edge && reg_area && !bus_addr[5] && bus_addr[4] && bus_addr[3:1] == 3'd4) begin
                if (bus_addr[0]) size_pages[11:8] <= bus_dataWrite[3:0];
                else size_pages[7:0] <= bus_dataWrite;
            end
            if (wr_edge && reg_area && !bus_addr[5] && !bus_addr[4]) begin
                set_sel <= bus_addr[3:0] >= 4'd5 && bus_addr[3:0] <= 4'd10 ? bus_addr[2:0] - 3'd4 :
                           bus_addr[3:0] == 4'd13 ? 3'd7 : 3'd0;
                set_data <= bus_dataWrite;
            end
            if (wr_edge && reg_area && !bus_addr[5] && !bus_addr[4]) case (bus_addr[3:0])
                4'd0: if (bus_dataWrite[0] && !cp_busy) begin
                          cp_busy <= 1'b1; cp_dir <= bus_dataWrite[1]; cp_word <= 9'd0; sp_hi <= 1'b0;
                          if (bus_dataWrite[2]) begin
                              sp_st <= SP_WAIT; spuram_rnw <= bus_dataWrite[1]; sp_tgl <= !sp_tgl;
                          end else cp_st <= CP_AUX;
                      end
                4'd1: page_lo <= bus_dataWrite;
                4'd2: page_hi <= bus_dataWrite[2:0];
                4'd3: if (bus_dataWrite[2]) begin
                          trap <= 1'b0; retry_wait <= 17'd0; retry_run <= 1'b1;
                      end else begin
                          fin_ok_2x <= bus_dataWrite[0] && !bus_dataWrite[1];
                          fin_tgl_2x <= !fin_tgl_2x; want_save <= 1'b0; want_load <= 1'b0; trap <= 1'b0;
                      end
                4'd4: begin trap <= 1'b0;   // save-trap-timeout: an ACK cancels a time-out (also one in this clock)
                          if (trap_tout || (trap && trap_aged)) begin trap_tout <= 1'b0; retry_run <= 1'b0; end
                      end
                4'd12: begin spu_hold <= bus_dataWrite[0]; mdec_tap <= bus_dataWrite[1]; rd_seen <= 1'b0; rd_last <= 1'b0; end   // save-mdec-tap, save-readout-hold
                default: ;
            endcase

            if (wr_edge && reg_area && bus_addr[5] && bus_addr[4:0] == 5'd4) begin cfg_set <= bus_dataWrite; cfg_set_tgl <= !cfg_set_tgl; end   // ss-cfg-hdr: CFG_SET
            if (wr_edge && reg_area && bus_addr[5] && bus_addr[4:0] == 5'd3) begin   // save-disc-set
                disc_set <= bus_dataWrite[2:0]; disc_silent <= bus_dataWrite[3]; disc_set_tgl <= !disc_set_tgl;
            end
            if (wr_edge && reg_area && bus_addr[5] && !cp_busy && !ss_busy) begin
                case (bus_addr[4:0])
                    5'd0: cp_word[7:0] <= bus_dataWrite;
                    5'd1: cp_word[8] <= bus_dataWrite[0];
                    5'd2: if (bus_dataWrite[1:0] != 0) begin ss_wr <= bus_dataWrite[1]; ss_tgl <= !ss_tgl; end
                    default: ;
                endcase
            end

            // SPU RAM mode of the copy engine
            case (sp_st)
                SP_WAIT: if (sp_done) begin
                    if (spuram_rnw && !sp_hi) sp_lo <= sp_qf;
                    if (!sp_hi) begin sp_hi <= 1'b1; sp_tgl <= !sp_tgl; end
                    else if (cp_word == 9'd511) begin sp_st <= CP_IDLE; cp_busy <= 1'b0; end
                    else begin
                        cp_word <= cp_word + 1'b1; sp_hi <= 1'b0; sp_tgl <= !sp_tgl;
                    end
                end
                default: ;
            endcase

            if (up_go && !up_we && up_addr[20]) rd_seen <= 1'b1;   // save-readout-hold (after the bus writes: set wins)
            if (up_go && !up_we && up_addr[20] && {1'b0, up_addr[19:9]} + 12'd1 == size_pages) rd_last <= 1'b1;   // save-readout-end
            // save-checksum: every copy word on the aux port, either direction, one clk2x after its done; a write
            // to 0x1830-0x1833 clears (after the sum: the clear wins, also over a word done on its clock)
            if (cs_v) cs <= {cs[30:0], cs[31]} + cs_w;
            if (wr_edge && reg_area && bus_addr[5] && bus_addr[4] && !bus_addr[3] && !bus_addr[2]) cs <= 32'd0;
            if (up_go) begin if (aux_done) up_go <= 1'b0; end
            else if (up_start) up_go <= 1'b1;
            if (own_start) own_req <= 1'b1;

            case (cp_st)
                CP_AUX: if (own_req && aux_done) begin
                    own_req <= 1'b0;
                    if (cp_word == 9'd511) begin cp_st <= CP_IDLE; cp_busy <= 1'b0; end
                    else cp_word <= cp_word + 1'b1;
                end
                default: ;
            endcase
            // save-core-reset (last, so it wins over the bus writes of the same clock)
            if (core_edge) begin
                trap_tout <= 1'b0;   // save-trap-timeout
                if (want_save || want_load || s2x_req[1] != req_seen_2x) begin
                    fin_ok_2x <= 1'b0; fin_tgl_2x <= !fin_tgl_2x;       // the open request: an error
                end
                req_seen_2x <= s2x_req[1];
                trap <= 1'b0; want_save <= 1'b0; want_load <= 1'b0; set_sel <= 3'd0; retry_run <= 1'b0;
                save_mode <= 1'b0; rom_bank <= 2'b00; cd_freeze <= 1'b0; disc_silent <= 1'b0;
                spu_hold <= 1'b0; mdec_tap <= 1'b0;
                sp_st <= CP_IDLE; ss_ack2 <= ss_tgl; ss_ack3 <= ss_tgl;
                if (cp_st == CP_AUX && ((own_req && !aux_done) || own_start)) cp_stop <= 1'b1;
                else begin cp_st <= CP_IDLE; cp_busy <= 1'b0; end
            end
            if (cp_stop && own_req && aux_done) begin cp_stop <= 1'b0; cp_st <= CP_IDLE; cp_busy <= 1'b0; end
        end
    end
endmodule

// save-rom-ext: the routine ROM's extension, one M10K (1024 x 8; read like the routine ROM: the address
// is taken on every clock). A module of its own: its contents get their own memory file in a fit,
// which a ROM update replaces together with the routine ROM's (scripts/update_save_fit.py).
module psx_save_rom_ext #(
    parameter HEX = ""          // 1024 lines of one byte
) (
    input  wire       clk,
    input  wire [10:0] addr,   // ss-cd-audio: 2048 x 8
    output reg  [7:0] q = 8'd0
);
    (* romstyle = "M10K" *) reg [7:0] rom [0:2047];
    initial if (HEX != "") $readmemh(HEX, rom);
    always @(posedge clk) q <= rom[addr];
endmodule
`default_nettype wire
""",
        """\
    output wire         overflow_clear
);

    // No APF snapshots. Keep ordinary memory-card AUX traffic intact.
    reg up_go = 1'b0;
    always @(posedge clk2x) begin
        if (reset_2x) up_go <= 1'b0;
        else if (up_go) begin
            if (aux_done) up_go <= 1'b0;
        end else if (up_req) up_go <= 1'b1;
    end
    assign bus_dataRead = 8'hff;
    assign trap = '0;
    assign trap_force = '0;
    assign save_mode = '0;
    assign cd_freeze = '0;
    assign set_sel = '0;
    assign set_data = '0;
    assign spu_hold = '0;
    assign spu_ss_adr = '0;
    assign spu_ss_wdata = '0;
    assign spu_ss_rden = '0;
    assign spu_ss_wren = '0;
    assign spuram_req = '0;
    assign spuram_rnw = 1'b1;
    assign spuram_adr = '0;
    assign spuram_wdata = '0;
    assign mdec_tap = '0;
    assign aux_req = up_go;
    assign aux_we = up_we;
    assign aux_addr = up_addr;
    assign aux_din = up_din;
    assign up_dout = aux_dout;
    assign up_done = up_go && aux_done;
    assign savestate_supported = '0;
    assign savestate_addr = '0;
    assign savestate_size = '0;
    assign savestate_maxloadsize = '0;
    assign savestate_start_ack = savestate_start;
    assign savestate_start_busy = '0;
    assign savestate_start_ok = '0;
    assign savestate_start_err = savestate_start;
    assign savestate_load_ack = savestate_load;
    assign savestate_load_busy = '0;
    assign savestate_load_ok = '0;
    assign savestate_load_err = savestate_load;
    assign disc_set = '0;
    assign disc_set_tgl = '0;
    assign disc_silent = '0;
    assign cfg_set = '0;
    assign cfg_set_tgl = '0;
    assign overflow_clear = '0;
endmodule
""",
    )
    path.write_text(text)

    path = project / "joypad_pad_table.vhd"
    text = path.read_text()
    text = change(
        text,
        '            DIGITAL_HOLD : boolean := true);\n',
        '            DIGITAL_HOLD : boolean := true; TAP_PAD : boolean := false);\n',
    )
    text = before(
        text,
        '      DSAltSwitchMode      : in  std_logic;\n',
        '      tap_clear            : in  std_logic_vector(1 downto 0) := "00";\n',
    )
    text = before(
        text,
        '         t(ak(r, K_42)) := w(S_ID_READ, true, R_CONST, id);\n',
        """\
         if TAP_PAD and v / 4 = 1 then
            for k in 0 to 15 loop t(ak(r, k)) := w(S_IDLE, false, R_CONST, id); end loop;
         end if;
""",
    )
    text = before(
        text,
        '         end if; -- ce\n',
        """\
            if TAP_PAD then
               for slot in 0 to 1 loop
                  if tap_clear(slot) = '1' then
                     dsConfigMode(slot)    <= '0';
                     dsAnalogMode(slot)    <= '0';
                     dsAnalogLock(slot)    <= '0';
                     analogLevelSeen(slot) <= '0';
                     mapValid(9 + 6*slot downto 4 + 6*slot) <= (others => '0');
                  end if;
               end loop;
            end if;
""",
    )
    path.write_text(text)

    path = project / "joypad_pocket_tap_ds.vhd"
    text = path.read_text()
    text = change(
        text,
        '-- The ordinary ports and the digital tap still use their own logic.\n',
        '-- The ordinary ports and the SCPH-1080 tap still use their own logic.\n',
    )
    path.write_text(text)

    path = project / "save-states/core_top.sv"
    text = path.read_text()
    text = before(text, '    wire [31:0] ram_dataWrite;\n', '    wire [15:0] ram_depth, dma_depth;\n')
    text = change(
        text,
        '    assign sel_l=pad_stick_config_out[18:16]; assign sel_r=pad_stick_config_out[21:19];   // lr-split\n',
        """\
    // Preserve all four pad mappings. Unsupported old fast-forward
    // selectors use the menu default, Select + shoulder for L2 or R2.
    assign sel_l=pad_stick_config_out[18] ? 3'd2 : {1'b0,pad_stick_config_out[17:16]};
    assign sel_r=pad_stick_config_out[21] ? 3'd2 : {1'b0,pad_stick_config_out[20:19]};
""",
    )
    text = change(
        text,
        """\
    psx_analogizer_top analogizer_top (.clk_74a(clk_74a),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),
        .az_video_set(az_video_set),.az_snac_set(az_snac_set),.az_mc_set(az_mc_set),   // ss-cfg-hdr
        .clk1x(clk1x),.clkvid(video_rgb_clock),.clkvid_90(video_rgb_clock_90),
        .ce(video_ce),.xo_we(xo_we),.xo_wb(xo_wb),.xo_rb(xo_rb),.xo_wx(xo_wx),.xo_wlen(xo_wlen),.xo_ce_line(xo_ce_line),.r(video_r),.g(video_g),.b(video_b),.hs(hsync),.vs(vsync),.hblank(hblank),.vblank(psx_vblank),
        .snac_port1(snac_port1),.snac_port2(snac_port2),.selectedPort1Snac(selectedPort1Snac),.selectedPort2Snac(selectedPort2Snac),
        .transmitValueSnac(transmitValueSnac),.clk9Snac(clk9Snac),.beginTransferSnac(beginTransferSnac),
        .irq10Snac(irq10Snac),.actionNextSnac(actionNextSnac),.receiveValidSnac(receiveValidSnac),.ackSnac(ackSnac),
        .receiveBufferSnac(receiveBufferSnac),.snac_cards(snac_cards),.link_csync_n(az_link_csync_n),
        .cart_tran_bank2(cart_tran_bank2),.cart_tran_bank2_dir(cart_tran_bank2_dir),.cart_tran_bank3(cart_tran_bank3),
        .cart_tran_bank3_dir(cart_tran_bank3_dir),.cart_tran_bank1(cart_tran_bank1),.cart_tran_bank1_dir(cart_tran_bank1_dir),
        .cart_tran_bank0(cart_tran_bank0),.cart_tran_bank0_dir(cart_tran_bank0_dir),.cart_tran_pin30(cart_tran_pin30),
        .cart_tran_pin30_dir(cart_tran_pin30_dir),.cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
        .cart_tran_pin31(cart_tran_pin31),.cart_tran_pin31_dir(cart_tran_pin31_dir));
""",
        """\
    // Digital Pocket controls only. No accessory on the cartridge pins.
    assign snac_port1=1'b0, snac_port2=1'b0, snac_cards=1'b0;
    assign irq10Snac=1'b0, actionNextSnac=1'b0, receiveValidSnac=1'b0;
    // SIO ORs all response bytes. The inactive internal SNAC bus contributes zero.
    assign ackSnac=1'b0, receiveBufferSnac=8'h00, az_link_csync_n=1'b1;
    assign cart_tran_bank3=8'hzz, cart_tran_bank2=8'hzz, cart_tran_bank1=8'hzz;
    assign cart_tran_bank3_dir=1'b0, cart_tran_bank2_dir=1'b0, cart_tran_bank1_dir=1'b0;
    assign cart_tran_bank0=4'hf, cart_tran_bank0_dir=1'b1;
    assign cart_tran_pin30=1'bz, cart_tran_pin31=1'bz;
    assign cart_tran_pin30_dir=1'b0, cart_tran_pin31_dir=1'b0, cart_pin30_pwroff_reset=1'b0;
""",
    )
    text = before(
        text,
        '        .ram_adr(ram_Adr),.ram_adr_x(ram_adr_x),.ram_cntDMA(ram_cntDMA),.ram_dataWrite(ram_dataWrite),.ram_be(ram_be),\n',
        '        .ram_depth(ram_depth), .dma_depth(dma_depth),\n',
    )
    text = change(
        text,
        '    assign ff_req=ff_hold || ff_tog;\n',
        "    assign ff_req=1'b0;   // Reserve this space for subpixel coverage.\n",
    )
    text = change(
        text,
        """\
    // The same menu uses bit 2 for optional projective UV on large quads.
    // The GPU samples the synchronized bit at the last UV of a packet.
""",
        """\
    // Perspective uses bit 2. Bit 3 also moves the edges of accepted triangles.
    // The GPU latches both levels once per polygon, including both halves of a quad.
""",
    )
    text = change(
        text,
        '    psx_mister_psx_top_resource psx (.perspective_on(perspective_on),.widescreen(wide3d_sync[1]),.dither_off(dither_off),.ram8mb_en(ram8mb_sync[1]),.save_trap(save_trap),.save_trap_force(save_trap_force),.save_trap_ctx(save_trap_ctx),.save_mode(save_mode),.save_cd_freeze(save_cd_freeze),.save_exp1_addr(save_exp1_addr),.save_exp1_write(save_exp1_write),.save_exp1_dataWrite(save_exp1_dataWrite),.save_exp1_dataRead(save_exp1_dataRead),.save_set_sel(save_set_sel),.save_set_data(save_set_data),.save_timer_flags(save_timer_flags),.save_gpu_ranges(save_gpu_ranges),.save_cd_state(save_cd_state),.save_cd_audio(save_cd_audio),.save_spu_hold(save_spu_hold),.save_spu_quiet(save_spu_quiet),.save_spu_adr(save_spu_adr),.save_spu_wdata(save_spu_wdata),.save_spu_rden(save_spu_rden),.save_spu_wren(save_spu_wren),.save_spu_rdata(save_spu_rdata),.save_spuram_req(save_spuram_req),.save_spuram_rnw(save_spuram_rnw),.save_spuram_adr(save_spuram_adr),.save_spuram_wdata(save_spuram_wdata),.save_spuram_rdata(save_spuram_rdata),.save_spuram_done(save_spuram_done),.save_mdec_tap(save_mdec_tap),.save_mdec_q(save_mdec_q),.fast_bios_en(fast_bios_sync[1]),.turbo_en(turbo_sync[1]),.ff_req(ff_req),.ff_active(ff_act),.ff_top(ff_top_v),.ff_auto(ff_auto_v),.ff_stable(ff_stable_v),.ff_vrow(ff_vrow),.clk1x(clk1x),\n',
        """\
    reg edges_menu=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000050)
        edges_menu<=bridge_wr_data[3]|bridge_wr_data[11]|bridge_wr_data[19]|bridge_wr_data[27];
    (* async_reg="true", preserve, dont_merge *) reg [1:0] edges_cdc=2'b00;
    always @(posedge clk2x) edges_cdc<={edges_cdc[0],edges_menu};
    wire projected_edges=edges_cdc[1];
    psx_mister_psx_top_resource psx (.perspective_on(perspective_on),.projected_edges(projected_edges),.widescreen(wide3d_sync[1]),.dither_off(dither_off),.ram8mb_en(ram8mb_sync[1]),.save_trap(save_trap),.save_trap_force(save_trap_force),.save_trap_ctx(save_trap_ctx),.save_mode(save_mode),.save_cd_freeze(save_cd_freeze),.save_exp1_addr(save_exp1_addr),.save_exp1_write(save_exp1_write),.save_exp1_dataWrite(save_exp1_dataWrite),.save_exp1_dataRead(save_exp1_dataRead),.save_set_sel(save_set_sel),.save_set_data(save_set_data),.save_timer_flags(save_timer_flags),.save_gpu_ranges(save_gpu_ranges),.save_cd_state(save_cd_state),.save_cd_audio(save_cd_audio),.save_spu_hold(save_spu_hold),.save_spu_quiet(save_spu_quiet),.save_spu_adr(save_spu_adr),.save_spu_wdata(save_spu_wdata),.save_spu_rden(save_spu_rden),.save_spu_wren(save_spu_wren),.save_spu_rdata(save_spu_rdata),.save_spuram_req(save_spuram_req),.save_spuram_rnw(save_spuram_rnw),.save_spuram_adr(save_spuram_adr),.save_spuram_wdata(save_spuram_wdata),.save_spuram_rdata(save_spuram_rdata),.save_spuram_done(save_spuram_done),.save_mdec_tap(save_mdec_tap),.save_mdec_q(save_mdec_q),.fast_bios_en(fast_bios_sync[1]),.turbo_en(turbo_sync[1]),.ff_req(ff_req),.ff_active(ff_act),.ff_top(ff_top_v),.ff_auto(ff_auto_v),.ff_stable(ff_stable_v),.ff_vrow(ff_vrow),.clk1x(clk1x),
""",
    )
    text = before(
        text, '.ram_dataWrite(ram_dataWrite),\n', '.ram_depth(ram_depth), .dma_depth(dma_depth),\n'
    )
    path.write_text(text)


def constraints(project):
    """Replace the quad unit, load the new modules and constrain the edge menu synchronizer."""
    path = project / "pocket.sdc"
    text = path.read_text()
    text = after(
        text,
        'set_min_delay -13.0 -from [get_registers {*|quad_menu}] -to [get_registers {*|quad_cdc[0]}]\n',
        """\

set_max_delay 13.0 -from [get_registers {*|edges_menu}] -to [get_registers {*|edges_cdc[0]}]
set_min_delay -13.0 -from [get_registers {*|edges_menu}] -to [get_registers {*|edges_cdc[0]}]
""",
    )
    path.write_text(text)

    path = project / "apf_top.qsf"
    text = path.read_text()
    text = change(
        text,
        'set_global_assignment -name SYSTEMVERILOG_FILE "psx_perspective.sv" -library work\n',
        """\
set_global_assignment -name SYSTEMVERILOG_FILE "psx_zip_z.sv" -library work
set_global_assignment -name SYSTEMVERILOG_FILE "psx_projected_fifo.sv" -library work
set_global_assignment -name SYSTEMVERILOG_FILE "psx_vertex_shader.sv" -library work
set_global_assignment -name SYSTEMVERILOG_FILE "psx_vertex_sampler.sv" -library work
""",
    )
    path.write_text(text)
