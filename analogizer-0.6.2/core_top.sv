// Port list from openfpga-litex by Adam Gastineau (agg23), MIT (licenses/APF-NOTICE.txt).
//
// User core top-level
//
// Instantiated by the real top-level: apf_top
//

`default_nettype none

module core_top (

    //
    // physical connections
    //

    ///////////////////////////////////////////////////
    // clock inputs 74.25mhz. not phase aligned, so treat these domains as asynchronous

    input wire clk_74a,  // mainclk1
    input wire clk_74b,  // mainclk1

    ///////////////////////////////////////////////////
    // cartridge interface
    // switches between 3.3v and 5v mechanically
    // output enable for multibit translators controlled by pic32

    // GBA AD[15:8]
    inout  wire [7:0] cart_tran_bank2,
    output wire       cart_tran_bank2_dir,

    // GBA AD[7:0]
    inout  wire [7:0] cart_tran_bank3,
    output wire       cart_tran_bank3_dir,

    // GBA A[23:16]
    inout  wire [7:0] cart_tran_bank1,
    output wire       cart_tran_bank1_dir,

    // GBA [7] PHI#
    // GBA [6] WR#
    // GBA [5] RD#
    // GBA [4] CS1#/CS#
    //     [3:0] unwired
    inout  wire [7:4] cart_tran_bank0,
    output wire       cart_tran_bank0_dir,

    // GBA CS2#/RES#
    inout  wire cart_tran_pin30,
    output wire cart_tran_pin30_dir,
    // when GBC cart is inserted, this signal when low or weak will pull GBC /RES low with a special circuit
    // the goal is that when unconfigured, the FPGA weak pullups won't interfere.
    // thus, if GBC cart is inserted, FPGA must drive this high in order to let the level translators
    // and general IO drive this pin.
    output wire cart_pin30_pwroff_reset,

    // GBA IRQ/DRQ
    inout  wire cart_tran_pin31,
    output wire cart_tran_pin31_dir,

    // infrared
    input  wire port_ir_rx,
    output wire port_ir_tx,
    output wire port_ir_rx_disable,

    // GBA link port
    inout  wire port_tran_si,
    output wire port_tran_si_dir,
    inout  wire port_tran_so,
    output wire port_tran_so_dir,
    inout  wire port_tran_sck,
    output wire port_tran_sck_dir,
    inout  wire port_tran_sd,
    output wire port_tran_sd_dir,

    ///////////////////////////////////////////////////
    // cellular psram 0 and 1, two chips (64mbit x2 dual die per chip)

    output wire [21:16] cram0_a,
    inout  wire [ 15:0] cram0_dq,
    input  wire         cram0_wait,
    output wire         cram0_clk,
    output wire         cram0_adv_n,
    output wire         cram0_cre,
    output wire         cram0_ce0_n,
    output wire         cram0_ce1_n,
    output wire         cram0_oe_n,
    output wire         cram0_we_n,
    output wire         cram0_ub_n,
    output wire         cram0_lb_n,

    output wire [21:16] cram1_a,
    inout  wire [ 15:0] cram1_dq,
    input  wire         cram1_wait,
    output wire         cram1_clk,
    output wire         cram1_adv_n,
    output wire         cram1_cre,
    output wire         cram1_ce0_n,
    output wire         cram1_ce1_n,
    output wire         cram1_oe_n,
    output wire         cram1_we_n,
    output wire         cram1_ub_n,
    output wire         cram1_lb_n,

    ///////////////////////////////////////////////////
    // sdram, 512mbit 16bit

    output wire [12:0] dram_a,
    output wire [ 1:0] dram_ba,
    inout  wire [15:0] dram_dq,
    output wire [ 1:0] dram_dqm,
    output wire        dram_clk,
    output wire        dram_cke,
    output wire        dram_ras_n,
    output wire        dram_cas_n,
    output wire        dram_we_n,

    ///////////////////////////////////////////////////
    // sram, 1mbit 16bit

    output wire [16:0] sram_a,
    inout  wire [15:0] sram_dq,
    output wire        sram_oe_n,
    output wire        sram_we_n,
    output wire        sram_ub_n,
    output wire        sram_lb_n,

    ///////////////////////////////////////////////////
    // vblank driven by dock for sync in a certain mode

    input wire vblank,

    ///////////////////////////////////////////////////
    // i/o to 6515D breakout usb uart

    output wire dbg_tx,
    input  wire dbg_rx,

    ///////////////////////////////////////////////////
    // i/o pads near jtag connector user can solder to

    output wire user1,
    input  wire user2,

    ///////////////////////////////////////////////////
    // RFU internal i2c bus

    inout  wire aux_sda,
    output wire aux_scl,

    ///////////////////////////////////////////////////
    // RFU, do not use
    output wire vpll_feed,


    //
    // logical connections
    //

    ///////////////////////////////////////////////////
    // video, audio output to scaler
    output wire [23:0] video_rgb,
    output wire        video_rgb_clock,
    output wire        video_rgb_clock_90,
    output wire        video_de,
    output wire        video_skip,
    output wire        video_vs,
    output wire        video_hs,

    output wire audio_mclk,
    input  wire audio_adc,
    output wire audio_dac,
    output wire audio_lrck,

    ///////////////////////////////////////////////////
    // bridge bus connection
    // synchronous to clk_74a
    output wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    output reg  [31:0] bridge_rd_data,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,

    ///////////////////////////////////////////////////
    // controller data
    //
    // key bitmap:
    //   [0]    dpad_up
    //   [1]    dpad_down
    //   [2]    dpad_left
    //   [3]    dpad_right
    //   [4]    face_a
    //   [5]    face_b
    //   [6]    face_x
    //   [7]    face_y
    //   [8]    trig_l1
    //   [9]    trig_r1
    //   [10]   trig_l2
    //   [11]   trig_r2
    //   [12]   trig_l3
    //   [13]   trig_r3
    //   [14]   face_select
    //   [15]   face_start
    //   [28:16] <unused>
    //   [31:29] type
    // joy values - unsigned
    //   [ 7: 0] lstick_x
    //   [15: 8] lstick_y
    //   [23:16] rstick_x
    //   [31:24] rstick_y
    // trigger values - unsigned
    //   [ 7: 0] ltrig
    //   [15: 8] rtrig
    //
    input wire [31:0] cont1_key,
    input wire [31:0] cont2_key,
    input wire [31:0] cont3_key,
    input wire [31:0] cont4_key,
    input wire [31:0] cont1_joy,
    input wire [31:0] cont2_joy,
    input wire [31:0] cont3_joy,
    input wire [31:0] cont4_joy,
    input wire [15:0] cont1_trig,
    input wire [15:0] cont2_trig,
    input wire [15:0] cont3_trig,
    input wire [15:0] cont4_trig
);

    assign port_ir_tx=0, port_ir_rx_disable=1;
    // az-snac-full: SO carries the SNAC GunCon's active-low csync as an open drain (0 or released)
    wire az_link_csync_n;
    assign port_tran_si=1'bz, port_tran_so=az_link_csync_n ? 1'bz : 1'b0, port_tran_sck=1'bz, port_tran_sd=1'bz;
    assign port_tran_si_dir=0, port_tran_so_dir=!az_link_csync_n, port_tran_sck_dir=0, port_tran_sd_dir=0;
    assign sram_a=0, sram_dq=16'bz, sram_oe_n=1, sram_we_n=1, sram_ub_n=1, sram_lb_n=1;
    assign dbg_tx=1'bz, user1=1'bz, aux_sda=1'bz, aux_scl=1'bz, vpll_feed=1'bz;
    assign bridge_endian_little=1;
    reg [7:0] power_count=0;
    reg power_reset_n=0;
    always @(posedge clk_74a) begin
        if (!power_reset_n) power_count<=power_count+1'b1;
        if (&power_count) power_reset_n<=1;
    end
    wire reset_n, mem_initialized;
    wire clk1x;
    wire clk2x;
    wire clk3x;
    wire clkvid;
    wire reset;
    wire isPaused;
    reg pause=0;
    reg hps_busy=0;
    reg [1:0] biosregion_host=0;
    wire [1:0] biosregion;
    wire ram_refresh;
    wire ram_hint_req; wire [24:0] ram_hint_adr; wire [76:0] ram_hint_x; // ram-read-hint, hint-rowsel
    wire [31:0] ram_dataWrite;
    wire [31:0] ram_dataRead32;
    wire [24:0] ram_Adr;
    wire [1:0] ram_cntDMA;
    wire [3:0] ram_be;
    wire ram_rnw;
    wire ram_ena;
    wire ram_dma;
    wire ram_cache;
    wire ram_done;
    wire [22:0] ram_dmafifo_adr;
    wire [31:0] ram_dmafifo_data;
    wire ram_dmafifo_empty;
    wire ram_dmafifo_read;
    wire [3:0] cache_wr;
    wire [31:0] cache_data;
    wire [7:0] cache_addr;
    wire dma_wr;
    wire dma_reqprocessed;
    wire [31:0] dma_data;
    wire ddr3_BUSY;
    wire [63:0] ddr3_DOUT;
    wire ddr3_DOUT_READY;
    wire [7:0] ddr3_BURSTCNT;
    wire [27:0] ddr3_ADDR;
    wire [63:0] ddr3_DIN;
    wire [7:0] ddr3_BE;
    wire ddr3_WE;
    wire ddr3_RD;
    reg [1:0] region_host=0;
    wire [1:0] region;
    wire [1:0] region_out;
    wire hasCD;
    wire LIDopen;
    wire [31:0] trackinfo_data;
    wire [8:0] trackinfo_addr;
    wire trackinfo_write;
    wire resetFromCD;
    wire cd_hps_req;
    wire [31:0] cd_hps_lba;
    wire [31:0] cd_hps_lba_sim;
    wire cd_hps_ack;
    wire cd_hps_write;
    wire [15:0] cd_hps_data;
    wire [31:0] spuram_dataWrite;
    wire [18:0] spuram_Adr;
    wire [3:0] spuram_be;
    wire spuram_rnw;
    wire spuram_ena;
    wire [4:0] spuram_voice; wire spuram_isvoice;   // spu-voice-sets
    wire [31:0] spuram_dataRead;
    wire spuram_done;
    wire memcard_changed;
    wire saving_memcard;
    reg memcard1_load=0;
    reg memcard2_load=0;
    reg memcard_save=0;
    reg memcard1_mounted=0;
    wire memcard1_available=1'b1;   // --memcard-slot: card 1 always present
    wire memcard1_rd;
    wire memcard1_wr;
    wire [6:0] memcard1_lba;
    reg memcard1_ack=0;
    reg memcard1_write=0;
    reg [8:0] memcard1_addr=0;
    reg [15:0] memcard1_dataIn=0;
    wire [15:0] memcard1_dataOut;
    reg memcard2_mounted=0;
    reg memcard2_available=0;
    wire memcard2_rd;
    wire memcard2_wr;
    wire [6:0] memcard2_lba;
    reg memcard2_ack=0;
    reg memcard2_write=0;
    reg [8:0] memcard2_addr=0;
    reg [15:0] memcard2_dataIn=0;
    wire [15:0] memcard2_dataOut;
    reg isPal=0;
    wire hsync;
    wire vsync;
    wire hblank;
    wire psx_vblank;
    wire psx_dispblank;   // --fill-display: outside the GPU display range
    wire [10:0] DisplayWidth;
    wire DisplayHeight;
    wire DisplayOffsetX;
    wire DisplayOffsetY;
    wire video_ce;
    wire video_interlace;
    wire [7:0] video_r;
    wire [7:0] video_g;
    wire [7:0] video_b;
    wire video_isPal;
    wire video_fbmode;
    wire video_fb24;
    wire [2:0] video_hResMode;
    wire [3:0] video_frameindex;
    wire joypad1_KeyTriangle;
    wire joypad1_KeyCircle;
    wire joypad1_KeyCross;
    wire joypad1_KeySquare;
    wire joypad1_KeySelect=pocket_pad_buttons[14];
    wire joypad1_KeyStart=pocket_pad_buttons[15];
    wire joypad1_KeyRight;
    wire joypad1_KeyLeft;
    wire joypad1_KeyUp;
    wire joypad1_KeyDown;
    // Shoulder settings (interact.json): rows 0/1 = L/R Button (0-2 = L1/L2/L3,
    // R1/R2/R3), rows 2/3 = Select + L/R, Y/A (0 none, 1-3 = L1/R1, L2/R2, L3/R3).
    reg [1:0] shoulder_set0=2'd0;   // L Button
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h5000000c) shoulder_set0<=bridge_wr_data[1:0]|bridge_wr_data[9:8]|bridge_wr_data[17:16]|bridge_wr_data[25:24];   // az-snac-full: L/R list, bits 1:0
    reg [1:0] shoulder_set1=2'd0;   // R Button
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h5000000c) shoulder_set1<=bridge_wr_data[3:2]|bridge_wr_data[11:10]|bridge_wr_data[19:18]|bridge_wr_data[27:26];   // az-snac-full: L/R list, bits 3:2
    reg [1:0] shoulder_set2=2'd2;   // SELECT + L/R
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000014) shoulder_set2<=bridge_wr_data[1:0]|bridge_wr_data[9:8]|bridge_wr_data[17:16]|bridge_wr_data[25:24];
    reg [2:0] shoulder_set3=3'd5;   // SELECT + Y/A
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000018) shoulder_set3<=bridge_wr_data[2:0]|bridge_wr_data[10:8]|bridge_wr_data[18:16]|bridge_wr_data[26:24];
    // --stick-settings: D-pad and Select combo stick lists (psx_pocket_stick_map).
    reg [1:0] dpad_mode_set=2'd0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h5000001c) dpad_mode_set<=bridge_wr_data[1:0]|bridge_wr_data[9:8]|bridge_wr_data[17:16]|bridge_wr_data[25:24];   // az-snac-full: D-Pad/face list, bits 1:0
    reg [2:0] sel_dpad_set=3'd1;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000020) sel_dpad_set<=bridge_wr_data[2:0]|bridge_wr_data[10:8]|bridge_wr_data[18:16]|bridge_wr_data[26:24];
    reg [1:0] face_stick_set=2'd0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000024) face_stick_set<=bridge_wr_data[1:0]|bridge_wr_data[9:8]|bridge_wr_data[17:16]|bridge_wr_data[25:24];   // az-settings-v2: Mapping: A/B/X/Y again
    assign pad_stick_config_in={face_stick_set,shoulder_set0,shoulder_set1,shoulder_set2,shoulder_set3,sel_dpad_set,dpad_mode_set};
    wire [1:0] dpad_mode_sel=pad_stick_config_out[1:0];
    wire [2:0] sel_dpad_sel=pad_stick_config_out[4:2];
    assign shoulder_sel3=pad_stick_config_out[7:5];
    assign shoulder_sel2=pad_stick_config_out[9:8];
    assign shoulder_sel1=pad_stick_config_out[11:10];
    assign shoulder_sel0=pad_stick_config_out[13:12];
    wire [1:0] face_stick_sel=pad_stick_config_out[15:14];
    // A/B/X/Y as a stick only with DualShock on, as the D-pad always; then the buttons are held back.
    wire face_to_stick=pad_dualshock && face_stick_sel!=2'd0 || face_stick_sel==2'd3;
    wire [3:0] dpad_face;   // D-Pad or Select+D-Pad = Face Buttons: up X, down B, left Y, right A
    assign joypad1_KeyTriangle=pocket_pad_buttons[6] & !face_to_stick | (shoulder_sel3==3'd6 & pad_combos[4]) | dpad_face[0];
    assign joypad1_KeyCross=pocket_pad_buttons[5] & !face_to_stick | (shoulder_sel3==3'd6 & pad_combos[5]) | dpad_face[1];
    assign joypad1_KeySquare=pocket_pad_buttons[7] & !face_to_stick | (shoulder_sel3==3'd6 & pad_combos[2]) | dpad_face[2];
    assign joypad1_KeyCircle=pocket_pad_buttons[4] & !face_to_stick | (shoulder_sel3==3'd6 & pad_combos[3]) | dpad_face[3];
    assign pad_combo_enable={{2{shoulder_sel3[2]}}, 4'b1111};   // X/B too for the stick options
    assign pad_dpad_combo_enable=sel_dpad_sel!=3'd0;
    assign joypad1_KeyUp=pad_dpad_mapped[0];
    assign joypad1_KeyDown=pad_dpad_mapped[1];
    assign joypad1_KeyLeft=pad_dpad_mapped[2];
    assign joypad1_KeyRight=pad_dpad_mapped[3];
    psx_pocket_stick_map stick_map (.dualshock(pad_dualshock),.l3r3(joypad1_KeyL3 & joypad1_KeyR3),.dpad_mode(dpad_mode_sel),.sel_dpad_mode(sel_dpad_sel),
        .face_mode(shoulder_sel3),.face_stick(face_stick_sel),
        .face_dirs(face_to_stick ? {pocket_pad_buttons[4],pocket_pad_buttons[7],pocket_pad_buttons[5],pocket_pad_buttons[6]} : 4'd0),
        .dpad(pocket_pad_buttons[3:0]),.dpad_combo(pad_dpad_combos),
        .face_combo({pad_combos[3],pad_combos[2],pad_combos[5],pad_combos[4]}),
        .sticks_in(pad_sticks),.sticks_out(pad_sticks_mapped),.dpad_out(pad_dpad_mapped),.face_out(dpad_face));
    wire joypad1_KeyR1=(shoulder_sel1==2'd0 & pocket_pad_buttons[9]) | (shoulder_sel2==2'd1 & pad_combos[1]) | (shoulder_sel3==2'd1 & pad_combos[3]);
    wire joypad1_KeyR2=pad_combo_docked[1] | (shoulder_sel1==2'd1 & pocket_pad_buttons[9]) | (shoulder_sel2==2'd2 & pad_combos[1]) | (shoulder_sel3==2'd2 & pad_combos[3]);
    wire joypad1_KeyR3=pad_combo_docked[3] | (shoulder_sel1==2'd2 & pocket_pad_buttons[9]) | (shoulder_sel2==2'd3 & pad_combos[1]) | (shoulder_sel3==2'd3 & pad_combos[3]);
    wire joypad1_KeyL1=(shoulder_sel0==2'd0 & pocket_pad_buttons[8]) | (shoulder_sel2==2'd1 & pad_combos[0]) | (shoulder_sel3==2'd1 & pad_combos[2]);
    wire joypad1_KeyL2=pad_combo_docked[0] | (shoulder_sel0==2'd1 & pocket_pad_buttons[8]) | (shoulder_sel2==2'd2 & pad_combos[0]) | (shoulder_sel3==2'd2 & pad_combos[2]);
    wire joypad1_KeyL3=pad_combo_docked[2] | (shoulder_sel0==2'd2 & pocket_pad_buttons[8]) | (shoulder_sel2==2'd3 & pad_combos[0]) | (shoulder_sel3==2'd3 & pad_combos[2]);
    wire [15:0] joypad1_rumble;
    wire [15:0] joypad2_rumble;
    wire [15:0] joypad3_rumble;
    wire [15:0] joypad4_rumble;
    wire [1:0] padMode;
    wire [7:0] transmitValueSnac;
    wire selectedPort1Snac;
    wire selectedPort2Snac;
    wire clk9Snac;
    wire beginTransferSnac;
    // --analogizer: settings, SNAC and video out on the cartridge port
    // (rtl/pocket/psx_analogizer_top.sv; Core Settings 0x50000078 / 0x5000007C)
    wire snac_port1, snac_port2, snac_cards;
    wire xo_we, xo_wb, xo_rb; wire [9:0] xo_wx, xo_wlen; wire [3:0] xo_ce_line;   // az-scan-shared (apf_video)
    wire irq10Snac, actionNextSnac, receiveValidSnac, ackSnac;
    wire [7:0] receiveBufferSnac;
    psx_analogizer_top analogizer_top (.clk_74a(clk_74a),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),
        .clk1x(clk1x),.clkvid(video_rgb_clock),.clkvid_90(video_rgb_clock_90),
        .ce(video_ce),.xo_we(xo_we),.xo_wb(xo_wb),.xo_rb(xo_rb),.xo_wx(xo_wx),.xo_wlen(xo_wlen),.xo_ce_line(xo_ce_line),.r(video_r),.g(video_g),.b(video_b),.hs(hsync),.vs(vsync),.is_pal(video_isPal),.hblank(hblank),.vblank(psx_vblank),
        .snac_port1(snac_port1),.snac_port2(snac_port2),.selectedPort1Snac(selectedPort1Snac),.selectedPort2Snac(selectedPort2Snac),
        .transmitValueSnac(transmitValueSnac),.clk9Snac(clk9Snac),.beginTransferSnac(beginTransferSnac),
        .irq10Snac(irq10Snac),.actionNextSnac(actionNextSnac),.receiveValidSnac(receiveValidSnac),.ackSnac(ackSnac),
        .receiveBufferSnac(receiveBufferSnac),.snac_cards(snac_cards),.link_csync_n(az_link_csync_n),
        .cart_tran_bank2(cart_tran_bank2),.cart_tran_bank2_dir(cart_tran_bank2_dir),.cart_tran_bank3(cart_tran_bank3),
        .cart_tran_bank3_dir(cart_tran_bank3_dir),.cart_tran_bank1(cart_tran_bank1),.cart_tran_bank1_dir(cart_tran_bank1_dir),
        .cart_tran_bank0(cart_tran_bank0),.cart_tran_bank0_dir(cart_tran_bank0_dir),.cart_tran_pin30(cart_tran_pin30),
        .cart_tran_pin30_dir(cart_tran_pin30_dir),.cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
        .cart_tran_pin31(cart_tran_pin31),.cart_tran_pin31_dir(cart_tran_pin31_dir));
    wire [15:0] sound_out_left;
    wire [15:0] sound_out_right;
    wire [15:0] pocket_pad_buttons;
    wire [5:0] pad_combo_enable, pad_combos;   // L, R, Y, A, X, B
    wire [3:0] pad_combo_docked, pad_dpad_combos;
    wire pad_dpad_combo_enable;
    // "Enable DualShock" menu checkbox (interact.json, bridge 0x50000040; on
    // by default and until the Pocket writes the saved value,
    // 2026-10-17). Off: digital pad.
    reg dualshock_setting=1'b0;   // --analog-setting: Digital (0) / Analog (1), Digital by default
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000040) dualshock_setting<=|bridge_wr_data;
    wire pad_dualshock; wire [31:0] pad_sticks;
    wire [31:0] pad_sticks_mapped; wire [3:0] pad_dpad_mapped;
    wire [15:0] pad_stick_config_in, pad_stick_config_out;
    wire [1:0] shoulder_sel0, shoulder_sel1, shoulder_sel2; wire [2:0] shoulder_sel3;
    psx_pocket_analog #(.PASS_CONFIG(1),.CONFIG_W(16),.CONFIG_RESET(16'h02A4)) pad_analog (.clk1x(clk1x),.reset_n(cpu_locked),.clk_74a(clk_74a),.dualshock_setting(dualshock_setting),
        .apf_type(cont1_key[31:28]),.apf_joy(cont1_joy),.dualshock(pad_dualshock),.sticks(pad_sticks),.config_in(pad_stick_config_in),.config_out(pad_stick_config_out));
    // --pad2: player 2 is dock controller 2. Its presence (APF type /= 0)
    // crosses in the same held packet as its sticks.
    wire [15:0] pad2_buttons; wire pad2_present; wire [31:0] pad2_sticks;
    psx_pocket_analog pad2_analog (.clk1x(clk1x),.reset_n(cpu_locked),.clk_74a(clk_74a),.dualshock_setting(cont2_key[31:28]!=4'h0),
        .apf_type(cont2_key[31:28]),.apf_joy(cont2_joy),.config_in(13'h0),.dualshock(pad2_present),.sticks(pad2_sticks),.config_out());
    psx_pocket_pad pad2_input (.clk1x(clk1x),.reset_n(cpu_locked),.apf_keys(cont2_key[15:0]),.combo_enable(6'b0),.dpad_combo_enable(1'b0),
        .buttons(pad2_buttons),.combos(),.dpad_combos(),.docked());
    psx_pocket_pad pad_input (.clk1x(clk1x),.reset_n(cpu_locked),
        .apf_keys(cont1_key[15:0]),.combo_enable(pad_combo_enable),.dpad_combo_enable(pad_dpad_combo_enable),
        .buttons(pocket_pad_buttons),.combos(pad_combos),.dpad_combos(pad_dpad_combos),.docked(pad_combo_docked));
    wire [31:0] cmd_bridge_rd_data;
    wire dataslot_allcomplete;
    wire bios_slot_request, bios_slot_ack, bios_slot_ok;
    wire [15:0] bios_slot_id;
    wire [31:0] bios_slot_size;
    wire bios_freeze_toggle, bios_freeze_ack, bios_loader_busy, cpu_boot_reset;
    wire [17:0] bios_received_words;
    (* async_reg="true" *) reg [1:0] mem_ready74=0;
    always @(posedge clk_74a) mem_ready74<={mem_ready74[0],mem_initialized};
    // card-flush (#18): the target command port, shared by psx_cue_mount and psx_memcard_flush
    wire fl_t_read, fl_t_write, fl_t_getfile, fl_t_openfile, fl_c_done, fl_busy;
    wire fl_t_abort, cue_apf_target_dataslot_abort;   // cmd-abort-bridge
    wire [15:0] fl_t_id; wire [31:0] fl_t_offset, fl_t_bridge, fl_t_length;
    core_bridge_cmd commands (
        .clk(clk_74a),
        .reset_n(reset_n),
        .bridge_endian_little(bridge_endian_little),
        .bridge_addr(bridge_addr),
        .bridge_rd(bridge_rd),
        .bridge_rd_data(cmd_bridge_rd_data),
        .bridge_wr(bridge_wr),
        .bridge_wr_data(bridge_wr_data),
        .status_boot_done(mem_ready74[1]),
        .status_setup_done(passed),
        .status_running(reset_n && passed),
        .dataslot_requestread(),
        .dataslot_requestread_id(),
        .dataslot_requestread_ack(1'b1),
        .dataslot_requestread_ok(1'b1),
        .dataslot_requestwrite(bios_slot_request),
        .dataslot_requestwrite_id(bios_slot_id),
        .dataslot_requestwrite_size(bios_slot_size),
        .dataslot_requestwrite_ack(bios_slot_id[15:4]==12'h002 ? bios_slot_ack : mem_ready74[1]),
        .dataslot_requestwrite_ok(bios_slot_id[15:4]==12'h002 ? bios_slot_ok : 1'b1),
        .dataslot_update(cue_apf_dataslot_update),
        .dataslot_update_id(cue_apf_dataslot_update_id),
        .dataslot_update_size(cue_apf_dataslot_update_size),
        .dataslot_allcomplete(dataslot_allcomplete),
        .rtc_epoch_seconds(),
        .rtc_date_bcd(),
        .rtc_time_bcd(),
        .rtc_valid(),
        .savestate_supported(ss_supported),
        .savestate_addr(ss_addr),
        .savestate_size(ss_size),
        .savestate_maxloadsize(ss_maxloadsize),
        .osnotify_inmenu(cue_in_menu),
        .savestate_start(ss_start),
        .savestate_start_ack(ss_start_ack),
        .savestate_start_busy(ss_start_busy),
        .savestate_start_ok(ss_start_ok),
        .savestate_start_err(ss_start_err),
        .savestate_load(ss_load),
        .savestate_load_ack(ss_load_ack),
        .savestate_load_busy(ss_load_busy),
        .savestate_load_ok(ss_load_ok),
        .savestate_load_err(ss_load_err),
        .target_dataslot_read(fl_t_read),
        .target_dataslot_write(fl_t_write),
        .target_dataslot_getfile(fl_t_getfile),
        .target_dataslot_openfile(fl_t_openfile),
        .target_dataslot_ack(),
        .target_dataslot_done(cue_apf_target_dataslot_done),
        .target_dataslot_err(cue_apf_target_dataslot_err),
        .target_dataslot_abort(fl_t_abort),   // cmd-abort-bridge
        .target_dataslot_id(fl_t_id),
        .target_dataslot_slotoffset(fl_t_offset),
        .target_dataslot_bridgeaddr(fl_t_bridge),
        .target_dataslot_length(fl_t_length),
        .target_buffer_param_struct(cue_apf_target_buffer_param_struct),
        .target_buffer_resp_struct(cue_apf_target_buffer_resp_struct),
        .datatable_addr(cd_table_active ? cd_table_addr : 10'd3),
        .datatable_wren(!cd_table_active),
        .datatable_data(32'd131072),
        .datatable_q(cd_table_q)
    );

    wire passed, failed, checking;
    wire [17:0] loaded_words, checked_words;
    wire [31:0] write_crc, read_crc;
    (* async_reg="true", preserve, dont_merge *) reg audio_fault_meta=0, audio_fault_sync=0;
    always @(posedge clk_74a) begin audio_fault_meta<=audio_fault;audio_fault_sync<=audio_fault_meta;end
    wire audio_lock_timed_out, audio_recovered;   // audio-guard: psx_audio_guard (clk1x, sticky)
    (* async_reg="true", preserve, dont_merge *) reg [1:0] audio_diag_meta=0, audio_diag_sync=0;   // audio-guard
    always @(posedge clk_74a) begin audio_diag_meta<={audio_recovered,audio_lock_timed_out};audio_diag_sync<=audio_diag_meta;end
    reg table_pick=1'b0;
    always @(posedge clk_74a) table_pick<=!table_pick;
    reg [31:0] service_read;
    always @* begin
        service_read=0;
`ifdef PSX_DEBUG_SERVICE_READS   // area061-debug-reads: off in release builds
        case(bridge_addr)
        32'h13000000: service_read={29'b0,audio_diag_sync,audio_fault_sync};   // audio-guard
        32'h12000158: service_read={31'b0,config_current};
        32'h12000014: service_read=isPaused;
        32'h120000a0: service_read=region_out;
        32'h120000b8: service_read=resetFromCD;
        32'h120000bc: service_read=cd_hps_req;
        32'h120000c0: service_read=cd_hps_lba;
        32'h120000c4: service_read=cd_hps_lba_sim;
        32'h120000f0: service_read=memcard_changed;
        32'h120000f4: service_read=saving_memcard;
        32'h1200010c: service_read=memcard1_rd;
        32'h12000110: service_read=memcard1_wr;
        32'h12000114: service_read=memcard1_lba;
        32'h12000128: service_read=memcard1_dataOut;
        32'h12000134: service_read=memcard2_rd;
        32'h12000138: service_read=memcard2_wr;
        32'h1200013c: service_read=memcard2_lba;
        32'h12000150: service_read=memcard2_dataOut;
        endcase
