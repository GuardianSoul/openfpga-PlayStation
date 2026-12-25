// SPDX-License-Identifier: MIT
// psx_cue_mount against a model of the APF host (scripts/run_cue_mount.py):
// target reads, getfile and openfile over a small file system, bridge writes
// and reads of the path struct, and a stand-in for psx_cd_stream that loads a
// cue into DISC_SLOT, then reads the table file, sectors and table sizes.
// CH=1 (+cheats): the cheat port on a model main RAM; frames are flipped
// with the Cheats setting off, then on, and the RAM is checked (+cheatcheck
// file: halfword index and value per line). Every run checks that the
// firmware's stack (0x3E50-0x3FFF) keeps 64 bytes unused (stores come
// within 64 bytes of its floor only if it overflows into the variables).
// A launch counts the firmware's tries (its 4-byte reads of slot 0 at
// offset 0) and the shortest stretch with no command before a retry; +cold=N
// (a cold card) answers the first N commands with an error, +tries=N checks
// the tries and +minpause=N that pause (cycles).
`timescale 1ns/1ps
module tb_cue_mount;
    parameter FW="psx_cue_fw";
    parameter LC=0;
    parameter CH=0;
    parameter BOUND_COUNT=16;
    parameter MOUNT_LIMIT=20000000;
    parameter STREAM_LIMIT=2000000;
    localparam [31:0] STRUCT=32'h2C000000;
    reg clk=0; always #5 clk=~clk;
    reg in_menu=0, allcomplete=0; wire s_allcomplete;
    reg [2:0] disc_setting=0; wire table_grant;
    reg reset=1;

    // ---------------- file system ----------------
    reg [7:0] fs_bytes[0:4194303];
    reg [31:0] fs_meta[0:255];          // per file: start, size
    reg [31:0] fs_path[0:8191];        // per file: 64 words, LE, NUL-terminated
    reg [31:0] table_exp[0:399];
    reg [31:0] cheatcheck[0:127];
    reg [31:0] bounds[0:BOUND_COUNT-1];
    reg [7:0] image[0:2097151];
    integer nfiles, picked, expect_size, nsectors, expect_fail, expect_bin, launch, expect_json, size2, nsectors2, menu2, slot2;
    reg [7:0] slot_of[0:1023];
    integer sk; reg [8*16:1] pname;
    reg [8*256-1:0] dir;

    // ---------------- APF bridge ----------------
    reg bridge_wr=0, bridge_rd=0; reg [31:0] bridge_addr=0, bridge_data=0;
    reg slot_update=0; reg [15:0] slot_update_id=0; reg [31:0] slot_update_size=0;
    wire s_slot_update; wire [15:0] s_slot_update_id; wire [31:0] s_slot_update_size;
    wire s_bridge_wr; wire [31:0] s_bridge_addr, s_bridge_data, struct_rd_data;
    reg [9:0] table_addr=0; reg [31:0] table_q=0; wire [31:0] table_view;
    reg u_read=0; wire u_ready; reg [15:0] u_id=0; reg [31:0] u_offset=0, u_bridge=0, u_length=0;
    wire u_done; wire [2:0] u_error;
    wire d_read, d_getfile, d_openfile; wire [15:0] d_id; wire [31:0] d_offset, d_bridge, d_length;
    reg d_done=1; reg [2:0] d_error=0;
    // +sdrop=N: the stream's Nth sector read is never answered by the Pocket. With the save-cmd-abort step
    // (CMD_ABORT: psx_cue_mount's d_abort) core_bridge_cmd answers it with done and error 7 once the
    // firmware gives it up; the firmware must then ask again and the stream must get the right data.
    wire d_abort; reg aborted=0; integer sdrop=0, s_dropped=0;
    reg save_hold=0;
    wire [3:0] cur_disc_o;   // save-disc-wrong (DISC_REPORT): the firmware's disc in the drive
`ifndef DISC_REPORT
    assign cur_disc_o=4'd15;
`endif   // save-readout-end (SAVE_HOLD: psx_cue_mount with the step): a save holds the drive
`ifndef CMD_ABORT
    assign d_abort=0;