`endif
    end
    always @* begin
        bridge_rd_data=service_read;
        if (bridge_addr[31:24]==8'hf8) bridge_rd_data=cmd_bridge_rd_data;
        if (bridge_addr[31:24]==8'h2c) bridge_rd_data=cue_struct_rd;   // --cue-mount path struct
        if (bridge_addr[31:17]==15'h1000) bridge_rd_data=memcard_rd_data;
        if (bridge_addr[31:22]==10'h0C0) bridge_rd_data=memcard_rd_data;   // save states 0x30000000   // card slot 0x20000000
        else case (bridge_addr)
            32'h10000000: bridge_rd_data={28'b0,checking,failed,passed,mem_ready74[1]};
        endcase
    end
    wire load_valid, load_ready, load_write, load_rsp, load_rsp_ready, load_error;
    wire [24:0] load_addr;
    wire [127:0] load_data, load_read;
    wire [15:0] load_be;
    wire [3:0] load_halfwords;
    // CRC/readback remains in the separately packaged diagnostic.
    assign checking=bios_loader_busy, checked_words=bios_received_words;
    assign write_crc=0, read_crc=0;
    psx_bios_loader #(.BIOS_SLOT_ID(16'h20), .BIOS_SLOT_MASK(16'hfff0)) bios_loader (
        .clk(clk_74a),.reset(!power_reset_n),.memory_ready(mem_ready74[1]),
        .slot_request(bios_slot_request),.slot_id(bios_slot_id),.slot_size(bios_slot_size),
        .slot_ack(bios_slot_ack),.slot_ok(bios_slot_ok),.allcomplete(dataslot_allcomplete),
        .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),
        .freeze_toggle(bios_freeze_toggle),.freeze_ack(bios_freeze_ack),
        .req_valid(ldr_valid),.req_ready(ldr_ready),.req_write(ldr_write),.req_addr(ldr_addr),
        .req_data(ldr_data),.req_be(ldr_be),.rsp_valid(ldr_rsp),.rsp_ready(ldr_rsp_ready),
        .rsp_error(ldr_error),.received_words(bios_received_words),.committed_words(loaded_words),
        .ready(passed),.failed(failed),.busy(bios_loader_busy));
    // "Skip BIOS Logo" (interact.json, bridge 0x50000004 bit 0, written before
    // Reset Exit): patch the shell entry after loading, before the CPU runs.
    reg logo_skip=1'b0;
    // --fast-bios: "Fast BIOS Boot" (interact.json, bridge 0x50000070, written before
    // Reset Exit): memorymux's BIOS start-up reads wait 1 clock until the shell runs.
    reg fast_bios_set=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000004) fast_bios_set<=!(bridge_wr_data[1]|bridge_wr_data[9]|bridge_wr_data[17]|bridge_wr_data[25]);   // az-settings-v2: BIOS Boot bit 1 = normal
    (* async_reg="true" *) reg [1:0] fast_bios_sync=2'b00;
    always @(posedge clk1x) fast_bios_sync<={fast_bios_sync[0],fast_bios_set};
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000004) logo_skip<=bridge_wr_data[0]|bridge_wr_data[8]|bridge_wr_data[16]|bridge_wr_data[24];   // az-settings-v2: BIOS Boot bit 0 = skip the logo
    reg setting_seen=1'b0;   // diagnostic: any bridge write to 0x5xxxxxxx (interact settings)
    always @(posedge clk_74a) if (bridge_wr && bridge_addr[31:28]==4'h5) setting_seen<=1'b1;
    wire ldr_valid, ldr_ready, ldr_write, ldr_rsp, ldr_rsp_ready, ldr_error, bios_go, bios_patched;
    wire [24:0] ldr_addr; wire [127:0] ldr_data; wire [15:0] ldr_be; wire [3:0] ldr_halfwords=4'd2;
    psx_bios_patch bios_patch (.clk(clk_74a), .reset(!power_reset_n), .loader_ready(passed), .host_run(reset_n),
        .skip(logo_skip), .bios_ready(bios_go), .patched(bios_patched),
        .l_valid(ldr_valid), .l_write(ldr_write), .l_ready(ldr_ready), .l_addr(ldr_addr), .l_halfwords(ldr_halfwords),
        .l_data(ldr_data), .l_be(ldr_be), .l_rsp(ldr_rsp), .l_error(ldr_error), .l_rsp_ready(ldr_rsp_ready),
        .m_valid(load_valid), .m_write(load_write), .m_ready(load_ready), .m_addr(load_addr), .m_halfwords(load_halfwords),
        .m_data(load_data), .m_be(load_be), .m_rsp(load_rsp), .m_error(load_error), .m_rsp_ready(load_rsp_ready));
    // --boot-waits-disc: the CPU leaves reset only once the loader's first
    // mount has reached cd_top (disc or no disc), or 14.5 s after Reset Exit
    // without one. On a slow first launch APF can finish loading after Reset
    // Exit; a BIOS that checks the drive before the mount boots to its menu.
    // The mount always reports (a cue that fails reports no disc), so the
    // timeout is only a safety net: 1.8 s was shorter than a cold first
    // launch's cue mount (Castlevania, 2026-10-17).
    (* async_reg="true", preserve, dont_merge *) reg [1:0] disc_settled_sync=2'b00;
    always @(posedge clk_74a) disc_settled_sync<={disc_settled_sync[0],cd_disc_settled};
    // Registered: it feeds psx_boot_gate's asynchronous reset like bios_ready.
    (* preserve, dont_merge *) reg boot_disc_gate=1'b0;
    always @(posedge clk_74a) boot_disc_gate<=bios_go && disc_settled_sync[1];
    (* async_reg="true" *) reg [1:0] mc_idle74=0;
    reg boot_ready_card=0;
    always @(posedge clk_74a) begin mc_idle74<={mc_idle74[0],!mc_busy}; boot_ready_card<=(boot_disc_gate) && mc_idle74[1]; end
    assign memcard_load_done=(boot_disc_gate);
    // --restart-game: "Restart Game" (interact.json action, bridge 0x50000088):
    // the console is reset as at launch while restart_hold is high (2^16 clk_74a cycles).
    reg [15:0] restart_count=16'd0;
    reg restart_hold=1'b0;
    always @(posedge clk_74a) begin
        if (bridge_wr && bridge_addr==32'h50000088) restart_count<={16{1'b1}};
        else if (|restart_count) restart_count<=restart_count-1'b1;
        restart_hold<=|restart_count;
    end
    psx_boot_gate boot_gate (
        .host_clk(clk_74a),.cpu_clk(clk1x),.reset_async(!power_reset_n),.cpu_locked(cpu_locked),
        .host_run(reset_n && !restart_hold),.bios_ready(boot_ready_card),.freeze_toggle(bios_freeze_toggle),
        .cpu_reset(cpu_boot_reset),.freeze_ack(bios_freeze_ack));
    // The new freeze token cannot return until the CPU has also observed this
    // ready bit low. Core clear/guest writes take ownership only after the
    // final loader response, before the synchronized reset release.
    (* async_reg="true", preserve, dont_merge *) reg bios_ready_meta=0, bios_ready_cpu=0;
    always @(posedge clk1x or negedge cpu_locked) begin
        if(!cpu_locked) begin bios_ready_meta<=0;bios_ready_cpu<=0;end
        else begin bios_ready_meta<=bios_go;bios_ready_cpu<=bios_ready_meta;end
    end

    wire mem_clk, mem_reset;
    wire c_valid, c_ready, c_write, c_rsp, c_rsp_ready, c_error;
    wire [24:0] c_addr;
    wire [3:0] c_count;
    wire [127:0] c_data, c_read;
    wire [15:0] c_be;
    psx_mem_cdc loader_cdc (
        .src_clk(clk_74a), .dst_clk(clk1x), .reset_async(!power_reset_n || !cpu_locked),
        .s_valid(load_valid), .s_ready(load_ready), .s_write(load_write), .s_addr(load_addr),
        .s_halfwords(load_halfwords), .s_wdata(load_data), .s_byte_en(load_be),
        .s_rsp_valid(load_rsp), .s_rsp_ready(load_rsp_ready), .s_rsp_rdata(load_read), .s_rsp_error(load_error),
        .d_valid(c_valid), .d_ready(c_ready), .d_write(c_write), .d_addr(c_addr), .d_halfwords(c_count),
        .d_wdata(c_data), .d_byte_en(c_be), .d_rsp_valid(c_rsp), .d_rsp_ready(c_rsp_ready),
        .d_rsp_rdata(c_read), .d_rsp_error(c_error));
    wire cpu_locked;
    wire vram_chip_clk;   // --vram-full-rate: PSRAM chip clock source, clk3x shifted
    altera_pll #(.fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"),
        .operation_mode("normal"), .number_of_clocks(4), .pll_type("General"), .pll_subtype("General"),
        .output_clock_frequency0("33.868800 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
        .output_clock_frequency1("67.737600 MHz"), .phase_shift1("0 ps"), .duty_cycle1(50),
        .output_clock_frequency2("101.606400 MHz"), .phase_shift2("0 ps"), .duty_cycle2(50),
        .output_clock_frequency3("101.606400 MHz"), .phase_shift3("4716 ps"), .duty_cycle3(50)) cpu_pll (
        .refclk(clk_74a), .rst(!power_reset_n), .fbclk(1'b0), .fboutclk(), .locked(cpu_locked),
        .outclk({vram_chip_clk,clk3x,clk2x,clk1x}));
    wire memory_locked,mem_fast_clk,mem_forwarded_clk;
    // Stable configuration levels only. Intermediate host values may coalesce.
    // This reset is independent of guest warm reset and memory-stall CE.
    (* preserve, dont_merge *) reg config_reset=1;
    always @(posedge clk_74a or negedge cpu_locked)
        if(!cpu_locked) config_reset<=1; else config_reset<=!power_reset_n;
    wire config_current;
    psx_config_cdc #(.WIDTH(4)) host_config (
        .src_clk(clk_74a),.dst_clk(clk1x),.reset_async(config_reset),
        .src_data({biosregion_host,region_host}),
        .src_current(config_current),.dst_data({biosregion,region}));
    wire memory_transport_reset=!power_reset_n || !cpu_locked || !memory_locked;
    wire memory_client_reset,shared_initialized,shared_idle,shared_fault;
    wire memory_service_ce,main_source_idle,main_service_idle,main_fault,spu_source_idle,spu_fault;
    wire [2:0] packet_valid,packet_write,packet_ready,packet_return,packet_error,packet_return_ready;
    wire [2:0][24:0] packet_addr;
    wire [2:0][3:0] packet_count;
    wire [2:0][127:0] packet_data,packet_read;
    wire [2:0][15:0] packet_mask;
    wire [3:0] word_valid,word_write,word_ready,word_return;
    wire [3:0][23:0] word_addr;
    wire [3:0][31:0] word_data;
    wire [3:0][3:0] word_mask;
    wire [31:0] word_read;
    // Each reference pin reaches two PLL locations. CPU/video use clk_74a;
    // memory/audio use clk_74b. Both refs are nominal74.25MHz; all memory
    // clocks/4ns relative phase remain generated by this one PLL.
    psx_mem_clocks memory_clocks (.clk_74a(clk_74b),.reset_async(!power_reset_n),
        .clk_sys(mem_clk),.clk_mem(mem_fast_clk),.clk_dram(mem_forwarded_clk),.locked(memory_locked));
    assign mem_initialized=shared_initialized;
    assign mem_reset=memory_transport_reset || memory_client_reset;
    assign clkvid=video_rgb_clock;
    (* async_reg="true" *) reg memory_fault_meta=0,memory_fault_sync=0;
    always @(posedge clk_74a) begin
        memory_fault_meta<=shared_fault || main_fault || spu_fault || vram_fault;
        memory_fault_sync<=memory_fault_meta;
    end
    wire mem_protocol_error=memory_fault_sync;
    assign reset=cpu_boot_reset;
    // --core-memory: SDRAM through psx_core_memory, VRAM on the PSRAMs
    assign c_error=1'b0, c_read=128'd0;
    assign main_fault=1'b0, spu_fault=1'b0, shared_fault=1'b0, memory_client_reset=1'b0;
    assign main_source_idle=1'b1, main_service_idle=1'b1, spu_source_idle=1'b1, shared_idle=1'b1;
    wire vram_fault=1'b0;
    // The SDRAM is ready 2^18 clk3x (2.6 ms) after the CPU PLL locks.
    reg [18:0] native_init_count=19'd0;
    always @(posedge clk3x)
        if (!cpu_locked) native_init_count<=19'd0;
        else if (!native_init_count[18]) native_init_count<=native_init_count+1'b1;
    assign shared_initialized=native_init_count[18];
    psx_core_memory native_memory (.clk1x(clk1x),.clk3x(clk3x),.init(!cpu_locked),.cpu_reset(reset),
        .ram_refresh(ram_refresh),.ram_hint_req(ram_hint_req),.ram_hint_adr(ram_hint_adr),.ram_hint_x(ram_hint_x),.ram_ena(ram_ena),.ram_rnw(ram_rnw),.ram_dma(ram_dma),.ram_cache(ram_cache),
        .ram_adr(ram_Adr),.ram_cntDMA(ram_cntDMA),.ram_dataWrite(ram_dataWrite),.ram_be(ram_be),
        .ram_done(ram_done),.ram_dataRead32(ram_dataRead32),.dma_wr(dma_wr),.dma_data(dma_data),
        .dma_reqprocessed(dma_reqprocessed),.cache_wr(cache_wr),.cache_data(cache_data),.cache_addr(cache_addr),
        .ram_dmafifo_adr(ram_dmafifo_adr),.ram_dmafifo_data(ram_dmafifo_data),
        .ram_dmafifo_empty(ram_dmafifo_empty),.ram_dmafifo_read(ram_dmafifo_read),
        .spuram_ena(spuram_ena),.spuram_voice(spuram_voice),.spuram_isvoice(spuram_isvoice),.spuram_rnw(spuram_rnw),.spuram_adr(spuram_Adr),.spuram_dataWrite(spuram_dataWrite),
        .spuram_be(spuram_be),.spuram_done(spuram_done),.spuram_dataRead(spuram_dataRead),
        .load_valid(c_valid),.load_addr(c_addr),.load_halfwords(c_count),.load_data(c_data),.load_be(c_be),
        .load_ready(c_ready),.load_rsp(c_rsp),.load_rsp_ready(c_rsp_ready),
        .dram_dq(dram_dq),.dram_a(dram_a),.dram_dqm(dram_dqm),.dram_ba(dram_ba),.dram_we_n(dram_we_n),
        .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_cke(dram_cke),.dram_clk(dram_clk));
    wire vram_park;   // card-holdoff: !reset_n through psx_memcard_slot's hold-off (clk_74a); synchronised inside psx_vram_psram
    wire [15:0] cram0_dq_out, cram1_dq_out;
    wire cram0_dq_oe, cram1_dq_oe;
    // --memcard-slot: memory card 1 data slot at bridge 0x20000000 (psx_memcard_slot)
    wire mc_busy, mc_aux_req, mc_aux_we, mc_aux_done, mc_card_write;
    wire memcard_load_done;
    wire memcard_overflow;   // clk_74a, sticky: a card/save bridge word was dropped
    wire save_ovf_clear;     // save-checksum: psx_save_exp1's pulse at every FINISH clears the slot's overflow
    wire [20:0] mc_aux_addr; wire [31:0] mc_aux_din, mc_aux_dout, memcard_rd_data;
    (* async_reg="true" *) reg [1:0] mc_reset2x=2'b11;
    always @(posedge clk2x) mc_reset2x<={mc_reset2x[0],!cpu_locked};
    psx_memcard_slot #(.SAVE_BASE(32'h3000_0000)) memcard_slot (.clk_74a(clk_74a),.bridge_addr(bridge_addr),.bridge_wr(bridge_wr),
        .bridge_wr_data(bridge_wr_data),.bridge_rd(bridge_rd),.bridge_rd_data(memcard_rd_data),.overflow(memcard_overflow),
        .clk2x(clk2x),.reset_2x(mc_reset2x[1]),.overflow_clear(save_ovf_clear),.busy(mc_busy),
        .aux_req(mc_aux_req),.aux_we(mc_aux_we),.aux_addr(mc_aux_addr),.aux_din(mc_aux_din),.aux_dout(mc_aux_dout),
        .aux_done(mc_aux_done),.card_write(mc_card_write),.load_done(memcard_load_done),
        .park_req(!reset_n),.park(vram_park));   // card-holdoff
    // --vram-full-rate: the chip clocks are vram_chip_clk gated by the
    // controller's enables (high half from the DDIO, low half 0).
    wire cram0_clk_en, cram1_clk_en;
    altddio_out #(.extend_oe_disable("OFF"), .intended_device_family("Cyclone V"), .invert_output("OFF"),
        .lpm_hint("UNUSED"), .lpm_type("altddio_out"), .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(2))
        vram_clk_ddio (.datain_h({cram1_clk_en,cram0_clk_en}), .datain_l(2'b00), .outclock(vram_chip_clk),
        .dataout({cram1_clk,cram0_clk}), .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0));
    // Save states (prepare_save_states.py): EXP1 device + APF save/load handshake.
    // The copy engine sits in front of the card slot on psx_vram_psram's aux port.
    wire cue_cmd_busy;   // save-readout-end
    wire save_trap_ctx;   // area061-exp1-gate
    wire save_trap, save_mode, save_cd_freeze, save_exp1_write, ss_aux_req, ss_aux_we, ss_aux_done;
    wire [2:0] save_disc;   // the disc the menu selected for mounting - 1, assigned at the end of the module
    wire [2:0] save_disc_set; wire save_disc_set_tgl, save_disc_silent, save_disc_settled, save_sel_stable, save_disc_wrong;   // save-disc-set
    wire [12:0] save_exp1_addr; wire [7:0] save_exp1_dataWrite, save_exp1_dataRead;
    wire [2:0] save_set_sel; wire [7:0] save_set_data; wire [11:0] save_timer_flags;
    wire [63:0] save_gpu_ranges;   /* gp0-wait-bound */ wire [63:0] save_cd_state;
    wire save_spu_hold, save_spu_quiet, save_spu_rden, save_spu_wren, save_spuram_req, save_spuram_rnw, save_spuram_done;
    wire [8:0] save_spu_adr; wire [31:0] save_spu_wdata, save_spu_rdata;
    wire [18:0] save_spuram_adr; wire [15:0] save_spuram_wdata, save_spuram_rdata;
    wire save_mdec_tap; wire [25:0] save_mdec_q;   // save-mdec-tap
    wire [20:0] ss_aux_addr; wire [31:0] ss_aux_din, ss_aux_dout;
    wire ss_supported, ss_start_ack, ss_start_busy, ss_start_ok, ss_start_err;
    wire ss_load_ack, ss_load_busy, ss_load_ok, ss_load_err, ss_start, ss_load;
    wire [31:0] ss_addr, ss_size, ss_maxloadsize;
    psx_save_exp1 #(.ROM_HEX("save-states/psx_save_rom40.hex"), .EXT_HEX("save-states/psx_save_rom_ext.hex"), .SAVE_BASE(32'h3000_0000), .SAVE_SIZE(32'h0040_0000)) save_exp1 (
        .clk2x(clk2x), .reset_2x(mc_reset2x[1]), .core_reset(reset),   // save-core-reset
        .bus_addr(save_exp1_addr), .bus_write(save_exp1_write), .bus_dataWrite(save_exp1_dataWrite),
        .bus_dataRead(save_exp1_dataRead), .trap(save_trap), .cpu_trap_ctx(save_trap_ctx), .save_mode(save_mode), .cd_freeze(save_cd_freeze), .cue_busy(cue_cmd_busy || fl_busy),
        .set_sel(save_set_sel), .set_data(save_set_data),
        .timer_flags(save_timer_flags), .gpu_ranges(save_gpu_ranges),
        .clk1x(clk1x), .spu_hold(save_spu_hold), .spu_quiet(save_spu_quiet), .spu_ss_adr(save_spu_adr),
        .spu_ss_wdata(save_spu_wdata), .spu_ss_rden(save_spu_rden), .spu_ss_wren(save_spu_wren), .spu_ss_rdata(save_spu_rdata),
        .spuram_req(save_spuram_req), .spuram_rnw(save_spuram_rnw), .spuram_adr(save_spuram_adr),
        .spuram_wdata(save_spuram_wdata), .spuram_rdata(save_spuram_rdata), .spuram_done(save_spuram_done),
        .aux_req(ss_aux_req), .aux_we(ss_aux_we), .aux_addr(ss_aux_addr), .aux_din(ss_aux_din),
        .aux_dout(ss_aux_dout), .aux_done(ss_aux_done),
        .up_req(mc_aux_req), .up_we(mc_aux_we), .up_addr(mc_aux_addr), .up_din(mc_aux_din),
        .up_dout(mc_aux_dout), .up_done(mc_aux_done),
        .clk_74a(clk_74a), .savestate_supported(ss_supported), .savestate_addr(ss_addr),
        .savestate_size(ss_size), .savestate_maxloadsize(ss_maxloadsize),
        .savestate_start(ss_start), .savestate_start_ack(ss_start_ack), .savestate_start_busy(ss_start_busy),
        .savestate_start_ok(ss_start_ok), .savestate_start_err(ss_start_err),
        .savestate_load(ss_load), .savestate_load_ack(ss_load_ack), .savestate_load_busy(ss_load_busy),
        .savestate_load_ok(ss_load_ok), .savestate_load_err(ss_load_err), .disc(save_disc), .core_held(!reset_n), .core_paused(isPaused),
        .disc_set(save_disc_set), .disc_set_tgl(save_disc_set_tgl), .disc_silent(save_disc_silent), .disc_settled(save_disc_settled), .disc_wrong(save_disc_wrong),
        .mdec_tap(save_mdec_tap), .mdec_q(save_mdec_q),
        .trackinfo_write(trackinfo_write), .trackinfo_addr(trackinfo_addr), .trackinfo_data(trackinfo_data[19:0]),   // save-disc-id
        .cd_state(save_cd_state),
        .overflow(memcard_overflow), .overflow_clear(save_ovf_clear));   // save-checksum
    // --vram-x3: controller on clk3x; psx_vram_x3 carries its DDR and aux ports to clk2x
    wire vx3_ddr_busy;
    wire [7:0] vx3_ddr_burstcnt;
    wire [24:0] vx3_ddr_addr;
    wire [63:0] vx3_ddr_dout;
    wire vx3_ddr_dout_ready;
    wire vx3_ddr_rd;
    wire [63:0] vx3_ddr_din;
    wire [7:0] vx3_ddr_be;
    wire vx3_ddr_we;
    wire vx3_aux_req;
    wire vx3_aux_we;
    wire [20:0] vx3_aux_addr;
    wire [31:0] vx3_aux_din;
    wire vx3_aux_done;
    wire vx3_card_write;
    wire [15:0] cram0_dq_oe_pin, cram1_dq_oe_pin;
    psx_vram_x3 vram_x3 (.clk2x(clk2x),.clk3x(clk3x),.reset(!cpu_locked),.ddr_busy(ddr3_BUSY),.c_busy(vx3_ddr_busy),.ddr_burstcnt(ddr3_BURSTCNT),.c_burstcnt(vx3_ddr_burstcnt),.ddr_addr(ddr3_ADDR[27:3]),.c_addr(vx3_ddr_addr),.ddr_dout(ddr3_DOUT),.c_dout(vx3_ddr_dout),.ddr_dout_ready(ddr3_DOUT_READY),.c_dout_ready(vx3_ddr_dout_ready),.ddr_rd(ddr3_RD),.c_rd(vx3_ddr_rd),.ddr_din(ddr3_DIN),.c_din(vx3_ddr_din),.ddr_be(ddr3_BE),.c_be(vx3_ddr_be),.ddr_we(ddr3_WE),.c_we(vx3_ddr_we),.aux_req(ss_aux_req),.c_aux_req(vx3_aux_req),.aux_we(ss_aux_we),.c_aux_we(vx3_aux_we),.aux_addr(ss_aux_addr),.c_aux_addr(vx3_aux_addr),.aux_din(ss_aux_din),.c_aux_din(vx3_aux_din),.aux_done(ss_aux_done),.c_aux_done(vx3_aux_done),.card_write(mc_card_write),.c_card_write(vx3_card_write));
    psx_vram_psram #(.SAVE_AUX(1), .FULL_RATE(1'b1), .LATENCY(6), .CLK_KHZ(101606), .SLOW_DIV(3), .OUT_REG(1'b1)) vram (.clk(clk3x),.reset(!cpu_locked),.park(vram_park),
        .ddr_busy(vx3_ddr_busy),.ddr_burstcnt(vx3_ddr_burstcnt),.ddr_addr(vx3_ddr_addr),.ddr_dout(vx3_ddr_dout),
        .ddr_dout_ready(vx3_ddr_dout_ready),.ddr_rd(vx3_ddr_rd),.ddr_din(vx3_ddr_din),.ddr_be(vx3_ddr_be),.ddr_we(vx3_ddr_we),
        .aux_req(vx3_aux_req),.aux_we(vx3_aux_we),.aux_addr(vx3_aux_addr),.aux_din(vx3_aux_din),.aux_dout(ss_aux_dout),
        .aux_done(vx3_aux_done),.card_write(vx3_card_write),
        .cram0_a(cram0_a),.cram0_dq_out(cram0_dq_out),.cram0_dq_oe(cram0_dq_oe),.cram0_dq_oe_pin(cram0_dq_oe_pin),.cram0_dq_in(cram0_dq),
        .cram0_clk(cram0_clk_en),.cram0_adv_n(cram0_adv_n),.cram0_cre(cram0_cre),.cram0_ce0_n(cram0_ce0_n),
        .cram0_ce1_n(cram0_ce1_n),.cram0_oe_n(cram0_oe_n),.cram0_we_n(cram0_we_n),.cram0_ub_n(cram0_ub_n),.cram0_lb_n(cram0_lb_n),
        .cram1_a(cram1_a),.cram1_dq_out(cram1_dq_out),.cram1_dq_oe(cram1_dq_oe),.cram1_dq_oe_pin(cram1_dq_oe_pin),.cram1_dq_in(cram1_dq),
        .cram1_clk(cram1_clk_en),.cram1_adv_n(cram1_adv_n),.cram1_cre(cram1_cre),.cram1_ce0_n(cram1_ce0_n),
        .cram1_ce1_n(cram1_ce1_n),.cram1_oe_n(cram1_oe_n),.cram1_we_n(cram1_we_n),.cram1_ub_n(cram1_ub_n),.cram1_lb_n(cram1_lb_n));
    genvar cram0_i;   // --vram-x3: one IOE output-enable register per DQ pin
    generate for (cram0_i = 0; cram0_i < 16; cram0_i = cram0_i + 1) begin : cram0_dq_pin
        assign cram0_dq[cram0_i] = cram0_dq_oe_pin[cram0_i] ? cram0_dq_out[cram0_i] : 1'bz;
    end endgenerate
    genvar cram1_i;   // --vram-x3: one IOE output-enable register per DQ pin
    generate for (cram1_i = 0; cram1_i < 16; cram1_i = cram1_i + 1) begin : cram1_dq_pin
        assign cram1_dq[cram1_i] = cram1_dq_oe_pin[cram1_i] ? cram1_dq_out[cram1_i] : 1'bz;
    end endgenerate
    wire video_locked;
    altera_pll #(.fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"),
        .operation_mode("normal"), .number_of_clocks(2), .pll_type("General"), .pll_subtype("General"),
        .output_clock_frequency0("53.693166 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
        .output_clock_frequency1("53.693166 MHz"), .phase_shift1("4656 ps"), .duty_cycle1(50)) video_pll (
        .refclk(clk_74a), .rst(!power_reset_n), .fbclk(1'b0), .fboutclk(), .locked(video_locked),
        .outclk({video_rgb_clock_90,video_rgb_clock}));
    
    // Discs from the SD card (psx_cd_stream): disc slot 0, read by APF
    // target commands into bridge windows at 0x24000000; lid closed.
    wire cd_slot_update, cd_target_read, cd_target_done, cd_host_busy, cd_read_error;
    wire cd_disc_change_done, cd_disc_pending, cd_stream_idle, cd_table_active;
    wire [15:0] cd_slot_update_id, cd_target_id; wire [31:0] cd_slot_update_size, cd_table_q;
    wire [31:0] cd_target_offset, cd_target_bridge, cd_target_length; wire [2:0] cd_target_error;
    wire [9:0] cd_table_addr; wire [7:0] cd_disc_generation; wire [19:0] cd_sector_count;
    wire cd_disc_settled;
    wire cd_stream_reset=!power_reset_n || !cpu_locked;
    // Disc swap (psx_disc_swap): a reloaded disc file opens the lid, the
    // loader remounts the slot, then the lid closes (make test-cd-swap-apf).
    wire swap_change_req, swap_change_done, swap_lid_open, swap_busy, swap_select_strobe, cd_guest_idle;
    wire [15:0] swap_slot_id;
    wire disc_menu_request;
    wire [3:0] cd_discs_present;
    psx_disc_swap disc_swap (.clk(clk1x), .reset(cd_stream_reset), .manual_lid_open(1'b0), .swap_request(disc_menu_request),
        .disc_pending(cd_disc_pending), .quiet(cd_guest_idle || save_disc_silent), .change_req(swap_change_req), .change_done(swap_change_done),
        .lid_open(swap_lid_open), .busy(swap_busy));
    // "Swap Discs" menu setting (interact.json list, bridge 0x50000044, remembered
    // by the Pocket): psx_disc_menu swaps to that disc's slots in the same
    // game file (--disc-menu). The value is taken from whichever byte holds
    // it: checkbox values were seen outside bit 0 on hardware.
    reg [2:0] disc_setting=0;
    // save-disc-set: the save routine's DISC_SET takes the place of a menu write (toggle from clk2x;
    // save_disc_set is stable long before the synchronised toggle arrives)
    (* async_reg="true", preserve, dont_merge *) reg [1:0] save_disc_set_sync=2'b00;
    reg save_disc_set_seen=1'b0;
    always @(posedge clk_74a) begin
        save_disc_set_sync<={save_disc_set_sync[0],save_disc_set_tgl};
        save_disc_set_seen<=save_disc_set_sync[1];
        if (bridge_wr && bridge_addr==32'h50000044)
            disc_setting<=bridge_wr_data[2:0]|bridge_wr_data[10:8]|bridge_wr_data[18:16]|bridge_wr_data[26:24];
        else if (save_disc_set_sync[1]!=save_disc_set_seen) disc_setting<=save_disc_set;
    end
    psx_disc_menu #(.FIRST_SLOT(16'd101), .STEP(16'd100), .DISCS(5)) disc_menu (.clk(clk1x), .reset(cd_stream_reset),
        .disc_setting(disc_setting), .change_req(swap_change_req), .change_done(swap_change_done),
        .disc_slot_id(swap_slot_id), .disc_select_strobe(swap_select_strobe),
        .disc_change_done(cd_disc_change_done), .discs_present(cd_discs_present), .swap_request(disc_menu_request),
        .selected_disc(save_menu_disc), .selection_stable(save_sel_stable));   // save-disc-set, save-disc-wrong
    // save-disc-wrong (audit-059 #17): DISC is the cue reader's disc in the drive while a cue is mounted
    wire [2:0] save_menu_disc; wire [3:0] cue_cur_disc;
    (* async_reg="true", preserve, dont_merge *) reg [4:0] save_cue_disc_sync0=5'd0, save_cue_disc_sync1=5'd0;
    always @(posedge clk1x) begin save_cue_disc_sync0<={cue_mounted,cue_cur_disc}; save_cue_disc_sync1<=save_cue_disc_sync0; end
    assign save_disc = !save_cue_disc_sync1[4] ? save_menu_disc : save_cue_disc_sync1[3:0]==4'd0 ? 3'd0 : save_cue_disc_sync1[2:0]-3'd1;
    assign LIDopen=swap_lid_open;
    reg cd_table_grant=0;
    always @(posedge clk_74a) cd_table_grant<=cd_table_active;
    psx_cd_stream #(.DEFAULT_SLOT(16'd101), .MAX_TRACKS(1), .TRACK_STRIDE(16'd1), .DISC_STEP(16'd100), .TABLE_OFFSET(16'd1), .NBUF(4)) disc_stream (.host_clk(clk_74a), .host_reset(cd_stream_reset), .bridge_wr(cue_s_bridge_wr),
        .bridge_addr(cue_s_bridge_addr), .bridge_data(cue_s_bridge_data), .allcomplete(cue_s_allcomplete),
        .slot_update(cd_slot_update), .slot_update_id(cd_slot_update_id), .slot_update_size(cd_slot_update_size),
        .table_active(cd_table_active), .table_grant(cue_table_grant && cd_table_grant), .table_addr(cd_table_addr), .table_q(cue_table_view),
        .target_read(cd_target_read), .target_ready(cue_u_ready), .target_id(cd_target_id), .target_offset(cd_target_offset),
        .target_bridge(cd_target_bridge), .target_length(cd_target_length), .target_done(cd_target_done),
        .target_error(cd_target_error), .host_busy(cd_host_busy), .read_error(cd_read_error),
        .clk(clk1x), .reset(cd_stream_reset), .host_region(2'd2), .disc_slot_id(swap_slot_id), .disc_select_strobe(swap_select_strobe),
        .disc_change_done(cd_disc_change_done), .has_disc(hasCD), .discs_present(cd_discs_present), .guest_idle(cd_guest_idle), .disc_settled(cd_disc_settled), .disc_pending(cd_disc_pending),
        .cd_hps_req(cd_hps_req), .cd_hps_lba(cd_hps_lba), .cd_hps_ack(cd_hps_ack), .cd_hps_write(cd_hps_write),
        .cd_hps_data(cd_hps_data), .disc_generation(cd_disc_generation), .sector_count(cd_sector_count),
        .stream_idle(cd_stream_idle), .trackinfo_addr(trackinfo_addr), .trackinfo_data(trackinfo_data),
        .trackinfo_write(trackinfo_write));
    // --cue-mount: a .cue or .bin picked from the launch list (slot 0) or
    // with Load disc becomes the one-file disc.
    wire cue_apf_target_dataslot_read, cue_apf_target_dataslot_getfile, cue_apf_target_dataslot_openfile;
    wire cue_apf_target_dataslot_done, cue_apf_dataslot_update, cue_s_bridge_wr, cue_u_ready, cue_mounted, cue_mount_failed, cue_in_menu;
    wire cue_s_allcomplete, cue_table_grant;
    wire [2:0] cue_apf_target_dataslot_err; wire [15:0] cue_apf_target_dataslot_id, cue_apf_dataslot_update_id;
    wire [31:0] cue_apf_target_dataslot_slotoffset, cue_apf_target_dataslot_bridgeaddr, cue_apf_target_dataslot_length;
    wire [31:0] cue_apf_dataslot_update_size, cue_apf_target_buffer_param_struct, cue_apf_target_buffer_resp_struct;
    wire [31:0] cue_s_bridge_addr, cue_s_bridge_data, cue_table_view, cue_struct_rd;
    psx_cue_mount #(.LIBCRYPT(1), .FIRMWARE0("psx_cue_fw0.hex"), .FIRMWARE1("psx_cue_fw1.hex"), .FIRMWARE2("psx_cue_fw2.hex"), .FIRMWARE3("psx_cue_fw3.hex")) cue_mount (.clk(clk_74a), .reset(cd_stream_reset), .in_menu(cue_in_menu),
        .allcomplete(dataslot_allcomplete), .s_allcomplete(cue_s_allcomplete), .disc_setting(disc_setting),
        .bridge_wr(bridge_wr), .bridge_rd(bridge_rd), .bridge_addr(bridge_addr), .bridge_data(bridge_wr_data), .struct_rd_data(cue_struct_rd),
        .slot_update(cue_apf_dataslot_update), .slot_update_id(cue_apf_dataslot_update_id), .slot_update_size(cue_apf_dataslot_update_size),
        .s_slot_update(cd_slot_update), .s_slot_update_id(cd_slot_update_id), .s_slot_update_size(cd_slot_update_size),
        .s_bridge_wr(cue_s_bridge_wr), .s_bridge_addr(cue_s_bridge_addr), .s_bridge_data(cue_s_bridge_data),
        .table_addr(cd_table_addr), .table_q(cd_table_q), .table_view(cue_table_view), .table_grant(cue_table_grant),
        .u_read(cd_target_read), .u_ready(cue_u_ready), .u_id(cd_target_id), .u_offset(cd_target_offset),
        .u_bridge(cd_target_bridge), .u_length(cd_target_length), .u_done(cd_target_done), .u_error(cd_target_error),
        .d_read(cue_apf_target_dataslot_read), .d_getfile(cue_apf_target_dataslot_getfile), .d_openfile(cue_apf_target_dataslot_openfile),
        .d_id(cue_apf_target_dataslot_id), .d_offset(cue_apf_target_dataslot_slotoffset), .d_bridge(cue_apf_target_dataslot_bridgeaddr),
        .d_length(cue_apf_target_dataslot_length), .d_done(fl_c_done), .d_error(cue_apf_target_dataslot_err), .d_abort(cue_apf_target_dataslot_abort), .save_hold(save_cd_freeze), .cmd_busy_o(cue_cmd_busy),
        .param_struct(cue_apf_target_buffer_param_struct), .resp_struct(cue_apf_target_buffer_resp_struct),
        .cue_mounted(cue_mounted), .mount_failed(cue_mount_failed), .cur_disc_o(cue_cur_disc));
    psx_memcard_flush memcard_flush (.clk(clk_74a),.clk2x(clk2x),.card_write(mc_card_write),   // card-flush (#18)
        .enable(memcard_load_done && reset_n),.hold(save_cd_freeze || pause),
        .c_read(cue_apf_target_dataslot_read),.c_getfile(cue_apf_target_dataslot_getfile),.c_openfile(cue_apf_target_dataslot_openfile),
        .c_id(cue_apf_target_dataslot_id),.c_offset(cue_apf_target_dataslot_slotoffset),.c_bridge(cue_apf_target_dataslot_bridgeaddr),
        .c_length(cue_apf_target_dataslot_length),.c_busy(cue_cmd_busy),.c_done(fl_c_done),
        .c_abort(cue_apf_target_dataslot_abort),.t_abort(fl_t_abort),   // cmd-abort-bridge
        .t_read(fl_t_read),.t_write(fl_t_write),.t_getfile(fl_t_getfile),.t_openfile(fl_t_openfile),
        .t_id(fl_t_id),.t_offset(fl_t_offset),.t_bridge(fl_t_bridge),.t_length(fl_t_length),
        .t_done(cue_apf_target_dataslot_done),.t_error(cue_apf_target_dataslot_err),.busy(fl_busy),
        .dirty(),.last_error(),.flushes());
    // APF scaler protocol: one-clock HS/VS pulses, RGB zero outside DE
    // (nonzero RGB on an HS with DE low selects scaler slots).
    wire apf_hs, apf_vs, apf_de, apf_skip; wire [23:0] apf_rgb;
    wire apf_weave=1'b1;
    reg deint_set=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000084) deint_set<=|bridge_wr_data;
    (* async_reg="true" *) reg [1:0] deint_sync=2'b00;
    always @(posedge video_rgb_clock) deint_sync<={deint_sync[0],deint_set};
    reg overscan_set=1'b1;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h5000005C) overscan_set<=|bridge_wr_data;
    (* async_reg="true" *) reg [1:0] overscan_sync=2'b11;
    always @(posedge video_rgb_clock) overscan_sync<={overscan_sync[0],overscan_set};
    reg stretch_set=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000048) stretch_set<=|bridge_wr_data;
    (* async_reg="true" *) reg [1:0] stretch_sync=2'b00;
    always @(posedge video_rgb_clock) stretch_sync<={stretch_sync[0],stretch_set};
    wire apf_swap=1'b0;
    wire apf_blank_video;
    psx_video_blank_cdc apf_blank_cdc (
        .video_clk(video_rgb_clock),.blank_async(cpu_boot_reset),
        .blank_video(apf_blank_video));
    psx_apf_video_wide #(.FILL_DISP(1), .FILL_LEAD(1), .INTERLACE_FEATURE(1), .FIELD_INVERT(1), .PAL288(1), .HYBRID(1), .LEAD_LINE(2), .VS_ON_HS(1), .ASPECT(1), .PAL_TIMING(1), .CROP_LINES(1), .SLOT368(1), .DBL320(1), .FILL_DETECT(1), .OVERSCAN_BLANK(1), .FILL_CENTER(1), .EVEN_LINES(1), .WEAVE576(1), .PAL_SHAPE(1), .FILL_BLEND(1), .PACE(1), .BOB480(1), .BOB_SMOOTH(2), .BOB_SET(1)) apf_video (.clk(video_rgb_clock), .ce(video_ce),
        .hsync(hsync), .vsync(vsync), .hblank(hblank), .vblank(psx_vblank), .dispblank(psx_dispblank), .interlace(video_interlace), .blank(apf_blank_video), .weave(apf_weave), .field_swap(apf_swap), .bob_en(!deint_sync[1]), .pal_in(video_isPal), .hide_overscan(overscan_sync[1]), .stretch(stretch_sync[1]),
        .rgb_in({video_r,video_g,video_b}), .hs(apf_hs), .vs(apf_vs), .de(apf_de), .skip(apf_skip), .rgb(apf_rgb),
        .xo_we(xo_we), .xo_wb(xo_wb), .xo_rb(xo_rb), .xo_wx(xo_wx), .xo_wlen(xo_wlen), .xo_ce_line(xo_ce_line));   // az-scan-shared
    assign video_skip=apf_skip, video_rgb=apf_rgb;
    assign video_de=apf_de, video_hs=apf_hs, video_vs=apf_vs;
    wire audio_sclk, audio_locked, sound_out_valid, sound_running;
    mf_audio_pll audio_pll (.refclk(clk_74b),.rst(!power_reset_n),
        .outclk_0(audio_mclk),.outclk_1(audio_sclk),.locked(audio_locked));
    // audio-guard (#21): sticky audio-PLL lock with a timeout, self-recovery after a fatal fault
    wire audio_reset_async;
    wire audio_fault;
    wire [7:0] audio_status;
    psx_audio_guard audio_guard (.clk(clk1x),.rst_n(cpu_locked),.pll_locked(audio_locked),
        .restart(ram_refresh),.fatal(audio_status[0]),.reset_async(audio_reset_async),.clock_good(),
        .timed_out(audio_lock_timed_out),.recovered(audio_recovered));
    psx_audio_bridge #(.COEFFICIENT_FILE("pocket-audio/coefficients/audio-sinc-mirror.hex18")) audio_stream (
        .src_clk(clk1x),.audio_clk(audio_mclk),.reset_async(audio_reset_async),
        .src_running(sound_running),.src_valid(sound_out_valid),.src_frame({sound_out_right,sound_out_left}),
        .src_full(),.src_overflow(),.frame_tick(),.output_frame(),.buffered_frames(),.fault(audio_fault),.status(audio_status),
        .rate_correction(),.audio_lrck(audio_lrck),.audio_dac(audio_dac));
    always @(posedge clk_74a) begin
        if(bridge_wr && bridge_addr==32'h11000018) pause<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h1100001c) hps_busy<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000020) biosregion_host<=bridge_wr_data[1:0];
        if(bridge_wr && bridge_addr==32'h1100009c) region_host<=bridge_wr_data[1:0];
        if(bridge_wr && bridge_addr==32'h110000f8) memcard1_load<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h110000fc) memcard2_load<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000100) memcard_save<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000104) memcard1_mounted<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000118) memcard1_ack<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h1100011c) memcard1_write<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000120) memcard1_addr<=bridge_wr_data[8:0];
        if(bridge_wr && bridge_addr==32'h11000124) memcard1_dataIn<=bridge_wr_data[15:0];
        if(bridge_wr && bridge_addr==32'h1100012c) memcard2_mounted<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000130) memcard2_available<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000140) memcard2_ack<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000144) memcard2_write<=bridge_wr_data[0:0];
        if(bridge_wr && bridge_addr==32'h11000148) memcard2_addr<=bridge_wr_data[8:0];
        if(bridge_wr && bridge_addr==32'h1100014c) memcard2_dataIn<=bridge_wr_data[15:0];
        if(bridge_wr && bridge_addr==32'h11000154) isPal<=bridge_wr_data[0:0];
    end
    // --turbo-setting: "Turbo" (interact.json, bridge 0x50000080): Off (0, default) / On.
    reg turbo_set=1'b0;
    always @(posedge clk_74a) if (bridge_wr && bridge_addr==32'h50000080) turbo_set<=|bridge_wr_data;
    (* async_reg="true" *) reg [1:0] turbo_sync=2'b00;
    always @(posedge clk1x) turbo_sync<={turbo_sync[0],turbo_set};
    psx_mister_psx_top_resource psx (.save_trap(save_trap),.save_trap_ctx(save_trap_ctx),.save_mode(save_mode),.save_cd_freeze(save_cd_freeze),.save_exp1_addr(save_exp1_addr),.save_exp1_write(save_exp1_write),.save_exp1_dataWrite(save_exp1_dataWrite),.save_exp1_dataRead(save_exp1_dataRead),.save_set_sel(save_set_sel),.save_set_data(save_set_data),.save_timer_flags(save_timer_flags),.save_gpu_ranges(save_gpu_ranges),.save_cd_state(save_cd_state),.save_spu_hold(save_spu_hold),.save_spu_quiet(save_spu_quiet),.save_spu_adr(save_spu_adr),.save_spu_wdata(save_spu_wdata),.save_spu_rden(save_spu_rden),.save_spu_wren(save_spu_wren),.save_spu_rdata(save_spu_rdata),.save_spuram_req(save_spuram_req),.save_spuram_rnw(save_spuram_rnw),.save_spuram_adr(save_spuram_adr),.save_spuram_wdata(save_spuram_wdata),.save_spuram_rdata(save_spuram_rdata),.save_spuram_done(save_spuram_done),.save_mdec_tap(save_mdec_tap),.save_mdec_q(save_mdec_q),.fast_bios_en(fast_bios_sync[1]),.turbo_en(turbo_sync[1]),.clk1x(clk1x),
.clk2x(clk2x),
.clk3x(clk3x),
.clkvid(clkvid),
.reset(reset),
.isPaused(isPaused),.memory_service_ce(memory_service_ce),
.pause(pause),
.hps_busy(hps_busy),
.biosregion(biosregion),
.ram_refresh(ram_refresh),
.ram_hint_req(ram_hint_req),.ram_hint_adr(ram_hint_adr),.ram_hint_x(ram_hint_x),
.ram_dataWrite(ram_dataWrite),
.ram_dataRead32(ram_dataRead32),
.ram_Adr(ram_Adr),
.ram_cntDMA(ram_cntDMA),
.ram_be(ram_be),
.ram_rnw(ram_rnw),
.ram_ena(ram_ena),
.ram_dma(ram_dma),
.ram_cache(ram_cache),
.ram_done(ram_done),
.ram_dmafifo_adr(ram_dmafifo_adr),
.ram_dmafifo_data(ram_dmafifo_data),
.ram_dmafifo_empty(ram_dmafifo_empty),
.ram_dmafifo_read(ram_dmafifo_read),
.cache_wr(cache_wr),
.cache_data(cache_data),
.cache_addr(cache_addr),
.dma_wr(dma_wr),
.dma_reqprocessed(dma_reqprocessed),
.dma_data(dma_data),
.ddr3_BUSY(ddr3_BUSY),
.ddr3_DOUT(ddr3_DOUT),
.ddr3_DOUT_READY(ddr3_DOUT_READY),
.ddr3_BURSTCNT(ddr3_BURSTCNT),
.ddr3_ADDR(ddr3_ADDR),
.ddr3_DIN(ddr3_DIN),
.ddr3_BE(ddr3_BE),
.ddr3_WE(ddr3_WE),
.ddr3_RD(ddr3_RD),
.region(region),
.region_out(region_out),
.hasCD(hasCD),
.LIDopen(LIDopen),
.trackinfo_data(trackinfo_data),
.trackinfo_addr(trackinfo_addr),
.trackinfo_write(trackinfo_write),
.resetFromCD(resetFromCD),
.cd_hps_req(cd_hps_req),
.cd_hps_lba(cd_hps_lba),
.cd_hps_lba_sim(cd_hps_lba_sim),
.cd_hps_ack(cd_hps_ack),
.cd_hps_write(cd_hps_write),
.cd_hps_data(cd_hps_data),
.spuram_dataWrite(spuram_dataWrite),
.spuram_Adr(spuram_Adr),
.spuram_be(spuram_be),
.spuram_rnw(spuram_rnw),
.spuram_ena(spuram_ena),
.spuram_voice(spuram_voice),.spuram_isvoice(spuram_isvoice),   // spu-voice-sets
.spuram_dataRead(spuram_dataRead),
.spuram_done(spuram_done),
.memcard_changed(memcard_changed),
.saving_memcard(saving_memcard),
.memcard1_load(memcard1_load),
.memcard2_load(memcard2_load),
.memcard_save(memcard_save),
.memcard1_mounted(memcard1_mounted),
.memcard1_available(memcard1_available),
.memcard1_rd(memcard1_rd),
.memcard1_wr(memcard1_wr),
.memcard1_lba(memcard1_lba),
.memcard1_ack(memcard1_ack),
.memcard1_write(memcard1_write),
.memcard1_addr(memcard1_addr),
.memcard1_dataIn(memcard1_dataIn),
.memcard1_dataOut(memcard1_dataOut),
.memcard2_mounted(memcard2_mounted),
.memcard2_available(memcard2_available),
.memcard2_rd(memcard2_rd),
.memcard2_wr(memcard2_wr),
.memcard2_lba(memcard2_lba),
.memcard2_ack(memcard2_ack),
.memcard2_write(memcard2_write),
.memcard2_addr(memcard2_addr),
.memcard2_dataIn(memcard2_dataIn),
.memcard2_dataOut(memcard2_dataOut),
.isPal(isPal),
.hsync(hsync),
.vsync(vsync),
.hblank(hblank),
.vblank(psx_vblank),
.dispblank(psx_dispblank),
.DisplayWidth(DisplayWidth),
.DisplayHeight(DisplayHeight),
.DisplayOffsetX(DisplayOffsetX),
.DisplayOffsetY(DisplayOffsetY),
.video_ce(video_ce),
.video_interlace(video_interlace),
.video_r(video_r),
.video_g(video_g),
.video_b(video_b),
.video_isPal(video_isPal),
.video_fbmode(video_fbmode),
.video_fb24(video_fb24),
.video_hResMode(video_hResMode),
.video_frameindex(video_frameindex),
.joypad1_KeyTriangle(joypad1_KeyTriangle),
.joypad1_KeyCircle(joypad1_KeyCircle),
.joypad1_KeyCross(joypad1_KeyCross),
.joypad1_KeySquare(joypad1_KeySquare),
.joypad1_KeySelect(joypad1_KeySelect),
.joypad1_KeyStart(joypad1_KeyStart),
.joypad1_KeyRight(joypad1_KeyRight),
.joypad1_KeyLeft(joypad1_KeyLeft),
.joypad1_KeyUp(joypad1_KeyUp),
.joypad1_KeyDown(joypad1_KeyDown),
.joypad1_KeyR1(joypad1_KeyR1),
.joypad1_KeyR2(joypad1_KeyR2),
.joypad1_KeyR3(joypad1_KeyR3),
.joypad1_KeyL1(joypad1_KeyL1),
.joypad1_KeyL2(joypad1_KeyL2),
.joypad1_KeyL3(joypad1_KeyL3),
.pad_dualshock(pad_dualshock),
.pad2_buttons(pad2_buttons),
.pad2_present(pad2_present),
.pad2_sticks(pad2_sticks),
.pad_sticks(pad_sticks_mapped),
.joypad1_rumble(joypad1_rumble),
.joypad2_rumble(joypad2_rumble),
.joypad3_rumble(joypad3_rumble),
.joypad4_rumble(joypad4_rumble),
.padMode(padMode),
.transmitValueSnac(transmitValueSnac),
.selectedPort1Snac(selectedPort1Snac),
.selectedPort2Snac(selectedPort2Snac),
.clk9Snac(clk9Snac),
.beginTransferSnac(beginTransferSnac),
.snac_port1(snac_port1),
.snac_port2(snac_port2),
.irq10Snac_in(irq10Snac),
.actionNextSnac_in(actionNextSnac),
.receiveValidSnac_in(receiveValidSnac),
.ackSnac_in(ackSnac),
.receiveBufferSnac_in(receiveBufferSnac),
.snac_mc(snac_cards),
.sound_out_left(sound_out_left),
.sound_out_right(sound_out_right),.sound_out_valid(sound_out_valid),.sound_running(sound_running));
    // save-disc-set: settled (clk1x levels; the cue firmware's table grant is a clk_74a level)
    (* async_reg="true", preserve, dont_merge *) reg [1:0] save_cue_grant_sync=2'b00;
    always @(posedge clk1x) save_cue_grant_sync<={save_cue_grant_sync[0],cue_table_grant};
    assign save_disc_settled = cd_disc_settled && !swap_busy && !disc_menu_request && save_sel_stable && save_cue_grant_sync[1];
    (* async_reg="true", preserve, dont_merge *) reg [1:0] save_disc_wrong_sync=2'b00;   // clk_74a levels
    // save-disc-wrong: the last disc the cue reader tried did not mount (cue_mounted or not; audit-059 #15)
    always @(posedge clk1x) save_disc_wrong_sync<={save_disc_wrong_sync[0],cue_mount_failed};
    assign save_disc_wrong = save_disc_wrong_sync[1];
endmodule
`default_nettype wire

// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// Audio bridge reset policy (public issue #21, "no sound").
//
// Before: the bridge was held in reset while the fractional audio PLL's
// `locked` was low, and reset again whenever it dropped. A unit whose lock
// flag never rises or chatters stays silent or restarts LRCK over and over.
// Analogue's template cores ignore `locked`.
//
// Here, in the source clock (clk1x, 33.8688 MHz):
//  - clock_good latches once `locked` has stayed high for one whole tick
//    (2^TICK_BITS clocks, 0.97 ms at 15), or after TIMEOUT_TICKS ticks
//    (9.7 ms) whatever `locked` does. It stays set until rst_n (cpu_locked)
//    falls. The PLL runs from power-on either way; the timeout only stops
//    waiting for a flag the template cores never read.
//  - Recovery: the bridge's fatal fault (source overflow or missed output
//    deadline) mutes it until reset. If `fatal` stays high for RECOVER_TICKS
//    whole ticks (output is muted meanwhile), reset_async is raised for one
//    tick, which clears the fault and refills the FIFO; then counting starts
//    again. recovered (sticky) and timed_out (sticky) are diagnostics.
//  - reset_async = restart || !clock_good || recovering, registered.
module psx_audio_guard #(
    parameter integer TICK_BITS = 15,
    parameter integer TIMEOUT_TICKS = 10,
    parameter integer RECOVER_TICKS = 2
) (
    input  wire clk,
    input  wire rst_n,        // async, clk's PLL lock (cpu_locked)
    input  wire pll_locked,   // async, audio PLL lock
    input  wire restart,      // clk, game start/restart (ram_refresh)
    input  wire fatal,        // async, bridge status[0] (audio clock)
    output reg  reset_async = 1'b1,
    output reg  clock_good = 1'b0,
    output reg  timed_out = 1'b0,
    output reg  recovered = 1'b0
);
    (* async_reg="true", preserve, dont_merge *) reg lock_meta = 1'b0, lock_sync = 1'b0;
    (* async_reg="true", preserve, dont_merge *) reg fatal_meta = 1'b0, fatal_sync = 1'b0;
    reg [TICK_BITS-1:0] prescale = {TICK_BITS{1'b0}};
    reg [3:0] ticks = 4'd0;
    reg lock_dropped = 1'b1, recovering = 1'b0;
    wire tick = &prescale;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lock_meta <= 1'b0; lock_sync <= 1'b0; fatal_meta <= 1'b0; fatal_sync <= 1'b0;
            prescale <= {TICK_BITS{1'b0}}; ticks <= 4'd0; lock_dropped <= 1'b1;
            recovering <= 1'b0; clock_good <= 1'b0; timed_out <= 1'b0; recovered <= 1'b0;
            reset_async <= 1'b1;
        end else begin
            lock_meta <= pll_locked; lock_sync <= lock_meta;
            fatal_meta <= fatal; fatal_sync <= fatal_meta;
            prescale <= prescale + 1'b1;
            if (!lock_sync) lock_dropped <= 1'b1;
            if (tick) begin
                lock_dropped <= !lock_sync;
                recovering <= 1'b0;
                if (!clock_good) begin
                    ticks <= ticks + 4'd1;
                    if (!lock_dropped && lock_sync) clock_good <= 1'b1;
                    else if (ticks == TIMEOUT_TICKS - 1) begin clock_good <= 1'b1; timed_out <= 1'b1; end
                end else if (fatal_sync && !recovering) begin
                    if (ticks == RECOVER_TICKS - 1) begin
                        ticks <= 4'd0; recovering <= 1'b1; recovered <= 1'b1;
                    end else ticks <= ticks + 4'd1;
                end else ticks <= 4'd0;
            end
            reset_async <= restart || !clock_good || recovering;
        end
    end
endmodule

// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// Mid-session memory card write-back (public issue #18: a crash lost an hour
// of saves, because APF reads the nonvolatile card slot back to SD only when
// the core quits normally).
//
// After the game writes the card (card_write, a clk2x pulse from the VRAM
// controller for each guest write into the card window), the card is dirty.
// Once no card write has come for 2^QUIET_BITS - 1 clk_74a (QUIET_BITS 28:
// 3.6 s, so a whole multi-frame save has finished) and the card load is done
// (enable) and no save state is running (hold), this block sends one APF
// target "data slot write": slot SLOT_ID, offset 0, length LENGTH, from
// bridge BRIDGE. APF then reads the card through psx_memcard_slot's window,
// as it does at quit, and writes it to the slot's file. A card write during
// the flush makes the card dirty again (flushed again after the next quiet
// time). An error result is kept in last_error and is not retried until the
// next card write.
//
// The core_bridge_cmd target port is shared with psx_cue_mount (reads,
// getfile, openfile; one command at a time, one-clock request pulses, done
// falls then rises). A flush starts only while the cue side has no command
// in flight and none starting this clock. While the flush owns the port, a
// cue command is captured with its parameters and sent as soon as the flush
// has completed; the cue side sees done low from its request until its own
// command's done has fallen, so it never takes the flush's completion as its
// own. With no flush, every t_* output equals its c_* input and c_done equals
// t_done in the same clock (pure pass-through).
//
// psx_apf_target_arb (save states) is not used: its clients have read/write
// only, and the cue firmware's getfile/openfile commands and pulse handshake
// would need an adapter larger than this mux.
//
// busy: the flush owns the port or a delayed cue command is pending; OR it
// into the save device's cue_busy so a save state waits for it.
`default_nettype none
module psx_memcard_flush #(
    parameter integer QUIET_BITS = 28,
    parameter [15:0]  SLOT_ID = 16'h0010,
    parameter [31:0]  BRIDGE = 32'h2000_0000,
    parameter [31:0]  LENGTH = 32'h0002_0000
) (
    input  wire        clk,            // clk_74a
    input  wire        clk2x,
    input  wire        card_write,     // clk2x pulse: a guest write into the card
    input  wire        enable,         // async level: card loaded, core running
    input  wire        hold,           // async level: save state in progress
    // cue reader side
    input  wire        c_read, c_getfile, c_openfile,
    input  wire [15:0] c_id,
    input  wire [31:0] c_offset, c_bridge, c_length,
    input  wire        c_busy,         // cue command in flight
    output wire        c_done,
    input  wire        c_abort,        // cmd-abort-bridge: the cue firmware gives its command up
    output wire        t_abort,        // cmd-abort-bridge: to core_bridge_cmd target_dataslot_abort
    // core_bridge_cmd target side
    output wire        t_read, t_write, t_getfile, t_openfile,
    output wire [15:0] t_id,
    output wire [31:0] t_offset, t_bridge, t_length,
    input  wire        t_done,
    input  wire [2:0]  t_error,
    output wire        busy,
    output reg         dirty = 1'b0,
    output reg  [2:0]  last_error = 3'd0,
    output reg  [7:0]  flushes = 8'd0
);
    reg wtgl_2x = 1'b0;
    always @(posedge clk2x) if (card_write) wtgl_2x <= !wtgl_2x;
    (* async_reg="true", preserve, dont_merge *) reg [2:0] wsync = 3'b000;
    (* async_reg="true", preserve, dont_merge *) reg [1:0] en_s = 2'b00, hold_s = 2'b00;
    wire wevent = wsync[2] ^ wsync[1];

    localparam [2:0] S_IDLE = 0, S_ISSUE = 1, S_WAIT = 2, S_REPLAY = 3, S_MASK = 4;
    reg [2:0] state = S_IDLE;
    reg low_seen = 1'b0;
    reg [QUIET_BITS-1:0] quiet = {QUIET_BITS{1'b0}};
    reg rp_pending = 1'b0;
    reg [1:0] rp_kind = 2'd0;          // 0 read, 1 getfile, 2 openfile

    // november-quiet-escape: exact binary expiry, no wide terminal mux.
    wire quiet_ready;
    generate if (QUIET_BITS == 28) begin : feedback_quiet
        localparam [27:0] TERMINAL = 28'h8000000;
        assign quiet_ready = quiet == TERMINAL;
        always @(posedge clk)
            if (wevent || c_read || c_getfile || c_openfile) quiet <= {QUIET_BITS{1'b0}};   // card-flush-cdquiet: card write or CD command
            else if (!quiet_ready)
                quiet <= {quiet[26:0], (quiet == 0) | (quiet[27] ^ quiet[24])};
    end else begin : binary_quiet
        assign quiet_ready = &quiet;
        always @(posedge clk)
            if (wevent || c_read || c_getfile || c_openfile) quiet <= {QUIET_BITS{1'b0}};   // card-flush-cdquiet: card write or CD command
            else if (!quiet_ready) quiet <= quiet + 1'b1;
    end endgenerate
    wire idle = state == S_IDLE;
    wire flush_own = state == S_ISSUE || state == S_WAIT;
    wire replay = state == S_REPLAY || state == S_MASK;
    wire c_pulse = c_read || c_getfile || c_openfile;
    assign t_write = state == S_ISSUE;
    assign t_read = idle ? c_read : state == S_REPLAY && rp_kind == 2'd0;
    assign t_getfile = idle ? c_getfile : state == S_REPLAY && rp_kind == 2'd1;
    assign t_openfile = idle ? c_openfile : state == S_REPLAY && rp_kind == 2'd2;
    assign t_id = flush_own ? SLOT_ID : c_id;
    assign t_offset = flush_own ? 32'd0 : c_offset;
    assign t_bridge = flush_own ? BRIDGE : c_bridge;
    assign t_length = flush_own ? LENGTH : c_length;
    assign c_done = idle ? t_done : 1'b0;
    assign busy = !idle;
    assign t_abort = c_abort && (idle || replay);   // cmd-abort-bridge: only while the cue command owns the port

    always @(posedge clk) begin
        wsync <= {wsync[1:0], wtgl_2x};
        en_s <= {en_s[0], enable};
        hold_s <= {hold_s[0], hold};
        if (wevent) dirty <= 1'b1;
        else if (!en_s[1]) dirty <= 1'b0;
        // a cue command while the port is taken waits with its parameters
        if (!idle && c_pulse) begin
            rp_pending <= 1'b1;
            rp_kind <= c_getfile ? 2'd1 : c_openfile ? 2'd2 : 2'd0;
        end
        if (c_abort && flush_own) rp_pending <= 1'b0;   // cmd-abort-bridge: a given-up command is not replayed
        case (state)
            S_IDLE: if (dirty && !wevent && quiet_ready && en_s[1] && !hold_s[1] && !c_busy && !c_pulse) begin
                    dirty <= 1'b0; state <= S_ISSUE;
                end
            S_ISSUE: begin low_seen <= 1'b0; state <= S_WAIT; end
            S_WAIT: begin
                    if (!t_done) low_seen <= 1'b1;
                    else if (low_seen) begin
                        last_error <= t_error; flushes <= flushes + 8'd1;
                        state <= rp_pending || c_pulse ? S_REPLAY : S_IDLE;
                    end
                end
            S_REPLAY: begin rp_pending <= 1'b0; state <= S_MASK; end
            S_MASK: if (!t_done) state <= S_IDLE;
            default: state <= S_IDLE;
        endcase
    end
endmodule
`default_nettype wire

// ---- area061-analogizer: rtl/pocket/psx_analogizer_top.sv at 414019ea (sha256 50686f27f1f2cf79875a0a1e1c75264052293c430d42d6c3bfa9ed4c9fa0924a) ----
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// Everything prepare --analogizer adds to core_top, in one module (so a block
// fit measures what the chip carries; scripts/fit_block.sh analogizer):
// the two Core Settings, their synchronizers, psx_snac (on the core's SIO
// through joypad.vhd's SNAC ports) and psx_analogizer (video + cartridge
// pins). docs/analogizer.md.
//
// Core Settings (list values in any byte lane, as the other lists):
//   0x50000078 "Analogizer Video": 0 Off, 1 RGBS, 2 RGsB, 3 YPbPr, 4 Y/C NTSC, 5 Y/C PAL
//   0x5000007C "Analogizer SNAC":  0 Off, 1 Port 1, 2 Port 2, 3 Ports 1+2
// Both are quasi-static levels: two flops into each clock that uses them
// (pocket.sdc false-paths the first flop). With both Off every cartridge pin
// is an input, as without the option.
`default_nettype none
module psx_analogizer_top #(
    parameter YC = 1,
    parameter YC_DSP = 1
) (
    input  wire        clk_74a,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_addr,
    input  wire [31:0] bridge_wr_data,
    input  wire        clk1x,
    input  wire        clkvid,
    input  wire        clkvid_90,
    // GPU video (clkvid registers)
    input  wire        ce,             // az-scan31: GPU pixel enable
    input  wire        xo_we, xo_wb, xo_rb,   // az-scan-shared: psx_apf_video_wide's line counters
    input  wire [9:0]  xo_wx, xo_wlen,
    input  wire [3:0]  xo_ce_line,
    input  wire [7:0]  r, g, b,
    input  wire        hs, vs, hblank, vblank,
    input  wire        is_pal,         // az-gun-vsync: GPU PAL mode (clkvid register: gpu_videoout_async's video_config_output)
    // joypad.vhd SNAC ports (clk1x)
    output wire        snac_port1, snac_port2,
    input  wire        selectedPort1Snac, selectedPort2Snac,
    input  wire [7:0]  transmitValueSnac,
    input  wire        clk9Snac, beginTransferSnac,
    output wire        irq10Snac, actionNextSnac, receiveValidSnac, ackSnac,
    output wire [7:0]  receiveBufferSnac,
    output wire        snac_cards,        // az-snac-full: SNAC setting bit 2, real cards (clk1x)
    output wire        link_csync_n,      // az-snac-full: GunCon csync for the link port (clk1x)
    // cartridge port
    inout  wire [7:0]  cart_tran_bank2,
    output wire        cart_tran_bank2_dir,
    inout  wire [7:0]  cart_tran_bank3,
    output wire        cart_tran_bank3_dir,
    inout  wire [7:0]  cart_tran_bank1,
    output wire        cart_tran_bank1_dir,
    inout  wire [7:4]  cart_tran_bank0,
    output wire        cart_tran_bank0_dir,
    inout  wire        cart_tran_pin30,
    output wire        cart_tran_pin30_dir,
    output wire        cart_pin30_pwroff_reset,
    inout  wire        cart_tran_pin31,
    output wire        cart_tran_pin31_dir
);
    reg [2:0] az_video_set = 3'd0;
    reg [2:0] az_snac_set = 3'd0;
    reg az_mc_set = 1'b0;   // az-snac-cardonly: "Analogizer: MemCards" check (0x5000008C)
    always @(posedge clk_74a) begin
        if (bridge_wr && bridge_addr == 32'h50000078) az_video_set <= bridge_wr_data[2:0] | bridge_wr_data[10:8] | bridge_wr_data[18:16] | bridge_wr_data[26:24];
        if (bridge_wr && bridge_addr == 32'h5000007C) az_snac_set <= bridge_wr_data[2:0] | bridge_wr_data[10:8] | bridge_wr_data[18:16] | bridge_wr_data[26:24];
        if (bridge_wr && bridge_addr == 32'h5000008C) az_mc_set <= |bridge_wr_data;
    end
    (* async_reg = "true" *) reg [4:0] az_vs_0 = 0, az_vs_1 = 0;   // video clock: {snac, video}
    always @(posedge clkvid) begin az_vs_0 <= {az_snac_set[1:0] | {2{az_mc_set}}, az_video_set}; az_vs_1 <= az_vs_0; end   // az-snac-cardonly: MemCards uses the SNAC pins
    (* async_reg = "true" *) reg [2:0] az_cs_0 = 0, az_cs_1 = 0;   // clk1x: SNAC ports, cards
    always @(posedge clk1x) begin az_cs_0 <= {az_mc_set, az_snac_set[1:0]}; az_cs_1 <= az_cs_0; end   // az-snac-cardonly: {MemCards, ports}
    wire az_snac_on = az_vs_1[4:3] != 2'd0;
    wire az_on = az_vs_1[2:0] != 3'd0 || az_snac_on;
    wire [2:0] az_mode = az_vs_1[2:0] == 3'd0 ? 3'd0 : az_vs_1[2:0] - 3'd1;
    assign snac_port1 = az_cs_1[0], snac_port2 = az_cs_1[1];
    assign snac_cards = az_cs_1[2];   // az-snac-cardonly: MemCards

    // az-gun-vsync: NTSC output VSYNC 9 lines (30717 clkvid) after the GPU's, 3 lines wide (psx-spx: VBLANK to
    // VSYNC ~30000 CPU clocks); link csync and 15 kHz video only, PAL and 31 kHz unchanged
    reg az_vs_q = 1'b0, az_vsd = 1'b0;
    reg [15:0] az_vt = 16'hFFFF;   // clkvid since the GPU's vsync rose, saturating
    always @(posedge clkvid) begin
        az_vs_q <= vs;
        if (vs && !az_vs_q) az_vt <= 16'd0; else if (az_vt != 16'hFFFF) az_vt <= az_vt + 16'd1;
        if (az_vt == 16'd30715) az_vsd <= 1'b1;
        if (az_vt == 16'd40954) az_vsd <= 1'b0;
    end
    wire az_vs_out = is_pal ? vs : az_vsd;
    wire [6:0] snac_out;
    wire snac_dat, snac_ack, snac_irq;
    psx_snac #(.CARDS(1)) snac (.clk_1x(clk1x), .snacPort1(snac_port1 || snac_cards), .snacPort2(snac_port2 || snac_cards),
        .ack_in(snac_ack), .dat_in(snac_dat), .irq_in(snac_irq), .hs(hs), .vs(az_vs_out), .user_out(snac_out),   // az-gun-vsync
        .selectedPort1Snac(selectedPort1Snac), .selectedPort2Snac(selectedPort2Snac), .transmitValueSnac(transmitValueSnac),
        .clk9Snac(clk9Snac), .beginTransferSnac(beginTransferSnac), .irq10Snac(irq10Snac), .receiveBufferSnac(receiveBufferSnac),
        .receiveValidSnac(receiveValidSnac), .actionNextSnac(actionNextSnac), .ackSnac(ackSnac));
    // az-scan31: modes 5/6 (settings 6/7) take the 31 kHz line doubler's output
    wire [7:0] sd_r, sd_g, sd_b;
    wire sd_hs, sd_vs, sd_hblank, sd_vblank;
    psx_scandoubler #(.SHARED(1)) scan31 (.clk(clkvid), .ce(ce), .ext_we(xo_we), .ext_wb(xo_wb), .ext_rb(xo_rb),
        .ext_wx(xo_wx), .ext_wlen(xo_wlen), .ext_ce_line(xo_ce_line), .r(r), .g(g), .b(b), .hs(hs), .vs(vs), .hblank(hblank),
        .vblank(vblank), .ro(sd_r), .go(sd_g), .bo(sd_b), .hs_o(sd_hs), .vs_o(sd_vs), .hblank_o(sd_hblank),
        .vblank_o(sd_vblank));
    wire az31 = az_mode >= 3'd5;
    psx_analogizer #(.YC(YC), .YC_DSP(YC_DSP)) analogizer (.clk(clkvid), .clk_dac(clkvid_90), .enable(az_on), .mode(az_mode),
        .r(az31 ? sd_r : r), .g(az31 ? sd_g : g), .b(az31 ? sd_b : b), .hs(az31 ? sd_hs : hs), .vs(az31 ? sd_vs : az_vs_out),   // az-gun-vsync
        .hblank(az31 ? sd_hblank : hblank), .vblank(az31 ? sd_vblank : vblank),
        .snac_enable(az_snac_on), .att1_n(snac_out[1]), .att2_n(snac_out[0]), .snac_cmd(snac_out[2]), .snac_clk(snac_out[5]),
        .snac_dat(snac_dat), .snac_ack(snac_ack), .snac_irq(snac_irq),
        .cart_tran_bank2(cart_tran_bank2), .cart_tran_bank2_dir(cart_tran_bank2_dir), .cart_tran_bank3(cart_tran_bank3),
        .cart_tran_bank3_dir(cart_tran_bank3_dir), .cart_tran_bank1(cart_tran_bank1), .cart_tran_bank1_dir(cart_tran_bank1_dir),
        .cart_tran_bank0(cart_tran_bank0), .cart_tran_bank0_dir(cart_tran_bank0_dir), .cart_tran_pin30(cart_tran_pin30),
        .cart_tran_pin30_dir(cart_tran_pin30_dir), .cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
        .cart_tran_pin31(cart_tran_pin31), .cart_tran_pin31_dir(cart_tran_pin31_dir));
    assign link_csync_n = snac_out[6];   // 1 unless a SNAC GunCon is in sync
endmodule
`default_nettype wire

// ---- area061-analogizer: rtl/pocket/psx_analogizer.sv at 414019ea (sha256 f110ba15edd0da32e1ebf0d2dd7a5ace470cfc0028b77101a3c5158cfa73f9bd) ----
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// Analogizer (RndMnkIII) on the Pocket cartridge port, for prepare
// --analogizer: 15 kHz analog video from the PSX GPU's own timing and the
// SNAC lines of a real PlayStation controller (psx_snac). docs/analogizer.md.
//
// Written for this core. The cartridge pin map, the video mode pin use and
// the SNAC "configuration B" lines for PSX controllers follow the
// Analogizer's published adapter (RndMnkIII/Analogizer, MIT,
// openFPGA_Pocket_Analogizer.v and openFPGA_Pocket_Analogizer_SNAC.sv):
//   bank3 = {R[5:0], HS, VS}       bank2 = {B[0], BLANK_n, G[5:0]}
//   bank1 = {ATT2_n, ATT1_n, DAC clock, B[5:1]}
//   bank0[7] DAT in, bank0[6] ACK in, bank0[5] IRQ10 in
//   pin30 = CLK out, pin31 = CMD out
// Video modes (mode):
//   0 RGBS  csync on HS, BLANK_n from the blanking
//   1 RGsB  csync on the DAC sync pin (VS), the adapter's SOG switch on
//   2 YPbPr BT.601 Y/Pb/Pr on G/B/R, sync on Y through the DAC sync pin
//   3 Y/C NTSC, 4 Y/C PAL (YC 1): luma on G, chroma on R, csync on HS, for
//     the adapter's active Y/C (S-Video / composite) cable
// Off (enable low): every cartridge pin is an input, bank0 driven high, as
// without the option.
//
// No DSP blocks unless YC_DSP: the constant colour matrices are explicit
// shift-adds (the chip has 1 of 66 DSPs free; the earlier 3-DSP YPbPr did not
// fit, and Quartus put "*" by a constant into DSPs despite multstyle).
`default_nettype none
module psx_analogizer #(
    parameter YC = 1,       // Y/C modes 3 and 4
    parameter YC_DSP = 1    // Y/C chroma products in one DSP block (0: logic)
) (
    input  wire        clk,          // video clock (clkvid, 53.693166 MHz)
    input  wire        clk_dac,      // clock for the DAC pin (clkvid, 90 degrees)
    input  wire        enable,       // video clock domain level
    input  wire [2:0]  mode,
    input  wire [7:0]  r, g, b,
    input  wire        hs, vs, hblank, vblank,
    // SNAC (clk1x side lives in psx_snac)
    input  wire        snac_enable,
    input  wire        att1_n, att2_n, snac_cmd, snac_clk,
    output wire        snac_dat, snac_ack, snac_irq,
    // cartridge port
    inout  wire [7:0]  cart_tran_bank2,
    output wire        cart_tran_bank2_dir,
    inout  wire [7:0]  cart_tran_bank3,
    output wire        cart_tran_bank3_dir,
    inout  wire [7:0]  cart_tran_bank1,
    output wire        cart_tran_bank1_dir,
    inout  wire [7:4]  cart_tran_bank0,
    output wire        cart_tran_bank0_dir,
    inout  wire        cart_tran_pin30,
    output wire        cart_tran_pin30_dir,
    output wire        cart_pin30_pwroff_reset,
    inout  wire        cart_tran_pin31,
    output wire        cart_tran_pin31_dir
);
    // Stage 1: the GPU's pixel, blank and sync outputs are registers on this
    // clock already (gpu_videoout_async), so they are used as they come.
    // Composite sync is HS xor VS (active low), so HS pulses invert during VS.
    wire blank0 = hblank | vblank;
    wire [7:0] rk = blank0 ? 8'd0 : r, gk = blank0 ? 8'd0 : g, bk = blank0 ? 8'd0 : b;
    // These ports sample the blanked RGB on the same edge as the RGB registers.
    wire [14:0] luma_r, luma_b;
    wire [15:0] luma_g;
    altsyncram #(
        .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
        .width_a(15), .widthad_a(9), .numwords_a(512), .width_byteena_a(1),
        .width_b(15), .widthad_b(9), .numwords_b(512), .width_byteena_b(1),
        .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
        .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"), .wrcontrol_wraddress_reg_b("CLOCK0"),
        .clock_enable_input_a("NORMAL"), .clock_enable_input_b("NORMAL"),
        .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
        .ram_block_type("M10K"), .init_file("analogizer-chroma/analogizer-red-blue-luma.mif")
    ) luma_rb(.clock0(clk), .clocken0(1'b1), .address_a({1'b0,rk}), .address_b({1'b1,bk}),
              .data_a(15'd0), .data_b(15'd0), .wren_a(1'b0), .wren_b(1'b0), .q_a(luma_r), .q_b(luma_b));
    altsyncram #(
        .operation_mode("ROM"), .intended_device_family("Cyclone V"),
        .width_a(16), .widthad_a(8), .numwords_a(256), .width_byteena_a(1),
        .outdata_reg_a("UNREGISTERED"), .clock_enable_input_a("NORMAL"),
        .clock_enable_output_a("BYPASS"), .ram_block_type("M10K"),
        .init_file("analogizer-chroma/analogizer-green-luma.mif")
    ) luma_green(.clock0(clk), .clocken0(1'b1), .address_a(gk), .data_a(16'd0), .wren_a(1'b0), .q_a(luma_g));
    reg luma_valid = 0;
    always @(posedge clk) luma_valid <= 1'b1;
    wire [15:0] rr = {1'b0,luma_r}, bb = {1'b0,luma_b};
    wire [15:0] ysum = (rr ^ luma_g ^ bb) + (((rr & luma_g) | (rr & bb) | (luma_g & bb)) << 1);
    wire [7:0] ya = luma_valid ? ysum[15:8] : 8'd0;
    reg [7:0] ra = 0, ga = 0, ba = 0;
    reg blanka = 1, hsa = 0, vsa = 0;
    always @(posedge clk) begin
        ra <= rk; ga <= gk; ba <= bk;
        blanka <= blank0; hsa <= hs; vsa <= vs;
    end

    // Stage 2: colour differences. YPbPr: Pb = 144 (B - Y) / 256 + 128,
    // Pr = 183 (R - Y) / 256 + 128 (0.564 and 0.713). Y/C: U' = 94 (B - Y) / 256,
    // V' = 168 (R - Y) / 256 (U = 0.492 (B - Y), V = 0.877 (R - Y), both x 0.75
    // so that a fully saturated colour stays inside the chroma DAC range).
    wire signed [8:0] bdy = $signed({1'b0, ba}) - $signed({1'b0, ya});
    wire signed [8:0] rdy = $signed({1'b0, ra}) - $signed({1'b0, ya});
    // The M10K registers the input address and exposes the lookup on
    // that same clock, replacing the second chroma pipeline register.
    wire [16:0] blue_result, red_result;
    reg chroma_valid = 0;
    always @(posedge clk) chroma_valid <= 1'b1;
    wire [16:0] blue_valid = chroma_valid ? blue_result : {8'd128,9'd0};
    wire [16:0] red_valid = chroma_valid ? red_result : {8'd128,9'd0};
    wire [7:0] pb2 = blue_valid[16:9], pr2 = red_valid[16:9];
    wire signed [8:0] u2 = blue_valid[8:0], v2 = red_valid[8:0];
    altsyncram #(
        .operation_mode("ROM"), .intended_device_family("Cyclone V"),
        .width_a(17), .widthad_a(9), .numwords_a(512), .width_byteena_a(1),
        .outdata_reg_a("UNREGISTERED"), .clock_enable_input_a("NORMAL"),
        .clock_enable_output_a("BYPASS"), .ram_block_type("M10K"),
        .init_file("analogizer-chroma/analogizer-blue-chroma.mif")
    ) blue_chroma(.clock0(clk), .clocken0(1'b1), .address_a($unsigned(bdy)),
                       .data_a(17'b0), .wren_a(1'b0), .q_a(blue_result));
    altsyncram #(
        .operation_mode("ROM"), .intended_device_family("Cyclone V"),
        .width_a(17), .widthad_a(9), .numwords_a(512), .width_byteena_a(1),
        .outdata_reg_a("UNREGISTERED"), .clock_enable_input_a("NORMAL"),
        .clock_enable_output_a("BYPASS"), .ram_block_type("M10K"),
        .init_file("analogizer-chroma/analogizer-red-chroma.mif")
    ) red_chroma(.clock0(clk), .clocken0(1'b1), .address_a($unsigned(rdy)),
                       .data_a(17'b0), .wren_a(1'b0), .q_a(red_result));
    reg [7:0] y2 = 0, r2 = 0, g2 = 0, b2 = 0;
    reg blank2 = 1, hs2 = 0, vs2 = 0;
    always @(posedge clk) begin
        y2 <= ya;
        r2 <= ra; g2 <= ga; b2 <= ba;
        blank2 <= blanka; hs2 <= hsa; vs2 <= vsa;
    end
    wire csync_n2 = ~(hs2 ^ vs2);

    // Y/C (3 more clocks; its outputs carry their own delayed csync)
    wire [7:0] yc_y, yc_c;
    wire yc_cs;
    generate if (YC) begin : g_yc
        psx_analogizer_yc #(.DSP(YC_DSP)) yc (.clk(clk), .pal(mode == 3'd4), .y(y2), .u(u2), .v(v2),
            .blank(blank2), .hs(hs2), .vs(vs2), .y_out(yc_y), .c_out(yc_c), .csync_n(yc_cs));
    end else begin : g_no_yc
        assign yc_y = 8'd0, yc_c = 8'd0, yc_cs = 1'b1;
    end endgenerate

    // Stage 3: the mode's pins (6-bit DAC)
    reg [5:0] ro = 0, go = 0, bo = 0;
    reg hso = 1, vso = 1, blank_no = 0;
    always @(posedge clk) begin
        case (mode)
            3'd1: begin ro <= r2[7:2]; go <= g2[7:2]; bo <= b2[7:2]; hso <= 1'b1; vso <= csync_n2; blank_no <= ~blank2; end    // RGsB
            3'd2, 3'd6: begin ro <= pr2[7:2]; go <= y2[7:2]; bo <= pb2[7:2]; hso <= 1'b1; vso <= csync_n2; blank_no <= 1'b1; end  // YPbPr (6: 480p)
            3'd5: begin ro <= r2[7:2]; go <= g2[7:2]; bo <= b2[7:2]; hso <= ~hs2; vso <= ~vs2; blank_no <= ~blank2; end    // az-scan31: RGBHV 31 kHz
            3'd3, 3'd4: if (YC) begin ro <= yc_c[7:2]; go <= yc_y[7:2]; bo <= 6'd0; hso <= yc_cs; vso <= 1'b1; blank_no <= 1'b1; end // Y/C
                  else begin ro <= 6'd0; go <= 6'd0; bo <= 6'd0; hso <= 1'b1; vso <= 1'b1; blank_no <= 1'b0; end
            default: begin ro <= r2[7:2]; go <= g2[7:2]; bo <= b2[7:2]; hso <= csync_n2; vso <= 1'b1; blank_no <= ~blank2; end // RGBS
        endcase
    end

    // Cartridge pins
    assign cart_tran_bank3 = enable ? {ro, hso, vso} : 8'hzz;
    assign cart_tran_bank3_dir = enable;
    assign cart_tran_bank2 = enable ? {bo[0], blank_no, go} : 8'hzz;
    assign cart_tran_bank2_dir = enable;
    wire [1:0] att = snac_enable ? {att2_n, att1_n} : 2'b11;
    assign cart_tran_bank1 = enable ? {att, clk_dac, bo[5:1]} : 8'hzz;
    assign cart_tran_bank1_dir = enable;
    assign cart_tran_bank0 = enable ? 4'hz : 4'hf;          // SNAC inputs while enabled
    assign cart_tran_bank0_dir = ~enable;
    assign cart_tran_pin30 = enable && snac_enable ? snac_clk : 1'bz;
    assign cart_tran_pin30_dir = enable && snac_enable;
    assign cart_pin30_pwroff_reset = enable;               // GPIO use while enabled
    assign cart_tran_pin31 = enable && snac_enable ? snac_cmd : 1'bz;
    assign cart_tran_pin31_dir = enable && snac_enable;
    assign snac_dat = cart_tran_bank0[7];
    assign snac_ack = cart_tran_bank0[6];
    assign snac_irq = cart_tran_bank0[5];
endmodule
`default_nettype wire

// ---- area061-analogizer: rtl/pocket/psx_analogizer_yc.sv at 414019ea (sha256 d927edebb4f5f158bf2b13ccb6b48bd13a2a5acff0679e355e6074ea69be23de) ----
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// Y/C (S-Video, and composite through the Analogizer's active Y/C adapter)
// for psx_analogizer. Written for this core from the broadcast standards
// (SMPTE 170M NTSC, ITU-R BT.470 PAL); docs/analogizer.md.
//
//   Y = luma (0 at blank, no sync: sync goes out on the csync pin)
//   C = 128 + U' sin(wt) + V' cos(wt), U' and V' already scaled by the caller
//   NTSC: 3.579545 MHz, burst 9 cycles at 180 degrees (-U)
//   PAL:  4.43361875 MHz, burst 10 cycles at 180 +/- 45 degrees, V' and the
//         burst's V part inverted on every other line (the PAL switch)
// The subcarrier is a 24-bit phase accumulator on the 53.693166 MHz video
// clock (NTSC 1118481/2^24: 3.5795442 MHz, exactly clk/15 to 0.1 ppm; PAL
// 1385349/2^24: 4.4336184 MHz) and a 64-step sine table.
//
// The burst starts BREEZE clocks after the end of each HS pulse (0.6 us
// breezeway) and only in blanking outside VS. Latency: 3 clocks for every
// output (y, c, csync_n).
`default_nettype none
// No ROM recognition in this module: the project allows any ROM size, and the
// romstyle attribute on the sine registers alone still gave two M10K (block
// fit #1614); the chip has 2 M10K free. Each table is about 8 LUTs as logic.
(* altera_attribute = "-name AUTO_ROM_RECOGNITION OFF" *)
module psx_analogizer_yc #(
    parameter DSP = 1,               // 1: the two chroma products may use a DSP block; 0: logic
    parameter [7:0] BREEZE = 8'd32,
    parameter [7:0] LEN_NTSC = 8'd135, // 9 cycles x 15 clocks
    parameter [7:0] LEN_PAL = 8'd121,  // 10 cycles x 12.11 clocks
    parameter signed [8:0] BURST_NTSC = -9'sd38, // 20 IRE x 0.75 chroma gain (U axis)
    parameter signed [8:0] BURST_PAL = 9'sd27    // 38 / sqrt 2 on each of U and V
) (
    input  wire              clk,
    input  wire              pal,
    input  wire [7:0]        y,
    input  wire signed [8:0] u, v,
    input  wire              blank, hs, vs,
    output reg  [7:0]        y_out = 0,
    output reg  [7:0]        c_out = 8'd128,
    output reg               csync_n = 1
);
    // Subcarrier
    reg [23:0] phase = 0;
    always @(posedge clk) phase <= phase + (pal ? 24'd1385349 : 24'd1118481);
    function automatic signed [7:0] sine(input [5:0] i);
        case (i)
            6'd0: sine=0;     6'd1: sine=12;    6'd2: sine=25;    6'd3: sine=37;
            6'd4: sine=49;    6'd5: sine=60;    6'd6: sine=71;    6'd7: sine=81;
            6'd8: sine=90;    6'd9: sine=98;    6'd10: sine=106;  6'd11: sine=112;
            6'd12: sine=117;  6'd13: sine=122;  6'd14: sine=125;  6'd15: sine=126;
            6'd16: sine=127;  6'd17: sine=126;  6'd18: sine=125;  6'd19: sine=122;
            6'd20: sine=117;  6'd21: sine=112;  6'd22: sine=106;  6'd23: sine=98;
            6'd24: sine=90;   6'd25: sine=81;   6'd26: sine=71;   6'd27: sine=60;
            6'd28: sine=49;   6'd29: sine=37;   6'd30: sine=25;   6'd31: sine=12;
            6'd32: sine=0;    6'd33: sine=-12;  6'd34: sine=-25;  6'd35: sine=-37;
            6'd36: sine=-49;  6'd37: sine=-60;  6'd38: sine=-71;  6'd39: sine=-81;
            6'd40: sine=-90;  6'd41: sine=-98;  6'd42: sine=-106; 6'd43: sine=-112;
            6'd44: sine=-117; 6'd45: sine=-122; 6'd46: sine=-125; 6'd47: sine=-126;
            6'd48: sine=-127; 6'd49: sine=-126; 6'd50: sine=-125; 6'd51: sine=-122;
            6'd52: sine=-117; 6'd53: sine=-112; 6'd54: sine=-106; 6'd55: sine=-98;
            6'd56: sine=-90;  6'd57: sine=-81;  6'd58: sine=-71;  6'd59: sine=-60;
            6'd60: sine=-49;  6'd61: sine=-37;  6'd62: sine=-25;  default: sine=-12;
        endcase
    endfunction

    // Line state: burst window after each HS pulse, PAL switch on each HS start
    reg hs_q = 0, pal_sw = 0;
    reg [7:0] bcnt = 0;
    wire [7:0] bend = BREEZE + (pal ? LEN_PAL : LEN_NTSC);
    always @(posedge clk) begin
        hs_q <= hs;
        if (hs && !hs_q) pal_sw <= !pal_sw;
        if (hs_q && !hs) bcnt <= 8'd1;
        else if (bcnt != 0) bcnt <= bcnt == bend ? 8'd0 : bcnt + 8'd1;
    end
    wire burst = bcnt > BREEZE && blank && !vs;

    // Stage a: chroma inputs and the sine/cosine samples
    wire signed [8:0] usel = burst ? (pal ? -BURST_PAL : BURST_NTSC) : blank ? 9'sd0 : u;
    wire signed [8:0] vsel = burst ? (pal ? BURST_PAL : 9'sd0) : blank ? 9'sd0 : v;
    reg signed [8:0] ua = 0, va = 0;
    // romstyle logic: the project lets Quartus make any ROM an M10K (two here),
    // and the chip has 2 M10K free; a 64 x 8 table is 8 LUTs
    (* romstyle = "logic" *) reg signed [7:0] sa = 0;
    (* romstyle = "logic" *) reg signed [7:0] ca = 0;
    reg [7:0] ya = 0;
    reg csa = 1;
    always @(posedge clk) begin
        ua <= usel;
        va <= pal && !pal_sw ? -vsel : vsel;
        sa <= sine(phase[23:18]);
        ca <= sine(phase[23:18] + 6'd16);
        ya <= blank ? 8'd0 : y;
        csa <= ~(hs ^ vs);
    end

    // Stage b: U sin + V cos in one expression (a sum of two products: one DSP
    // block in its 18 x 18 sum mode); stage c: offset, clamp
    wire signed [17:0] uv = ua * sa + va * ca;
    reg signed [17:0] sum = 0;
    reg [7:0] yb = 0;
    reg csb = 1;
    generate if (DSP) begin : g_dsp
        always @(posedge clk) sum <= uv;
    end else begin : g_logic
        (* multstyle = "logic" *) reg signed [17:0] sum_l = 0;
        always @(posedge clk) sum_l <= uv;
        always @(*) sum = sum_l;
    end endgenerate
    always @(posedge clk) begin yb <= ya; csb <= csa; end
    wire signed [10:0] cs = sum[17:7] + 11'sd128;   // /128: sine amplitude 127
    always @(posedge clk) begin
        c_out <= cs < 0 ? 8'd0 : cs > 255 ? 8'd255 : cs[7:0];
        y_out <= yb;
        csync_n <= csb;
    end
endmodule
`default_nettype wire

// ---- area061-analogizer: rtl/pocket/psx_snac.sv at 414019ea (sha256 01805034113fa03eb2b6a06ebf8e67fe3477bfea77f37c42d426ff19c143c0e8) ----
// SPDX-License-Identifier: GPL-2.0-only
// SNAC for prepare --analogizer: a real PlayStation controller (or memory
// card) on the Analogizer's SNAC port, driven by the PSX core's own SIO.
//
// Ported from the SNAC block of the pinned MiSTer PSX top
// (references/PSX_MiSTer/PSX.sv, lines 1639-1833, Copyright (C) 2019 Robert
// Peip, GPL-2.0): the always block is that code, with MiSTer's user
// port named (USER_IN[3] ack_in, USER_IN[4] dat_in, USER_IN[6] irq_in,
// user_out[6:0] as USER_OUT, VGA_HS/VGA_VS as hs/vs) and its implicit nets
// declared, plus the CLK idle fix (see bitCnt). joypad.vhd's SNAC ports
// connect as in MiSTer's psx_top instance:
// ackSnac is ~ack.
// user_out: [0] ATT2_n, [1] ATT1_n, [2] CMD, [5] CLK, [6] GunCon csync / 1;
// [3]/[4] (ACK/DAT) drive high on MiSTer's open-drain port and are not used
// here.
`default_nettype none
module psx_snac #(
    // CARDS 0 (2026-10-22: pads and GunCon; memory cards stay virtual):
    // with joypad.vhd's snacMC tied 0 it drops the SNAC select on a 0x81 card
    // access, so the card/PocketStation branch below never runs; CARDS 0
    // lets synthesis remove it (~60 ALMs).
    parameter CARDS = 0
) (
    input  wire       clk_1x,
    input  wire       snacPort1, snacPort2,
    input  wire       ack_in, dat_in, irq_in,   // controller lines, asynchronous
    input  wire       hs, vs,                   // GunCon csync (video clock, quasi-static use)
    output reg  [6:0] user_out = 7'h7f,
    // joypad.vhd
    input  wire       selectedPort1Snac, selectedPort2Snac,
    input  wire [7:0] transmitValueSnac,
    input  wire       clk9Snac, beginTransferSnac,
    output reg        irq10Snac = 0,
    output reg [7:0]  receiveBufferSnac = 0,
    output reg        receiveValidSnac = 0, actionNextSnac = 0,
    output wire       ackSnac
);
    wire clk8Snac;
    reg oldClk8 = 0, oldClk9 = 0, oldselectedPort1 = 0, oldselectedPort2 = 0;
    reg [7:0] Send = 0, Receive = 0, targetID = 0, PSdatalength = 0;
    reg Cmd = 1, Dat = 1, ack = 1, oldAck = 1, ackNone = 0, oneTime = 0, actionNextPadSnac = 0, csync = 0;
    reg MCtransfer = 0, PStransfer = 0;
    // CARDS 0: the 60000 load (cards) never runs, so ackTimer stays at or under
    // 1800 and 11 bits hold every value it takes; CARDS 1 keeps all 16.
    localparam ATW = CARDS ? 16 : 11;
    reg [ATW-1:0] ackTimer = 0;
    // CLK idle fix (the one change from MiSTer's block): bitCnt is 8 (a
    // finished byte, so CLK = 1) from power-up and whenever no SNAC port is
    // selected. In MiSTer's block a transfer to a port that is not on SNAC
    // (beginTransferSnac comes for every SIO transfer) set it to 0, CLK then
    // followed joypad.vhd's clk9Snac, which idles low until the first SNAC
    // transfer, and that transfer began with a stray rising edge: the pad
    // read 03h for 01h and ignored it (run_analogizer_snac.py).
    reg [3:0] bitCnt = 4'd8;
    reg [8:0] byteCnt = 0, bytesLeft = 0;
    reg gunconPort1 = 0, gunconPort2 = 0;
    // Keep the carry when the card counter approaches 511.
    wire [9:0] lastByte = {1'b0, bytesLeft} + 10'd3;
    reg USER_IN3_1 = 1, USER_IN4_1 = 1, USER_IN6_1 = 1, USER_IN3_2 = 1, USER_IN4_2 = 1, USER_IN6_2 = 1;
    reg USER_IN3_3 = 1, USER_IN3_4 = 1, ackglitch = 1;
    assign ackSnac = ~ack;   // MiSTer: .ackSnac(~ack), the real ack

assign clk8Snac = bitCnt < 8 ? clk9Snac : 1'b1;

always @(posedge clk_1x)
begin

   USER_IN3_1 <= ack_in;
   USER_IN4_1 <= dat_in;
   USER_IN6_1 <= irq_in;

   USER_IN3_2 <= USER_IN3_1;
   USER_IN4_2 <= USER_IN4_1;
   USER_IN6_2 <= USER_IN6_1;

   USER_IN3_3 <= USER_IN3_2;//glitch filter for ack
   USER_IN3_4 <= USER_IN3_3;
   ackglitch  <= ~USER_IN3_1 && ~USER_IN3_2 && ~USER_IN3_3 && ~USER_IN3_4 ? 1'b0 : 1'b1;

	if (snacPort1 || snacPort2) begin
		user_out[0] <= ~selectedPort2Snac;
		user_out[1] <= ~selectedPort1Snac;
		user_out[2] <= Cmd;
		user_out[3] <= 1'b1; //ACK
		user_out[4] <= 1'b1; //DAT
		user_out[5] <= oldClk8;
		ack         <= ~ackglitch ? USER_IN3_2 : 1'b1;
		Dat         <= USER_IN4_2;

		if (gunconPort1 || gunconPort2) begin // GunCon uses the IRQ pin for composite sync.
			user_out[6] <= ~csync;
			irq10Snac   <= 1'b0;
			csync       <= hs ^ vs;//real csync shifts HSync during VSync, should be close enough to work	with guncon
		end
		else begin
			user_out[6] <= 1'b1;
			irq10Snac   <= ~USER_IN6_2;
		end
	end
	else begin
		user_out  <= '1;
		irq10Snac <= 1'b0;
		ack       <= 1'b1;
		Dat       <= 1'b1;
	end

	oldselectedPort1 <= selectedPort1Snac;
	oldselectedPort2 <= selectedPort2Snac;

	if ((~oldselectedPort1 && selectedPort1Snac) || (~oldselectedPort2 && selectedPort2Snac)) begin
		byteCnt    <= 9'd0;
		bytesLeft  <= 9'd0;
		MCtransfer <= 1'b0;
	end

	if (beginTransferSnac) begin
		bitCnt  <= 4'd0;
		byteCnt <= byteCnt + 9'd1 ;
	end
	if (~selectedPort1Snac && ~selectedPort2Snac) bitCnt <= 4'd8;	// CLK idle fix

	oldClk8 <= clk8Snac;
	oldClk9 <= clk9Snac;

	if (oldClk9 && ~clk9Snac) begin	//send on falling edge
		if (bitCnt < 8) begin
			if (bitCnt==0) begin
				Cmd  <= transmitValueSnac[0];
				Send <= {1'b1, transmitValueSnac[7:1]};
			end
			else begin
				Cmd  <= Send[0];
				Send <= {1'b1, Send[7:1]};
			end
		end
		else begin
			Cmd  <= 1'b1;
			Send <= Send;
		end
	end

	if(~oldClk8 && clk8Snac) begin //receive on rising edge
		Receive <= { Dat, Receive[7:1]};
		bitCnt <= bitCnt + 1'b1;
		if(bitCnt == 4'd7) begin//check for ack
			oneTime <= 1'b1;
			if (MCtransfer) ackTimer <= ATW'(60000);//very late ack after 7th byte. around 56000 cycles (1.7ms) with a sony MC. 3rd party MCs don't seem to do this
			else begin
				if ({1'b0, byteCnt} == lastByte) ackTimer <= ATW'(400);//only wait around 150 on last byte
				else ackTimer <= ATW'(1800);//1st byte of multitap(1375) cycles to ack,digital(460),analog(350-400),ds2(250-400),mouse(120),guncon(270)
			end
		end
	end

	if (ackTimer > 0) begin
		ackTimer <= ackTimer - 1'b1;
	end

	oldAck <= ack;
	if(oldAck && ~ack) begin //ack received
		actionNextPadSnac <= 1'b1;
		ackTimer <= ATW'(173);//16'd255;//a delay between ack and next action. too small might cause a hang. was using acktimer 1-255
	end
	else if(ackTimer == 1) begin //wait over
		actionNextPadSnac <= 1'b1;
		oneTime <= 1'b0;
	end
	else if (ackTimer == ATW'(258)) begin //no ack
		ackNone <= 1'b1;
		actionNextPadSnac <= 1'b1;
	end
	else if (ackTimer == ATW'(256)) begin //reset if no ack
		oneTime <= 1'b0;
		ackTimer <= ATW'(0);
	end
	else begin
		actionNextPadSnac <= 1'b0;
		ackNone <= 1'b0;
	end

	if (actionNextPadSnac && ((snacPort1 && selectedPort1Snac) || (snacPort2 && selectedPort2Snac))) begin //logic for joypad.vhd
		if (oneTime) begin
			if (ackNone) begin
				if ({1'b0, byteCnt} <= lastByte) begin // no ack on last byte of transfer
					receiveBufferSnac <= Receive;
					receiveValidSnac <= 1'b1;
					actionNextSnac <= 1'b1;
				end
				else
					actionNextSnac <= 1'b1;
				end
			else begin
				if ({1'b0, byteCnt} <= lastByte) begin
					receiveBufferSnac <= Receive;
					receiveValidSnac <= 1'b1;
					//ackSnac <= 1'b1;
				end
				actionNextSnac <= 1'b1;
			end
		end
		else begin
			actionNextSnac <= 1'b1;
		end
	end
	else begin
		receiveBufferSnac <= 8'd0;
		receiveValidSnac <= 1'b0;
		actionNextSnac <= 1'b0;
		//ackSnac <= 1'b0;
	end

	if (receiveValidSnac) begin
		if (byteCnt == 1) begin
			targetID <= transmitValueSnac;
		end
		if (byteCnt == 2) begin
			if (CARDS && (targetID == 8'h81 || targetID == 8'h82 || targetID == 8'h83 || targetID == 8'h84)) begin 	//memcard quirks
				MCtransfer <= 1'b1;
				if (transmitValueSnac == 8'h52) bytesLeft <= 9'd137;//read
				if (transmitValueSnac == 8'h57) bytesLeft <= 9'd135;//write
				if (transmitValueSnac == 8'h53) bytesLeft <= 9'd7;//ID Cmd
				//pocketstation
				if (transmitValueSnac == 8'h50) bytesLeft <= 9'd0;//Change a FUNC 03h related value
				if (transmitValueSnac == 8'h58) bytesLeft <= 9'd2;//Get an ID or Version value
				if (transmitValueSnac == 8'h59) bytesLeft <= 9'd6;//Prepare File Execution with Dir_index, and Parameter
				if (transmitValueSnac == 8'h5A) bytesLeft <= 9'd18;//Get Dir_index, ComFlags, F_SN, Date, and Time
				if (transmitValueSnac == 8'h5D) bytesLeft <= 9'd3;//Execute Custom Download Notification
				if (transmitValueSnac == 8'h5E) bytesLeft <= 9'd3;//Get-and-Send ComFlags.bit1,3,2
				if (transmitValueSnac == 8'h5F) bytesLeft <= 9'd1;//Get-and-Send ComFlags.bit0
				if (transmitValueSnac == 8'h5B) begin//Execute Function and transfer data from Pocketstation to PSX--variable length
					bytesLeft <= 9'd3;
					PStransfer <= 1'b1;
				end
				if (transmitValueSnac == 8'h5C) begin//Execute Function and transfer data from PSX to Pocketstation--variable length
					bytesLeft <= 9'd3;
					PStransfer <= 1'b1;
				end
			end
			else begin //joypad quirks
				MCtransfer <= 1'b0;
				if (selectedPort1Snac) gunconPort1 <= (Receive == 8'h63);
				if (selectedPort2Snac) gunconPort2 <= (Receive == 8'h63);

				if (Receive == 8'h80) bytesLeft <= 9'd32; //for multitap
				else bytesLeft <= {5'd0, (Receive[3:0] + Receive[3:0])};
			end
		end
		if (byteCnt == 4 && PStransfer == 1) begin //for pocketstation
			bytesLeft <= bytesLeft + Receive;
			PSdatalength <=  Receive;
		end
		if ((byteCnt == PSdatalength + 5) && PStransfer == 1) begin
			bytesLeft <= bytesLeft + Receive;
			PStransfer <= 1'b0;
		end
	end
end

endmodule
`default_nettype wire

// ---- az-scan31: rtl/pocket/psx_scandoubler.sv (sha256 ecf7bed0201a645007a71545683c6e087c056c9f20dc3d076e17281acd5686e3) ----
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// 31 kHz line doubler for the Analogizer's VGA output. Written for this core
// from a general specification only (no GPL scan doubler was consulted): a
// two-line block-RAM buffer; each source line is written at the GPU's pixel
// rate while the previous line is sent twice, each copy in half a line period
// with every timing (sync width, active start, pixel length) halved.
//
// Source: the GPU video outputs on clk (clkvid), one pixel per ce. A source
// line starts at the rising edge of hs. During line N:
//   - the pixels of line N with ce && !hblank are written to bank wb at
//     x = 0, 1, ... (at most XMAX; later pixels are dropped), 6 bits a colour
//     (the Analogizer's DAC resolution);
//   - line N-1 is sent twice (copies 0 and 1). In copy c, time u counts from
//     c * len/2 (len = line N-1's length in clocks): hs_o for u < hs_len/2,
//     pixels from u = act/2 on, each p/2 clocks long (p = line N-1's ce
//     spacing; odd p alternates (p-1)/2 and (p+1)/2), as many as were
//     written. vs_o and vblank_o are line N-1's vs and vblank at its start.
// So a 15.7 kHz line of 3,413 clocks becomes two 31.5 kHz lines of 1,706
// and 1,707 clocks, 262/263 lines become 524/526, and the picture keeps the
// GPU's own position and width. Outputs are registers; rgb is 0 outside the
// pixels and in vblank.
`default_nettype none
module psx_scandoubler #(
    parameter integer XMAX = 768,         // pixels kept per line (both banks: 2 * XMAX words)
    // SHARED: take the line buffer's write position and the shown line's width, bank and pixel period from
    // psx_apf_video_wide (its own counters for the Pocket's two-line buffer) instead of counting them here:
    // a pixel is written on ext_we (active && ce) at x = ext_wx of bank ext_wb; at the end of each active line
    // it latches ext_wlen (pixels), ext_rb (bank) and ext_ce_line (ce period), which this module takes at the
    // next hs rise.
    parameter integer SHARED = 0
) (
    input  wire       clk,
    input  wire       ce,
    input  wire [7:0] r, g, b,
    input  wire       hs, vs, hblank, vblank,
    input  wire       ext_we, ext_wb, ext_rb,
    input  wire [9:0] ext_wx, ext_wlen,
    input  wire [3:0] ext_ce_line,
    output reg  [7:0] ro = 0, go = 0, bo = 0,
    output reg        hs_o = 0, vs_o = 0, hblank_o = 1, vblank_o = 1
);
    // Line buffer: the two banks interleaved, word {x, bank} (no address adder; x < XMAX)
    (* ramstyle = "M10K, no_rw_check" *) reg [17:0] mem [0:2*XMAX-1];
    reg [17:0] q = 0;

    // ---- source side ----
    reg hs_d = 0;
    wire line_start = hs && !hs_d;
    reg [11:0] t = 0;                  // clocks since this line's hs rise
    reg [3:0]  since_ce = 0;           // clocks since the previous ce (saturates at 15)
    reg        wb = 0;                 // bank written this line
    reg [9:0]  wx = 0;                 // pixels written this line
    reg [10:0] s_hs = 0, s_act = 0;    // half this line's hs length and half its first pixel time
    reg [3:0]  s_p = 4'd8;             // this line's ce spacing
    reg        s_started = 0;          // a pixel was written this line
    reg        s_vs = 0, s_vb = 1;     // vs, vblank at this line's start
    wire       wb_u = SHARED != 0 ? ext_wb : wb;
    wire [9:0] wx_u = SHARED != 0 ? ext_wx : wx;
    wire [10:0] waddr = {wx_u, wb_u};
    wire       we_any = SHARED != 0 ? ext_we : ce && !hblank;
    wire       we = we_any && wx_u < 10'(XMAX);
    always @(posedge clk) begin
        hs_d <= hs;
        if (we) mem[waddr] <= {r[7:2], g[7:2], b[7:2]};
    end

    // ---- the line being shown (line N-1) ----
    reg [10:0] l_half = 11'd1706, l_hs = 0, l_act = 0;   // halves of line N-1's length, hs, first pixel
    reg [3:0]  l_p = 4'd8;
    reg [9:0]  l_n = 0;
    reg        l_vs = 0, l_vb = 1, rb = 0;

    always @(posedge clk) begin
        if (line_start) begin
            l_half <= t[11:1]; l_hs <= s_hs; l_act <= s_act;
            l_p <= SHARED != 0 ? ext_ce_line : s_p; l_n <= SHARED != 0 ? ext_wlen : wx;
            l_vs <= s_vs; l_vb <= s_vb; rb <= SHARED != 0 ? ext_rb : wb;
            wb <= !wb; wx <= 0; t <= 12'd1; s_started <= 0;
            s_vs <= vs; s_vb <= vblank; s_hs <= 11'd0;
        end else begin
            if (t != 12'hfff) t <= t + 1'b1;
            if (!hs && hs_d) s_hs <= t[11:1];
            if (we_any && !s_started) begin s_act <= t[11:1]; s_started <= 1; end
            if (SHARED == 0 && we) begin
                wx <= wx + 1'b1;
                if (s_started && wx == 10'd1) s_p <= since_ce;
            end
        end
        if (ce) since_ce <= 4'd1; else if (since_ce != 4'hf) since_ce <= since_ce + 1'b1;
    end

    // ---- output: two copies of line N-1 ----
    reg [10:0] u = 0;                  // time within the copy
    reg        copy = 0;
    reg [9:0]  x = 0;                  // pixel being sent
    reg [4:0]  acc = 0;                // pixel length in half clocks: +2 a clock, a pixel per l_p
    reg        px = 0;                 // inside this copy's pixels
    wire [10:0] raddr = {x, rb};
    always @(posedge clk) q <= mem[raddr];
    reg hs_a = 0, de_a = 0;            // aligned with q (one clock after the address)
    always @(posedge clk) begin
        if (line_start) begin
            u <= 0; copy <= 0; x <= 0; acc <= 0; px <= 0;
        end else if (!copy && u + 1'b1 == l_half) begin
            u <= 0; copy <= 1; x <= 0; acc <= 0; px <= 0;
        end else begin
            u <= u + 1'b1;
            if (!px && x == 0 && u == l_act && l_n != 0) px <= 1;
            else if (px) begin
                if (5'(acc + 5'd2) >= {1'b0, l_p}) begin
                    acc <= 5'(acc + 5'd2 - {1'b0, l_p});
                    if (x + 1'b1 == l_n) px <= 0;
                    x <= x + 1'b1;
                end else acc <= acc + 5'd2;
            end
        end
        hs_a <= u < l_hs;
        de_a <= px && !l_vb;
        hs_o <= hs_a; vs_o <= l_vs; vblank_o <= l_vb; hblank_o <= !de_a;
        ro <= de_a ? {q[17:12], q[17:16]} : 8'd0;
        go <= de_a ? {q[11:6], q[11:10]} : 8'd0;
        bo <= de_a ? {q[5:0], q[5:4]} : 8'd0;
    end
endmodule
`default_nettype wire
// card-flush-cdquiet: the card write-back waits for 3.6 s without a card write or a CD command (release062)