`endif
    always @(posedge clk) if(d_abort) aborted<=1;
    wire cue_mounted, mount_failed;
    wire [255:0] dbg_words;   // probe readout (DEBUG)
    wire [31:0] param_struct, resp_struct;

    reg cheats_on=0, vbl_tgl=0, ch_ack=0; reg [15:0] ch_q=0;
    wire ch_tgl, ch_rnw, ch_byte; wire [20:0] ch_addr; wire [15:0] ch_data;
    // extras-file: the settings word
    wire extras_wr; wire [31:0] extras_data; reg [31:0] extras_got=0; integer extras_n=0; reg [31:0] extras_want;
    always @(posedge clk) if(extras_wr===1'b1) begin extras_got<=extras_data; extras_n<=extras_n+1; end
`ifdef BOOT_SUM
    // cheats: the CPU's stores to main RAM (bios_write) go past psx_boot_name, which sums the boot name
    reg bw_ena=0; reg [24:0] bw_addr=0; reg [31:0] bw_data=0; reg [3:0] bw_be=0; reg nd=0; wire [31:0] boot_sum;
    psx_boot_name boot_name(.clk(clk),.wr(bw_ena),.wr_addr(bw_addr),.wr_data(bw_data),.wr_be(bw_be),
        .rd(nd && ch_rnw && ch_byte),.rd_addr(ch_addr),.rd_q(ch_q),.sum(boot_sum));
    task bios_write(input [20:0] a, input [31:0] d, input word); begin
        @(posedge clk); #1; bw_ena=1; bw_addr={4'd0,a[20:2],2'b00}; bw_be=word ? 4'hf : 4'b0001<<a[1:0]; bw_data=word ? d : {24'h5A3A3B,d[7:0]}<<(8*a[1:0]);
        if(word) begin mram[a[20:1]]=d[15:0]; mram[a[20:1]+1]=d[31:16]; end
        else if(a[0]) mram[a[20:1]][15:8]=d[7:0]; else mram[a[20:1]][7:0]=d[7:0];
        @(posedge clk); #1; bw_ena=0; repeat(40) @(posedge clk);
    end endtask
    // The kernel's start: the place cleared with words, one 0 byte, then the name (240 bits, the first letter on top).
    task bios_clear; for(bi=0;bi<8;bi=bi+1) bios_write(21'h0B8B0+4*bi,0,1); endtask
    task bios_name(input [239:0] name, input integer upto); begin
        bios_write(21'h0B8B0,0,0); bj=0;
        for(bi=0;bi<30 && bj<upto;bi=bi+1) if(name[239-8*bi -: 8]!=0) begin bios_write(21'h0B8B0+bj,name[239-8*bi -: 8],0); bj=bj+1;
            if(bj==8 && $test$plusargs("slowname")) bios_write(21'h0B8C0,32'h41414141,1); end   // a word written there in the middle of the name is no letter of it
        if(bj<upto) bios_write(21'h0B8B0+bj,0,0);
    end endtask
    // A Memory restores main RAM with words the BIOS does not write one by one.
    task restore_name(input [255:0] w); for(bi=0;bi<8;bi=bi+1) bios_write(21'h0B8B0+4*bi,{w[231-32*bi -: 8],w[239-32*bi -: 8],w[247-32*bi -: 8],w[255-32*bi -: 8]},1); endtask
`endif
    integer bi, bj;
    // cheats-wake: the save routine runs (a save, a load, a wake); core_top then switches the cheats off (+cheatrun: a tree with that step)
    reg long_on=0; integer long_n=0, long_s1=1, long_s2=2, long_s3=3;   // +long, below
    reg saving=0; wire cheat_run=$test$plusargs("cheatrun")!=0;
    task frames(input integer n, input integer len); for(bi=0;bi<n;bi=bi+1) begin vbl_tgl=!vbl_tgl; repeat(len) @(negedge clk); end endtask
    // the usual name, and Tomb Raider (Europe)'s way: no backslash, small letters (+lower)
    wire [239:0] NAME=$test$plusargs("lower") ? "cdrom:slus_005.94;1" : "cdrom:\\SLUS_005.94;1", NEXT="cdrom:\\SLUS_008.94;1";
`ifdef BOOT_SUM
    // +wake (check_cheats_wake.py). The core has just started and mounted the disc, as on a wake; the setting is on all the time.
    // A load never holds the drive (CD_FREEZE stays off), only a save does.
    integer wk, wa, wn, wc; reg gives;
    task sums(input [255:0] what); begin wa=cheat_accesses; wn=name_reads; wc=commands; end endtask
    task load_state; begin   // RAM comes back in parts, for some 100 frames on the Pocket
        saving=1; repeat(20) @(negedge clk); sums(""); mram['h8000]=0; mram['h8020]=16'h0100;
        frames(2,300000); restore_name(SAVED); frames(4,300000);
        if(cheat_accesses!=wa || name_reads!=wn) fail("main RAM accesses while a load puts RAM back");
        saving=0;
    end endtask
    // frames until the codes have run, ten at most; without codes for this game all ten, in which the list is looked for as long
    task settle; begin wk=0; while(wk<10 && !(gives && mram['h8000]===16'h1234)) begin frames(1,700000); wk=wk+1; end frames(1,300000); end endtask
    task want(input [255:0] what); if(gives ? mram['h8000]!==16'h1234 : cheat_accesses!=wa) begin $display("%0s: RAM %h, %0d accesses",what,mram['h8000],cheat_accesses-wa); fail("the cheats"); end endtask
    task wake_checks; begin
        gives=!$test$plusargs("nocht"); cheats_on=1;
        // RAM can still hold the name from before the Sleep: it counts only once a load has put it back
        for(wk=0;wk<8;wk=wk+1) begin mram[21'h05C58+2*wk]={SAVED[239-32*wk -: 8],SAVED[247-32*wk -: 8]}; mram[21'h05C59+2*wk]={SAVED[223-32*wk -: 8],SAVED[231-32*wk -: 8]}; end
        sums(""); frames(3,400000); bios_clear; frames(2,400000);
        if(cheat_accesses!=wa || name_reads!=wn || commands!=wc) fail("something was looked for before a load or a game");
        // +started: the Memory is loaded after the game has started by itself in this fresh core (its cheats are on); +half: while the BIOS
        // writes the name; else before it (a wake, or a Memory loaded right after the core's start: the same to this block)
        if($test$plusargs("started")) begin bios_name(NAME,99); settle; want("the game's own start"); end
        if($test$plusargs("half")) begin bios_name(NAME,14); frames(1,100000); end
        load_state; if(cue_mounted) check_disc(101,expect_size,nsectors); settle; want("load into a fresh core");
        if(name_reads-wn!=($test$plusargs("nofile") ? 0 : 32)) begin $display("%0d name reads",name_reads-wn); fail("the name after a wake"); end
        if($value$plusargs("long=%d",long_frames)) begin
            if($value$plusargs("longseed=%d",long_s1)) begin long_s2=long_s1*7+3; long_s3=long_s1*11+5; end
            long_play; end
        sums(""); frames(3,400000); if(commands!=wc || name_reads!=wn) fail("looked for again after a wake");
        // a save: the drive held too; the name is still known
        saving=1; save_hold=1; repeat(20) @(negedge clk); sums(""); frames(3,300000); if(cheat_accesses!=wa) fail("a cheat access during a save"); save_hold=0; saving=0;
        mram['h8000]=0; frames(2,400000); want("save"); if(commands!=wc || name_reads!=wn) fail("looked for again after a save");
        load_state; settle; want("load in the running game");
        // Restart Game: no name, no code; then the BIOS writes it
        bios_clear; mram['h8000]=0; frames(1,400000); sums(""); frames(2,400000); if(cheat_accesses!=wa || commands!=wc) fail("cheats without a game");
        bios_name(NAME,99); settle; want("restart after a wake"); if(name_reads!=wn) fail("the name was read after a restart");
        load_state; settle; want("load after a restart");
        // a load that begins between two codes stops them
        if(gives) begin wa=cheat_accesses; vbl_tgl=!vbl_tgl; wk=0; while(cheat_accesses==wa && wk<700000) begin @(negedge clk); wk=wk+1; end saving=1; wa=cheat_accesses; repeat(400000) @(negedge clk);
            if(cheat_accesses-wa>2) begin $display("%0d accesses",cheat_accesses-wa); fail("the codes ran on into a load"); end saving=0; end
    end endtask
`endif
`ifdef BOOT_SUM
    // +long=N (check_cheats_wake.py): a game played on after an early load. N frames of any length, the codes in each, while the
    // drive reads sector after sector at any moment and the card answers as it likes. Each sector must come, and come right.
    integer long_frames=0, long_ran=0, long_reads=0, long_gap; reg long_end=0;
    task long_play; begin
        long_on=1; long_end=0; in_stream=1;
        fork
            begin for(long_n=0;long_n<long_frames;long_n=long_n+1) begin
                    mram['h8000]=0; vbl_tgl=!vbl_tgl; repeat(200000+$unsigned($random(long_s1))%1000000) @(negedge clk);
                    if(mram['h8000]===16'h1234) long_ran=long_ran+1; end
                long_end=1; end
            begin : disc integer ls, li, lj; reg [31:0] lw;
                while(!long_end) begin
                    ls=$unsigned($random(long_s3))%nsectors; stream_read(101,ls*2352,32'h24000000,2352); long_reads=long_reads+1;
                    if(u_error!=0) fail("+long: sector read error");
                    for(li=0;li<588;li=li+1) begin for(lj=0;lj<4;lj=lj+1) lw[8*lj+:8]=image[ls*2352+4*li+lj]; if(cap[li]!==lw) begin $display("sector %0d of %0d word %0d: got %08x want %08x",ls,nsectors,li,cap[li],lw); fail("+long: sector data"); li=588; end end
                    long_gap=$unsigned($random(long_s3)); repeat(long_gap[31] ? long_gap[7:0] : long_gap[17:0]) @(negedge clk);
                end end
        join
        long_on=0; $display("mount: long play, %0d frames, the codes in %0d, %0d sectors, lowest stack %h",long_frames,long_ran,long_reads,min_store);
        if(long_reads<long_frames/2 || long_ran<long_frames*8/10) fail("+long: too little happened");
    end endtask
`endif
`ifdef BOOT_SUM
    // +onecode=ADDR (check_one_code.py): a list with one code, ADDR 0000. 60 frames: each must make exactly one access, a halfword write of 0000 there.
    reg [20:0] one_a; integer one_n, one_w, one_seen=0;
    always @(posedge clk) if($test$plusargs("onecode") && ch_tgl!==ch_ack && ch_ack===one_ack0) begin
        one_ack0=!ch_ack; one_seen=one_seen+1;
        if(ch_rnw || ch_byte || ch_addr!==one_a || ch_data!==16'h0000) begin $display("access: read %b byte %b address %h data %h",ch_rnw,ch_byte,ch_addr,ch_data); fail("+onecode: another access"); end end
    reg one_ack0=0;
    task one_code; begin
        if(!$value$plusargs("onecode=%h",one_a)) fail("+onecode=ADDR");
        cheats_on=1; bios_name(NAME,99);
        for(one_n=0;one_n<12 && cheat_accesses==0;one_n=one_n+1) begin @(negedge clk); vbl_tgl=!vbl_tgl; repeat(6000000) @(negedge clk); end
        for(one_n=0;one_n<60;one_n=one_n+1) begin
            mram[one_a[20:1]]=16'hFFFF; one_w=cheat_accesses; vbl_tgl=!vbl_tgl;
            if(one_n%10==5) check_disc(101,expect_size,nsectors);   // the disc's reads in between
            repeat(400000) @(negedge clk);
            if(cheat_accesses-one_w!=1 || mram[one_a[20:1]]!==16'h0000) begin $display("frame %0d: %0d accesses, RAM %h",one_n,cheat_accesses-one_w,mram[one_a[20:1]]); fail("+onecode: not once per frame"); end
        end
        $display("one code: 60 frames, one halfword write of 0000 at %h in each, %0d accesses seen on the port in all",one_a,one_seen);
    end endtask
`endif
    localparam [255:0] SAVED={"cdrom:\\SLUS_005.94;1",96'd0};
    psx_cue_mount #(.LIBCRYPT(LC),.CHEATS(CH),.DEBUG(1),.FIRMWARE0({FW,"0.hex"}),.FIRMWARE1({FW,"1.hex"}),.FIRMWARE2({FW,"2.hex"}),.FIRMWARE3({FW,"3.hex"})) dut(.clk(clk),.reset(reset),.in_menu(in_menu),.allcomplete(allcomplete),.disc_setting(disc_setting),.table_grant(table_grant),.s_allcomplete(s_allcomplete),.bridge_wr(bridge_wr),.bridge_rd(bridge_rd),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
        .struct_rd_data(struct_rd_data),.slot_update(slot_update),.slot_update_id(slot_update_id),.slot_update_size(slot_update_size),
        .s_slot_update(s_slot_update),.s_slot_update_id(s_slot_update_id),.s_slot_update_size(s_slot_update_size),
        .s_bridge_wr(s_bridge_wr),.s_bridge_addr(s_bridge_addr),.s_bridge_data(s_bridge_data),
        .table_addr(table_addr),.table_q(table_q),.table_view(table_view),
        .u_read(u_read),.u_ready(u_ready),.u_id(u_id),.u_offset(u_offset),.u_bridge(u_bridge),.u_length(u_length),
        .u_done(u_done),.u_error(u_error),.d_read(d_read),.d_getfile(d_getfile),.d_openfile(d_openfile),.d_id(d_id),
        .d_offset(d_offset),.d_bridge(d_bridge),.d_length(d_length),.d_done(d_done),.d_error(d_error),
`ifdef CMD_ABORT
        .d_abort(d_abort),
`endif
`ifdef SAVE_HOLD
        .save_hold(save_hold),.cmd_busy_o(),
`endif
`ifdef DISC_REPORT
        .cur_disc_o(cur_disc_o),
`endif
`ifdef EXTRAS
        .extras_wr(extras_wr),.extras_data(extras_data),
`endif
        .param_struct(param_struct),.resp_struct(resp_struct),.cue_mounted(cue_mounted),.mount_failed(mount_failed),.dbg_words(dbg_words),
`ifdef BOOT_SUM
        .boot_sum(boot_sum),
`endif
        .cheats_on(cheats_on && !(saving && cheat_run)),.vbl_tgl(vbl_tgl),.ch_ack(ch_ack),.ch_q(ch_q),.ch_tgl(ch_tgl),.ch_rnw(ch_rnw),.ch_byte(ch_byte),
        .ch_addr(ch_addr),.ch_data(ch_data));

    // ---------------- main RAM model (CH) ----------------
    reg [15:0] mram[0:1048575];
    integer cheat_accesses=0, name_reads=0, min_store='h4000;
    initial for(mi=0;mi<1048576;mi=mi+1) mram[mi]=0;
    initial forever begin
        @(posedge clk); #1;
        if(ch_tgl!==ch_ack && CH!=0) begin
            repeat(12) @(posedge clk); #1;
            if(ch_rnw) ch_q=mram[ch_addr[20:1]];
            else if(!ch_byte) mram[ch_addr[20:1]]=ch_data;
            else if(ch_addr[0]) mram[ch_addr[20:1]][15:8]=ch_data[7:0];
            else mram[ch_addr[20:1]][7:0]=ch_data[7:0];
            if(ch_addr>=21'h0B8B0 && ch_addr<21'h0B8D0) name_reads=name_reads+1; else cheat_accesses=cheat_accesses+1;
            repeat(3) @(posedge clk); #1;
`ifdef BOOT_SUM
            nd=1; @(posedge clk); #1; nd=0;   // cheat_done
`endif
            if(!(long_on && long_n==20 && $test$plusargs("lostack"))) ch_ack=ch_tgl;   // +lostack, a fault: one answer never comes
            else wait(0);
        end
    end
    // the stack (0x3E50-0x3FFF): the lowest firmware store in it
    always @(posedge clk) if(dut.a_we && dut.adr[13:0]>=14'h3E50 && dut.adr[13:0]<min_store) min_store=dut.adr[13:0];

    integer mount_lim=0, cold102=0, reads102=0, apf_lat=0, coldopen=0, hold=0, errors=0, commands=0, opens=0, reads=0, cold=0, launch_tries=0, want_tries=0;
    integer mount_drop_slot=-1, mount_drop_offset=0, mount_drops=1, mount_dropped=0;
    time last_cmd=0, retry_gap=0;
    // The stream's reads while APF is busy (a Memory being written): +serr=N answers the first N
    // commands into the stream's window with error 2, +sopen=N the first N opens after the mount
    // with error 5, +sstall=N leaves the first such command unanswered for N clocks. The firmware
    // must ask again after a pause (+spause=N clocks at least) and the stream must see no error.
    integer serr=0, sopen=0, sstall=0, spause=0, in_stream=0, s_failed=0, s_open_failed=0, s_stalled=0;
    reg giveup_wait=0; integer s_giveups=0;   // +sgiveup
    // +saudio (CD timing 2026-12-03, release062 cd_fetch_split): every stream read of a sector in an audio track fails
    // (APF error 2, for good). +ssilence (CUE_AUDIO_SILENCE firmware): it must come back with no error and a zero
    // sector; without it, with its error after the tries. s_audio counts the sectors checked.
    reg sfail_now=0, saudio=0, ssil=0; integer s_audio=0, ar;
    function automatic is_audio(input integer s);
        integer r; begin is_audio=0; for(r=0;r<(table_exp[0]&255);r=r+1) if(s+150>=table_exp[4+4*r]) is_audio=table_exp[6+4*r][16]; end
    endfunction
    reg slong=0;   // the past-the-end read: the firmware's tries (cd-fetch-err), not one answer
    // +sstale=N: a card write invalidates the open track files at the stream's Nth sector read: from
    // then every read in the stream's window answers error 2 until a track file is opened again
    // (drive-state.md; the firmware must reopen, not ask the same handle for ever).
    integer sstale=0, s_reads=0, s_stale_fail=0, s_reopened=0; reg stale_on=0;
    time s_fail_at=0, s_gap=0;
    integer mount_commands, mount_opens, mount_reads;
    time mount_time;
    task fail(input [8*80-1:0] what); begin $display("FAIL: %0s", what); errors=errors+1; end endtask

    task bwrite(input [31:0] a, input [31:0] d);
        begin @(negedge clk); bridge_wr=1;bridge_addr=a;bridge_data=d; @(negedge clk); bridge_wr=0; end
    endtask
    task bread(input [31:0] a, output [31:0] d);
        // APF's bridge (io_bridge_peripheral): address, data sampled 4
        // clocks later, then bridge_rd; the data is the previous read's word.
        begin
            @(negedge clk); bridge_addr=a; repeat(4) @(negedge clk); bridge_rd=1; @(negedge clk); bridge_rd=0;
            bridge_addr=a+4; repeat(4) @(negedge clk); d=struct_rd_data; bridge_rd=1; @(negedge clk); bridge_rd=0;
        end
    endtask

    // ---------------- host model ----------------
    reg prev_rd=0, prev_gf=0, prev_of=0;
    integer i, j, f, start, size, k, match, kind, oform, mform, sw;
    reg [8191:0] real_path[0:127];
    integer fd, seek_result, byte_value;
    reg [31:0] w, pw;
    initial forever begin
        @(posedge clk); #1;
        if((d_read && !prev_rd) || (d_getfile && !prev_gf) || (d_openfile && !prev_of)) begin
            commands=commands+1;
            kind=d_read && !prev_rd ? 0 : d_getfile && !prev_gf ? 1 : 2;
            if(!s_allcomplete && kind==0 && d_id==0 && d_offset==0 && d_length==4) begin
                launch_tries=launch_tries+1;
                if(launch_tries>1 && (launch_tries==2 || $time-last_cmd<retry_gap)) retry_gap=$time-last_cmd;
            end
            prev_rd=d_read;prev_gf=d_getfile;prev_of=d_openfile;
            if(s_fail_at!=0) begin
                if(s_gap==0 || $time-s_fail_at<s_gap) s_gap=$time-s_fail_at;
                s_fail_at=0;
            end
            if($test$plusargs("trace")) $display("%0t cmd kind %0d id %0d off %0d br %08x len %0d",$time,kind,d_id,d_offset,d_bridge,d_length);
            repeat(3) @(negedge clk); d_done=0; d_error=0;
            repeat(5) @(negedge clk);
            if(long_on) repeat($unsigned($random(long_s2))%((long_s2&7)==0 ? 400000 : 30000)) @(negedge clk);   // +long: a card with moods
            repeat(apf_lat) @(negedge clk);     // +apf_lat=N: a slow answer that still succeeds
            // Drop metadata reads before allcomplete, exactly as the host can on wake.
            if(!s_allcomplete && kind==0 && d_id==mount_drop_slot && d_offset==mount_drop_offset &&
               d_length==4 && mount_dropped<mount_drops) begin
                mount_dropped=mount_dropped+1;
                wait(d_abort);
                d_error=7;
                if($test$plusargs("mount_hold")) begin
                    save_hold=1;
                    repeat(100000) begin
                        @(negedge clk);
                        if(d_read || d_getfile || d_openfile) $fatal(1,"mount retry issued while a save held the drive");
                    end
                    save_hold=0;
                end
            end else if(commands<=cold) d_error=2;   // a cold card's failed read, getfile or open
            else if(kind==0 && d_id==102 && reads102<cold102) begin reads102=reads102+1; d_error=2; end   // +cold102=N: slot 102's first N reads fail (a waking card, Mega Man Legends' Track 2)
            else if(kind==0) begin
                reads=reads+1;
                f=slot_of[d_id];
                if(f==255) d_error=$test$plusargs("empty2") ? 2 : 3;   // +empty2: a defined slot with no file (APF's 2)
                else begin
                    start=fs_meta[2*f]; size=fs_meta[2*f+1];
                    if(d_offset+d_length>size) d_error=2;
                    else begin
                        if($test$plusargs("real_files")) begin
                            fd=$fopen(real_path[f],"rb");
                            if(!fd) $fatal(1,"cannot open private host file %0d",f);
                            seek_result=$fseek(fd,d_offset,0);
                            if(seek_result!=0) $fatal(1,"private host seek failed");
                        end
                        for(i=0;i<d_length;i=i+4) begin
                            for(j=0;j<4;j=j+1) begin
                                if(i+j>=d_length) w[8*j+:8]=0;
                                else if($test$plusargs("real_files")) begin
                                    byte_value=$fgetc(fd);
                                    if(byte_value<0) $fatal(1,"private host short read");
                                    w[8*j+:8]=byte_value;
                                end else w[8*j+:8]=fs_bytes[start+d_offset+i+j];
                            end
                            bwrite(d_bridge+i,w);
                        end
                        if($test$plusargs("real_files")) $fclose(fd);
                    end
                end
            end else if(kind==1) begin
                f=slot_of[d_id];
                if(f==255 || $test$plusargs("nogetfile")) d_error=3;   // nogetfile: APF gives a game JSON's slots no path
                else for(i=0;i<64;i=i+1) bwrite(resp_struct+4*i,fs_path[64*f+i]);
            end else begin
                // openform=N: this host takes a path only in the firmware's
                // open form N (0 as getfile wrote it, 1 bytes swapped in each
                // word, 2 from the second struct) and answers any other with
                // 4, as the Pocket answered form 0.
                if(!$value$plusargs("openform=%d",oform)) oform=0;
                opens=opens+1;
                match=255; mform=-1;
                for(sw=0;sw<2;sw=sw+1) for(f=0;f<nfiles;f=f+1) begin
                    k=1;
                    for(i=0;i<64 && k==1;i=i+1) begin
                        bread(param_struct+4*i,pw); w=fs_path[64*f+i];
                        if(sw) pw={pw[7:0],pw[15:8],pw[23:16],pw[31:24]};
                        for(j=0;j<4;j=j+1) if(k==1) begin
                            if(pw[8*j+:8]!=w[8*j+:8]) k=0;
                            else if(w[8*j+:8]==0) k=2;
                        end
                    end
                    if(k==2 && match==255) begin match=f; mform=param_struct!=STRUCT ? (sw ? 5 : 2) : sw; end
                end
                bread(param_struct+256,pw); if(pw!=0) fail("openfile flags not 0");
                if(match==255) d_error=oform ? 4 : 3;   // 3: no such file (Analogue's openfile results; 1 = made)
                else if(mform!=oform) d_error=4;
                else slot_of[d_id]=match;
            end
            if($test$plusargs("trace")) $display("%0t   done err %0d",$time,d_error);
            if(kind==2 && opens<=coldopen) d_error=5;   // +coldopen=N: an open's general error
            if(in_stream && kind==0 && d_bridge[31:13]==19'h12000 && d_error==0) begin
                if(sstall!=0 && !s_stalled) begin s_stalled=1; repeat(sstall) @(negedge clk); end
                if(s_failed<serr) begin d_error=2; s_failed=s_failed+1; s_fail_at=$time; end
                if(sfail_now) begin d_error=2; s_fail_at=$time; end
            end
            if(in_stream && kind==0 && d_bridge[31:13]==19'h12000 && d_error==0) begin
                s_reads=s_reads+1;
                if(sstale!=0 && s_reads==sstale) stale_on=1;
                if(stale_on) begin d_error=2; s_stale_fail=s_stale_fail+1; s_fail_at=$time; end
                if(sdrop!=0 && s_reads==sdrop && !s_dropped) begin
                    s_dropped=1;
                    while(!aborted) @(negedge clk);   // no answer; the abort ends it (core_bridge_cmd: done, error 7)
                    d_error=7;
                end
            end
            if(kind==2 && d_error==0 && stale_on) begin stale_on=0; s_reopened=s_reopened+1; end
            if(in_stream && kind==2 && d_error==0 && s_open_failed<sopen) begin
                d_error=5; s_open_failed=s_open_failed+1; slot_of[d_id]=255; s_fail_at=$time;
            end
            @(negedge clk); d_done=1; last_cmd=$time;
        end
        prev_rd=d_read;prev_gf=d_getfile;prev_of=d_openfile;
    end

    // ---------------- stream stand-in ----------------
    reg [31:0] cap[0:2047];
    reg prev_sw=0;
    always @(posedge clk) begin
        prev_sw<=s_bridge_wr;
        if(s_bridge_wr && !prev_sw && s_bridge_addr[31:13]==19'h12000) cap[s_bridge_addr[12:2]]<=s_bridge_data;
    end
    task stream_read(input [15:0] id, input [31:0] off, input [31:0] br, input [31:0] len);
        begin
            @(negedge clk); u_read=1;u_id=id;u_offset=off;u_bridge=br;u_length=len;
            while(!u_ready) @(negedge clk);
            @(negedge clk); u_read=0;
            if(u_done) fail("done still high after accept");
            tries=0; while(!u_done && tries<(sdrop!=0 || slong ? 100*STREAM_LIMIT : STREAM_LIMIT)) begin @(negedge clk); tries=tries+1; end
            if(!u_done) begin $fatal(1,"stream read timed out (bench limit)"); end
        end
    endtask
    reg [31:0] tmem[0:63];
    always @(posedge clk) table_q<=tmem[table_addr];

    reg [8*256-1:0] base;
    integer sec, s_got, tries, mi, mj, mk; reg [31:0] mw;
    reg got_update; reg [31:0] got_size;
    always @(posedge clk) if(s_slot_update && s_slot_update_id==16'd101) begin got_update<=1;got_size<=s_slot_update_size;end

    // A mounted virtual disc in slot dslot (101 or 201): table sizes, the
    // table file, sectors at every file boundary, a read past the end.
    task check_disc(input [15:0] dslot, input integer size, input integer nsec);
        begin
            // ID/size lookups: DISC_SLOT and TABLE_SLOT at their virtual sizes.
            @(negedge clk); table_addr=dslot==101 ? 2 : 8; @(negedge clk); table_addr=dslot==101 ? 3 : 9; @(negedge clk); @(negedge clk);
            if(table_view!==size) fail("table view: disc size");
            table_addr=dslot==101 ? 4 : 10; @(negedge clk); table_addr=dslot==101 ? 5 : 11; @(negedge clk); @(negedge clk);
            if(table_view!==1600) fail("table view: table size");
            table_addr=6; @(negedge clk); table_addr=7; @(negedge clk); @(negedge clk);
            if(table_view!==0) fail("table view: other slot");
            // The table file.
            in_stream=1;
            stream_read(dslot+1,0,32'h24001000,1600);
            if(u_error!=0) fail("table read error");
            for(mi=0;mi<400;mi=mi+1) if(cap[1024+mi]!==table_exp[mi]) begin
                $display("table word %0d: got %08x want %08x",mi,cap[1024+mi],table_exp[mi]); fail("track table word"); end
            // Sectors, including every file boundary (out of order: reopens).
            for(mk=0;mk<BOUND_COUNT;mk=mk+1) if(bounds[mk]!==32'hffffffff) begin
                sec=bounds[mk];
                if(saudio && is_audio(sec)) begin
                    sfail_now=1; stream_read(dslot,sec*2352,32'h24000000,2352); sfail_now=0; s_audio=s_audio+1;
                    if(ssil) begin
                        if(u_error!=0) fail("an audio sector the Pocket cannot read was not answered with silence");
                        for(mi=0;mi<588;mi=mi+1) if(cap[mi]!==32'd0) begin fail("audio give-up: not a zero sector"); mi=588; end
                    end else begin
                        if(u_error==0) fail("an audio sector failing past the bound was not given up");
                        repeat(spause) @(negedge clk);   // the game's next command (after INT5) comes later
                    end
                end else begin
                stream_read(dslot,sec*2352,32'h24000000,2352);
                // +sgiveup (with +serr above the firmware's 10 tries): the first sector read is given
                // up with its error (cd-fetch-err), and asking again then reads it.
                if(giveup_wait && u_error==0) fail("a read failing past the bound was not given up");
                if(giveup_wait) begin giveup_wait=0; s_giveups=s_giveups+1; repeat(spause) @(negedge clk);   // the game's next ReadN (after INT5) asks later
                    stream_read(dslot,sec*2352,32'h24000000,2352); end
                if(u_error!=0) fail("sector read error");
                for(mi=0;mi<588;mi=mi+1) begin
                    for(mj=0;mj<4;mj=mj+1) mw[8*mj+:8]=image[($test$plusargs("real_files") ? mk : sec)*2352+4*mi+mj];
                    if(cap[mi]!==mw) begin $display("sector %0d word %0d: got %08x want %08x",sec,mi,cap[mi],mw); fail("sector data"); mi=588; end
                end
                end   // +saudio else
            end
            // Past the end: an APF error comes back. Since cd-fetch-err the firmware tries it SERVE_TRIES
            // times like any failing read (the stream itself never sends one), each try searching the disc's
            // files, so a many-file disc (json-tsz72: 72) gets the long limit.
            slong=1; stream_read(dslot,nsec*2352,32'h24000000,2352); slong=0;
            if(u_error==0) fail("read past the disc succeeded");
        end
    endtask

    // +gentable (CUE_GENTABLE firmware, release062 area061_cd_stream_gentable.py): the one-file stream's
    // table request outside a cue (length 1,604, offset = end LBA x 2,352) gets table_word's words for one data
    // track: 0x101, end, end MM:SS, 0, 0, end - 1, 00:02, then zeros.
    function automatic [31:0] gt_msf(input integer v);
        integer m, sc; begin m=v/4500; sc=v/75%60; gt_msf={16'b0,4'(m/10),4'(m%10),4'(sc/10),4'(sc%10)}; end
    endfunction
    task gt_check(input [15:0] id, input integer e);
        reg [31:0] want;
        begin
            stream_read(id,e*2352,32'h24001000,1604);
            if(u_error!=0) fail("generated table: error");
            for(mi=0;mi<400;mi=mi+1) begin
                want=mi==0 ? 32'h101 : mi==1 ? e : mi==2 ? gt_msf(e) : mi==5 ? e-1 : mi==6 ? 32'd2 : 32'd0;
                if(cap[1024+mi]!==want) begin $display("generated table %0d word %0d: got %08x want %08x",id,mi,cap[1024+mi],want); fail("generated table word"); mi=400; end
            end
            gt_checks=gt_checks+1;
        end
    endtask
    integer gt_checks=0, ch_frames=0, ch_opens=0, ch_cmds=0;

    initial begin
        if(!$value$plusargs("base=%s",base)) $fatal(1,"no +base");
        if($test$plusargs("real_files")) $readmemh({base,"/real_paths.hex"},real_path);
        else $readmemh({base,"/fs.hex"},fs_bytes);
        $readmemh({base,"/meta.hex"},fs_meta);
        $readmemh({base,"/paths.hex"},fs_path);
        if(!$value$plusargs("nfiles=%d",nfiles)) $fatal(1,"no +nfiles");
        if(!$value$plusargs("picked=%d",picked)) $fatal(1,"no +picked");
        if(!$value$plusargs("size=%d",expect_size)) expect_size=0;
        if(!$value$plusargs("sectors=%d",nsectors)) nsectors=0;
        if(!$value$plusargs("size2=%d",size2)) size2=0;
        // The menu Disc that loads the second disc and the slot the stream
        // then reads it from (Disc 5 remounts slot 101: psx_disc_menu).
        if(!$value$plusargs("menu2=%d",menu2)) menu2=1;
        if(!$value$plusargs("slot2=%d",slot2)) slot2=201;
        if(!$value$plusargs("sectors2=%d",nsectors2)) nsectors2=0;
        expect_fail=$test$plusargs("fail");
        expect_bin=$test$plusargs("bin");
        launch=$test$plusargs("launch");
        expect_json=$test$plusargs("json");
        if(!$value$plusargs("cold=%d",cold)) cold=0;
        if($value$plusargs("mount_drop=%d",mount_drop_slot)) begin
            if(!$value$plusargs("mount_drop_offset=%d",mount_drop_offset)) mount_drop_offset=0;
            if(!$value$plusargs("mount_drops=%d",mount_drops)) mount_drops=1;
        end
        if(!$value$plusargs("apf_lat=%d",apf_lat)) apf_lat=0;
        if(!$value$plusargs("coldopen=%d",coldopen)) coldopen=0;
        if(!$value$plusargs("cold102=%d",cold102)) cold102=0;
        if(!$value$plusargs("mountlimit=%d",mount_lim)) mount_lim=MOUNT_LIMIT;
        if(!$value$plusargs("serr=%d",serr)) serr=0;
        giveup_wait=$test$plusargs("sgiveup");
        saudio=$test$plusargs("saudio"); ssil=$test$plusargs("ssilence");
        if(!$value$plusargs("sstale=%d",sstale)) sstale=0;
        if(!$value$plusargs("sdrop=%d",sdrop)) sdrop=0;
        if(!$value$plusargs("sopen=%d",sopen)) sopen=0;
        if(!$value$plusargs("sstall=%d",sstall)) sstall=0;
        if(!$value$plusargs("spause=%d",spause)) spause=0;
        if(!$value$plusargs("hold=%d",hold)) hold=0;   // a card that never answers: after this many tries the stream must still wait
        if(!$value$plusargs("tries=%d",want_tries)) want_tries=0;
        if(nsectors!=0) begin $readmemh({base,"/table.hex"},table_exp); $readmemh({base,"/image.hex"},image); $readmemh({base,"/bounds.hex"},bounds); end
        for(mi=0;mi<1024;mi=mi+1) slot_of[mi]=255;
        for(mi=0;mi<64;mi=mi+1) tmem[mi]=0;
        tmem[0]=32'h20; tmem[1]=524288; tmem[2]=101; tmem[3]=launch ? 0 : fs_meta[2*picked+1]; tmem[4]=102; tmem[5]=0; tmem[6]=100; tmem[7]=0;
        tmem[8]=201; tmem[9]=0; tmem[10]=202; tmem[11]=0;   // the Disc menu's disc 2 (size 0: not in the game file)
        got_update=0;
        repeat(4) @(negedge clk); reset=0;
        if(launch) begin
            // The user picks a file from the launch list (slot 0); APF loads
            // the slots, then the stream waits for s_allcomplete.
            if(picked>=0) slot_of[0]=picked;
            if($value$plusargs("cue100=%d",mi)) slot_of[100]=mi;   // a game JSON's slots
            if($value$plusargs("trk102=%d",mi)) slot_of[102]=mi;
            if($value$plusargs("slot99=%d",mi)) slot_of[99]=mi;    // the game JSON's .sbi
            if($value$plusargs("slot98=%d",mi)) slot_of[98]=mi;    // its cheat list
            if($value$plusargs("slot97=%d",mi)) slot_of[97]=mi;    // its track sizes
            if($test$plusargs("no102")) begin slot_of[102]=255; slot_of[100]=255; slot_of[101]=0; end   // a plain image: slot 101 only
            // Its .bin files in 101, 102, ... (pupdate, Pocket Sync, 0.5.2)
            for(sk=101;sk<120;sk=sk+1) begin $sformat(pname,"slot%0d=%%d",sk); if($value$plusargs(pname,mi)) slot_of[sk]=mi; end
            // +sizes / +sizes_swap: the Chip32 loader's size block (psx_bios_check.asm
            // fw_size) for slots 0, 99, 100, 101, 102, 98, then "SIZE"; _swap writes
            // every word byte-swapped, as a Chip32 pmpw may arrive.
            if($test$plusargs("sizes") || $test$plusargs("sizes_swap")) begin
                sw=$test$plusargs("sizes_swap");
                for(mi=0;mi<6;mi=mi+1) begin
                    sk=mi==0 ? 0 : mi==1 ? 99 : mi==2 ? 100 : mi==3 ? 101 : mi==4 ? 102 : 98;
                    w=slot_of[sk]!=255 ? fs_meta[2*slot_of[sk]+1] : 0;
                    if(sk==0 && $test$plusargs("size0")) w=512;   // a game JSON in slot 0
                    bwrite(32'h2C0001C4+4*mi, sw ? {w[7:0],w[15:8],w[23:16],w[31:24]} : w);
                end
                bwrite(32'h2C0001C0, sw ? 32'h455A4953 : 32'h53495A45);
            end
            @(negedge clk); allcomplete=1; last_cmd=$time;
            tries=0;
            while(!s_allcomplete && tries<mount_lim && !(hold && launch_tries>=hold)) begin @(negedge clk); tries=tries+1; end   // +mountlimit=N: a launch that retries to its bound (json-cold-giveup)
            if(hold) begin
                if(s_allcomplete || launch_tries<hold) fail("a card that never answers must keep the stream waiting");
                else $display("launch: %0d tries, still waiting",launch_tries);
                if(errors==0) $display("PASS"); $finish;
            end
            if(!s_allcomplete) begin fail("stream allcomplete never released"); $finish; end
            $display("launch: %0d tries, shortest pause before a retry %0d cycles",launch_tries,retry_gap/10);
            if(want_tries && launch_tries!=want_tries) fail("launch tries");
            if($value$plusargs("minpause=%d",mi) && retry_gap/10<mi) fail("no pause before a launch retry");
            got_size=dut.view_disc ? dut.disc_bytes : 0;
            if(got_update) fail("launch pick sent a slot update");
            // The stream's table lookups see the disc's size.
            if(dut.view_disc) begin
                @(negedge clk); table_addr=2; @(negedge clk); table_addr=3; @(negedge clk); @(negedge clk);
                if(table_view!==got_size) fail("launch: table view disc size");
            end
        end else begin
            // The user picks a file with Load disc.
            slot_of[101]=picked;
            @(negedge clk); slot_update=1;slot_update_id=101;slot_update_size=fs_meta[2*picked+1];
            @(negedge clk); slot_update=0;
            tries=0;
            while(!got_update && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
            if(!got_update) begin fail("no slot update for the stream"); $finish; end
        end
        if(mount_drop_slot>=0 && mount_dropped!=mount_drops) fail("bench: planned mount read was not dropped");
        mount_time=$time; mount_commands=commands; mount_opens=opens; mount_reads=reads;
        $display("mount_cost: cycles=%0d reads=%0d opens=%0d commands=%0d",mount_time/10,mount_reads,mount_opens,mount_commands);
        if($value$plusargs("maxreads=%d",mi) && mount_reads>mi) fail("boot mount probed sizes the Chip32 loader gave");
        $display("mount: size %0d after %0d commands (%0d opens), cue_mounted %0d failed %0d",got_size,commands,opens,cue_mounted,mount_failed);
        $display("probe: %h forms %h mask %h fail line %0d forms err %h, last cmd %h, last failed %h, path \"%s\" .. \"%s\"",dbg_words[31:27],dbg_words[26:16],dbg_words[15:0],dbg_words[43:32],dbg_words[61:44],dbg_words[95:64],dbg_words[127:96],{dbg_words[159:128],dbg_words[191:160]},{dbg_words[223:192],dbg_words[255:224]});
        if(expect_json) begin
            if(cue_mounted || dut.view_disc || mount_failed) fail("game JSON was not left to APF");
        end else if(expect_fail) begin
            if(got_size!=0 || !mount_failed || cue_mounted) fail("bad cue was mounted");
        end else if(expect_bin) begin
            if(got_size!=fs_meta[2*picked+1] || cue_mounted) fail("plain image not passed through");
            if($test$plusargs("gentable")) begin gt_check(102,150+got_size/2352); gt_check(202,449999); gt_check(302,151);
                $display("gentable: %0d tables checked",gt_checks); end
            if(launch && (!dut.view_disc || dut.view_table)) fail("launch bin not mounted");
            // Reads pass through unchanged.
            stream_read(101,2352,32'h24000000,2352);
            for(mi=0;mi<588;mi=mi+1) begin
                for(mj=0;mj<4;mj=mj+1) mw[8*mj+:8]=fs_bytes[fs_meta[2*picked]+2352+4*mi+mj];
                if(cap[mi]!==mw) begin fail("passthrough sector data"); mi=588; end
            end
        end else begin
            if(got_size!=expect_size || !cue_mounted) fail("virtual disc size");
            check_disc(101,expect_size,nsectors);
            if($test$plusargs("shold")) begin
                // A save holds the drive (save-readout-end): a stream read waiting then makes no APF
                // command until the hold ends, then it is read (drive-state.md section 9).
                @(negedge clk); save_hold=1; repeat(20) @(negedge clk); mi=commands;
                fork
                    begin stream_read(101,bounds[0]*2352,32'h24000000,2352); end
                    begin
                        repeat(600000) @(negedge clk);
                        if(commands!=mi) fail("an APF command while the save held the drive");
                        if(u_done) fail("the read ended while the save held the drive");
                        save_hold=0;
                    end
                join
                if(u_error!=0) fail("the held read ended with an error");
                for(mi=0;mi<588;mi=mi+1) begin
                    for(mj=0;mj<4;mj=mj+1) mw[8*mj+:8]=image[bounds[0]*2352+4*mi+mj];
                    if(cap[mi]!==mw) begin fail("sector data after the hold"); mi=588; end
                end
                $display("stream: held read answered after the hold");
                if(errors==0) $display("PASS"); else $display("%0d errors",errors);
                $finish;
            end
            if($test$plusargs("smenu")) begin
                // A Swap Discs value for a disc the game does not have arrives while the stream's
                // reads fail (the Pocket busy with a Memory): the read must not end with filler. Since
                // cd-fetch-err a read that keeps failing is given up with its error after the firmware's
                // SERVE_TRIES (10) tries, menu Disc or not (the stream answers no sector, cd_top INT5; the
                // game reads again), so the read either survives to the data or ends with an error after
                // those tries; the game's next read gets the right data once APF reads again; the absent
                // disc is reported and the lookups are released (drive-state.md).
                serr=1000000; s_failed=0; mi=-1;
                fork
                    begin stream_read(101,bounds[0]*2352,32'h24000000,2352); mi=s_failed; end
                    begin
                        repeat(300000) @(negedge clk);
                        if(u_done) fail("the failing read ended before the Pocket answered");
                        disc_setting=1;   // Disc 2: slot 201, not in the game file
                        repeat(1500000) @(negedge clk);
                        serr=s_failed;    // APF reads again
                    end
                join
                if(u_error!=0) begin
                    if(mi<10) fail("the failing read was given up before the firmware's tries");
                    $display("stream: the failing read was given up after %0d tries (cd-fetch-err)",mi);
                    stream_read(101,bounds[0]*2352,32'h24000000,2352);   // the game's next read
                    if(u_error!=0) fail("the read after the give-up failed");
                end
                for(mi=0;mi<588;mi=mi+1) begin
                    for(mj=0;mj<4;mj=mj+1) mw[8*mj+:8]=image[bounds[0]*2352+4*mi+mj];
                    if(cap[mi]!==mw) begin fail("sector data after the gap"); mi=588; end
                end
                tries=0; while(!table_grant && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
                if(!table_grant) fail("lookups held after the absent menu Disc");
                if(!mount_failed || !cue_mounted) fail("absent menu Disc not reported, or the disc dropped");
                $display("stream: %0d failed reads around an absent menu Disc, then the data",s_failed);
                if(errors==0) $display("PASS"); else $display("%0d errors",errors);
                $finish;
            end
            if($test$plusargs("sdead")) begin
                // A file that never reads again (card pulled, file gone): the read is asked
                // again and again; a pick from the menu ends it with the error and is taken.
                serr=1000000; s_failed=0; mi=commands;
                fork
                    begin stream_read(101,bounds[0]*2352,32'h24000000,2352); end
                    begin
                        repeat(400000) @(negedge clk);
                        if(u_done) fail("a dead file's read ended without a pick");
                        if(commands-mi<3) fail("a dead file's read was not asked again");
                        in_menu=1; repeat(4) @(negedge clk); in_menu=0;
                        repeat(100) @(negedge clk); slot_update=1;slot_update_id=101;slot_update_size=1234;
                        @(negedge clk); slot_update=0;
                    end
                join
                if(u_error==0) fail("a dead file's read ended without its error");
                tries=0; while(dut.upd_pending && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
                if(dut.upd_pending) fail("the pick behind a dead file's read was not taken");
                $display("stream: dead file asked %0d times, then the pick was taken",s_failed);
                if(errors==0) $display("PASS"); else $display("%0d errors",errors);
                $finish;
            end
            // Other slots pass through untouched.
            slot_of[50]=picked;
            stream_read(50,0,32'h24000000,4);
            if(u_error!=0) fail("passthrough read");
            if(size2!=0) begin
                // The menu's Disc 2: lookups wait while it loads, then every
                // disc slot shows it.
                @(negedge clk); disc_setting=menu2;
                @(negedge clk); if(table_grant) fail("menu Disc did not hold the lookups");
                tries=0; while(!table_grant && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
                if(!table_grant || !cue_mounted) begin fail("menu Disc did not load the second disc"); $finish; end
                $readmemh({base,"/table2.hex"},table_exp); $readmemh({base,"/image2.hex"},image); $readmemh({base,"/bounds2.hex"},bounds);
                check_disc(slot2,size2,nsectors2);
                $display("menu: Disc %0d after %0d commands (%0d opens)",menu2+1,commands,opens);
                if(mount_failed) fail("menu Disc loaded but reported as not loaded");
                if(cur_disc_o!==4'd15 && cur_disc_o!==menu2+1) fail("disc report after the menu's Disc is not that disc");
                // A Disc the game doesn't have keeps disc 2.
                @(negedge clk); disc_setting=3;
                @(negedge clk); if(table_grant) fail("absent Disc 4 did not hold the lookups");
                tries=0; while(!table_grant && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
                @(negedge clk); table_addr=2; @(negedge clk); table_addr=3; @(negedge clk); @(negedge clk);
                if(table_view!==size2) fail("absent Disc 4 changed the disc");
                if(!mount_failed || !cue_mounted) fail("absent Disc 4 not reported (mount_failed with the disc kept)");
                if(cur_disc_o!==4'd15 && cur_disc_o!==menu2+1) fail("disc report after the absent Disc 4 changed");
                // Disc 2 still reads after the failed open (its folder's "(Disc 2)" mark; audit-059 #14)
                $readmemh({base,"/table2.hex"},table_exp); $readmemh({base,"/image2.hex"},image); $readmemh({base,"/bounds2.hex"},bounds);
                check_disc(slot2,size2,nsectors2);
                // Back to disc 1.
                @(negedge clk); disc_setting=0;
                @(negedge clk); tries=0; while(!table_grant && tries<MOUNT_LIMIT) begin @(negedge clk); tries=tries+1; end
                $readmemh({base,"/table.hex"},table_exp); $readmemh({base,"/image.hex"},image); $readmemh({base,"/bounds.hex"},bounds);
                check_disc(101,expect_size,nsectors);
                if(mount_failed) fail("disc 1 loaded but still reported as not loaded");
                if(cur_disc_o!==4'd15 && cur_disc_o!==4'd1) fail("disc report after disc 1 is not 1");
            end
        end
        // Cheats (before the pick below, which drops the launched game's list).
        // +chtpath (CUE_CHEATS firmware, release062 area061_cheats.py): the codes are in PlayStation.bin
        // (docs/cheat-file-format.md), read at the first frame with the setting on and a game's boot name in RAM, while
        // the stream reads the disc; +nocht: no codes for this game. Then the boot name changes: the next game's codes.
        if($test$plusargs("chtpath")) begin
            // the first frame reads the settings file (none: one open that fails), the later ones nothing
            repeat(100000) @(negedge clk); vbl_tgl=!vbl_tgl; repeat(3000000) @(negedge clk);
            if(cue_mounted) check_disc(101,expect_size,nsectors);
`ifdef EXTRAS
            if($value$plusargs("extras=%h",extras_want)) begin
                if(extras_n!=1 || extras_got!==extras_want) begin $display("settings word %h, %0d writes, want %h",extras_got,extras_n,extras_want); fail("the settings file"); end
                else $display("cheats: settings word %h",extras_got);
            end else if(extras_n!=0) fail("a settings word without a file");
`endif
`ifdef BOOT_SUM
            if($test$plusargs("wake")) wake_checks;
            else if($test$plusargs("onecode")) one_code;
            else begin
            mram['h8020]=16'h0100; mi=commands;
            bios_clear; bios_name(NAME,99);
            for(mk=0;mk<3;mk=mk+1) begin repeat(100000) @(negedge clk); vbl_tgl=!vbl_tgl; end
            repeat(100000) @(negedge clk);
            if(cheat_accesses!=0 || name_reads!=0 || commands!=mi) fail("the cheat list was looked for with the setting off");
            bios_clear;   // a restart: no name, the BIOS runs
            cheats_on=1;
            for(mk=0;mk<2;mk=mk+1) begin @(negedge clk); vbl_tgl=!vbl_tgl; repeat(300000) @(negedge clk); end
            if(cheat_accesses!=0 || commands!=mi || name_reads!=0) fail("the cheat list was looked for before the game's name");
            if($test$plusargs("slowname")) begin   // a frame in the middle of the name: looked up, not found, looked up again
                bios_name(NAME,14); vbl_tgl=!vbl_tgl; repeat(3000000) @(negedge clk);
                if(cheat_accesses!=0) fail("cheats for half a name");
            end
            bios_name(NAME,99); ch_opens=opens;
            for(ch_frames=0;ch_frames<12 && cheat_accesses==0;ch_frames=ch_frames+1) begin
                @(negedge clk); vbl_tgl=!vbl_tgl;
                if(cue_mounted) check_disc(101,expect_size,nsectors);   // the disc's reads go in between
                repeat($test$plusargs("nocht") ? 300000 : 6000000) @(negedge clk);
            end
            for(mi=0;mi<2;mi=mi+1) begin vbl_tgl=!vbl_tgl; repeat(400000) @(negedge clk); end
            if($test$plusargs("nocht") ? cheat_accesses!=0 : cheat_accesses==0) fail("cheat accesses");
            if(name_reads!=0) fail("the name was read from the game's RAM");
            $readmemh({base,"/cheatcheck.hex"},cheatcheck);
            for(mi=0;mi<64 && cheatcheck[2*mi]!==32'hffffffff;mi=mi+1)
                if(mram[cheatcheck[2*mi]]!==cheatcheck[2*mi+1][15:0]) begin
                    $display("cheat RAM halfword %h: got %h want %h",cheatcheck[2*mi],mram[cheatcheck[2*mi]],cheatcheck[2*mi+1][15:0]); fail("cheat RAM"); end
            if(cue_mounted) check_disc(101,expect_size,nsectors);
`ifdef SAVE_HOLD
            save_hold=1; saving=1; repeat(20) @(negedge clk); mi=cheat_accesses;
            for(mk=0;mk<3;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(300000) @(negedge clk); end
            if(cheat_accesses!=mi) fail("a cheat access while a save held the drive");
            save_hold=0; saving=0;
`endif
            mi=commands; vbl_tgl=!vbl_tgl; repeat(400000) @(negedge clk);
            if(commands!=mi) fail("the cheat list was read again");
            if($test$plusargs("nocht") ? cheat_accesses+name_reads!=0 : name_reads!=(cheat_run ? 0 : 32)) fail("main RAM accesses after a save");
`ifdef SAVE_HOLD
            // A wake: the core starts again (no sum), the Memory restores the name with words; the drive is held meanwhile
            // (so it was assumed: the save routine does not hold it in a load. +cheatrun, cheats_wake: it does not here either).
            save_hold=!cheat_run; saving=1; bios_clear; restore_name(SAVED); vbl_tgl=!vbl_tgl; repeat(100000) @(negedge clk);
            name_reads=0; cheat_accesses=0; mram['h8000]=0; save_hold=0; saving=0;
            for(mk=0;mk<4;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(2000000) @(negedge clk); end
            if(name_reads!=($test$plusargs("nofile") ? 0 : 32)) begin $display("%0d name reads after a wake",name_reads); fail("the name after a wake"); end
            if($test$plusargs("nocht") ? cheat_accesses!=0 : mram['h8000]!==16'h1234) fail("the cheats after a wake");
`endif
            if(!$test$plusargs("nocht")) begin   // Enable Cheats off and on in a running game, also over a wake
                cheats_on=0; repeat(400000) @(negedge clk); mi=cheat_accesses; ch_cmds=commands; mram['h8000]=16'h5555;
                for(mk=0;mk<3;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(400000) @(negedge clk); end
                if(cheat_accesses!=mi || mram['h8000]!==16'h5555) fail("a cheat ran with Enable Cheats off");
                cheats_on=1; vbl_tgl=!vbl_tgl; repeat(400000) @(negedge clk);
                if(commands!=ch_cmds) fail("the cheat list was read for the switch");
                if(mram['h8000]!==16'h1234) fail("no cheats after Enable Cheats on");
`ifdef SAVE_HOLD
                cheats_on=0; save_hold=!cheat_run; saving=1; bios_clear; restore_name(SAVED); vbl_tgl=!vbl_tgl; repeat(100000) @(negedge clk);
                name_reads=0; mi=cheat_accesses; mram['h8000]=16'h5555; save_hold=0; saving=0;
                for(mk=0;mk<3;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(2000000) @(negedge clk); end
                if(cheat_accesses!=mi || name_reads!=0 || mram['h8000]!==16'h5555) fail("a cheat ran after a wake with Enable Cheats off");
                cheats_on=1; for(mk=0;mk<3;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(2000000) @(negedge clk); end
                if(mram['h8000]!==16'h1234) fail("no cheats after a wake and Enable Cheats on");
`endif
                $display("cheats: switched off and on");
            end
            if(!$test$plusargs("nocht")) begin   // another game started: its codes (80010070 4444), no more of the old ones
                bios_clear; bios_name(NEXT,99); mram['h8000]=0;
                for(mk=0;mk<3;mk=mk+1) begin vbl_tgl=!vbl_tgl; repeat(2000000) @(negedge clk); end
                if($test$plusargs("byname")) begin   // the list is for the started file's name, whatever the disc's code
                    if(mram['h8038]===16'h4444 || mram['h8000]!==16'h1234) fail("the codes of the file's name after another disc code");
                end else if(mram['h8038]!==16'h4444 || mram['h8000]!==0) fail("the next game's codes");
            end
            end
`else
            fail("+chtpath needs psx_cue_mount's boot_sum");
`endif
            $display("cheats: %0d main RAM accesses, list after %0d frames, %0d opens",cheat_accesses,ch_frames,opens-ch_opens);
        end else if($test$plusargs("cheats")) begin
            // initial RAM: a halfword incremented per frame, a byte compared
            mram['h8020]=16'h0100;
            repeat(2000000) @(negedge clk);   // the list is read after the mount
            for(mi=0;mi<2;mi=mi+1) begin repeat(300000) @(negedge clk); vbl_tgl=!vbl_tgl; end
            repeat(300000) @(negedge clk);
            if(cheat_accesses!=0) fail("cheats applied with the setting off");
            cheats_on=1;
            for(mi=0;mi<3;mi=mi+1) begin repeat(300000) @(negedge clk); vbl_tgl=!vbl_tgl; end
            repeat(300000) @(negedge clk);
            if(!$value$plusargs("cheatcheck=%s",pname)) $fatal(1,"no +cheatcheck");
            $readmemh({base,"/cheatcheck.hex"},cheatcheck);
            for(mi=0;mi<64 && cheatcheck[2*mi]!==32'hffffffff;mi=mi+1)
                if(mram[cheatcheck[2*mi]]!==cheatcheck[2*mi+1][15:0]) begin
                    $display("cheat RAM halfword %h: got %h want %h",cheatcheck[2*mi],mram[cheatcheck[2*mi]],cheatcheck[2*mi+1][15:0]); fail("cheat RAM"); end
            $display("cheats: %0d main RAM accesses",cheat_accesses);
        end
        // Firmware echoes with the menu closed: a mounted cue stays mounted.
        if(!expect_fail && !expect_bin && !expect_json) begin
            got_update=0;
            repeat(300) @(negedge clk);
            @(negedge clk); slot_update=1;slot_update_id=103;slot_update_size=1234;
            @(negedge clk); slot_update_id=101;
            @(negedge clk); slot_update=0;
            repeat(2000) @(negedge clk);
            if(got_update || !cue_mounted || dut.upd_pending) fail("echo update remounted the disc");
            // After the menu was open, the same update is a pick.
            @(negedge clk); in_menu=1;
            repeat(4) @(negedge clk); in_menu=0;
            repeat(100) @(negedge clk); slot_update=1;slot_update_id=101;slot_update_size=1234;
            @(negedge clk); slot_update=0;
            if(!dut.upd_pending) fail("a pick after the menu was ignored");
        end
        if(sdrop!=0) begin
            $display("stream: read %0d not answered, aborted %0d", sdrop, aborted);
            if(!s_dropped || !aborted) fail("bench: the dropped command was not given up");
        end
        if(sstale!=0) begin
            $display("stream: stale handles at read %0d, %0d reads failed, %0d reopens", sstale, s_stale_fail, s_reopened);
            if(s_stale_fail==0 || s_reopened==0) fail("bench: the stale handle was not used");
        end
        if(serr!=0 || sopen!=0 || sstall!=0) begin
            $display("stream: %0d of %0d read errors, %0d of %0d open errors, stalled %0d, shortest pause before the next command %0d clocks",
                     s_failed,serr,s_open_failed,sopen,s_stalled,s_gap/10);
            if(s_failed!=serr || s_open_failed!=sopen || (sstall!=0 && !s_stalled)) fail("bench: a planned stream fault was not used");
            if((serr!=0 || sopen!=0) && s_gap/10<spause) fail("no pause before a stream read was asked again");
        end
        $display("stack: lowest store %h",min_store);
        if(min_store<(CH ? 'h3E80 : 'h3E90)) fail("firmware stack too near 0x3E50");   // CHEATS: build_cue_fw.py works out its longest chain, 384 bytes
        if(errors==0) $display("PASS"); else $display("%0d errors",errors);
        $finish;
    end
endmodule

`ifdef CUE_HOLD_CELL
// The frozen project uses a vendor identity LUT for hold closure.
module psx_hold_cell(input wire i, output wire o);
    assign o = i;
endmodule
`endif
