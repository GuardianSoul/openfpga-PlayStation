// SPDX-License-Identifier: MIT
// Test only the APF command, loader and reset handshake through word 1.
`timescale 1fs/1fs
module apf_start #(
  parameter bit EXPECT_FAIL=0, EARLY_STATUS=0
)(input wire clk, clk1x, ready, reset,
  input integer sample,
  output bit done=0);
    wire [15:0] id;
    wire [31:0] size;
    reg [31:0] a=0,w=0;
    reg wr=0,rd=0;
    wire [31:0] r;
    wire req,ack,ok,complete,reset_n,passed,failed,toggle,received;
    wire [17:0] words;
    core_bridge_cmd cmd(
        .clk(clk),.reset_n(reset_n),.bridge_endian_little(1'b1),
        .bridge_addr(a),.bridge_wr(wr),.bridge_rd(rd),.bridge_wr_data(w),.bridge_rd_data(r),
        .status_boot_done(ready),.status_setup_done(passed),.status_running(reset_n && passed),
        .dataslot_requestwrite(req),.dataslot_requestwrite_id(id),.dataslot_requestwrite_size(size),
        .dataslot_requestwrite_ack(ack),.dataslot_requestwrite_ok(ok),.dataslot_allcomplete(complete),
        .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_abort(1'b0),
        .target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
        .datatable_addr(10'd3),.datatable_wren(1'b1),.datatable_data(32'd131072));
    psx_bios_loader #(.BIOS_SLOT_ID(16'h20),.BIOS_SLOT_MASK(16'hfff0)) writer(
        .clk(clk),.reset(reset),.memory_ready(ready),.slot_request(req),
        .slot_id(id),.slot_size(size),.slot_ack(ack),.slot_ok(ok),.allcomplete(complete),
        .bridge_wr(wr),.bridge_addr(a),.bridge_data(w),.freeze_toggle(toggle),
        .freeze_ack(received),.req_ready(1'b0),.rsp_valid(1'b0),.rsp_error(1'b0),
        .received_words(words),.ready(passed),.failed(failed));
    psx_boot_gate gate(.host_clk(clk),.cpu_clk(clk1x),.reset_async(reset),
        .cpu_locked(!reset),.host_run(reset_n),.bios_ready(1'b0),.freeze_toggle(toggle),.freeze_ack(received));
    // Uninitialized control registers power up at zero on the target.
    initial begin cmd.hstate=0;cmd.tstate=0;cmd.host_cmd_start=0;end
    function automatic [31:0] swap(input [31:0] x);
        return {x[7:0],x[15:8],x[23:16],x[31:24]};
    endfunction
    integer ticks=0;
    always @(posedge clk) ticks<=ticks+1;
    task automatic write(input [31:0] adr,x);
        a=adr;w=swap(x);wr=1;
        @(negedge clk);wr=0;
        repeat(87) @(negedge clk);
    endtask
    task automatic command(input [15:0] op,want);
        reg [31:0] response;
        write(32'hf8000000,{16'h434d,op});
        rd=1;repeat(4) @(negedge clk);
        rd=0;response=swap(r);
        while(response[31:16]===16'h4255 || response[31:16]===16'h434d) begin
            repeat(84) @(negedge clk);
            rd=1;repeat(4) @(negedge clk);rd=0;response=swap(r);
        end
        if(response!=={16'h4f4b,want})
           $fatal(1,"expect_fail=%b op=%04x reply=%x want=%x tick=%0d",EXPECT_FAIL,op,response,want,ticks);
        if(ticks>3000) $display("expect_fail=%b tick=%0d APF %04x -> %04x",EXPECT_FAIL,ticks,op,want);
        repeat(84) @(negedge clk);
    endtask
    initial begin
        repeat(3000) @(negedge clk);
        command(16'h10,0);
        command(0,1);
        while(ticks!=sample) @(negedge clk);
        command(0,EARLY_STATUS ? 2 : 1);
        if(!EARLY_STATUS) begin
            repeat(100000) @(negedge clk);
            command(0,2);
        end
        write(32'hf8000020,32'h20);
        write(32'hf8000024,524288);
        command(16'h82,0);
        write(0,32'h55aacc33);
        $display("RESULT expect_fail=%b tick=%0d received=%0d failed=%b",EXPECT_FAIL,ticks,words,failed);
        if(failed!==EXPECT_FAIL || words!==(EXPECT_FAIL ? 18'd0 : 18'd1)) $fatal(1,"Unexpected result");
        done=1;
    end
endmodule

// Advance at exact rational rates. Carry the sub-femtosecond remainder
// to keep accumulated timing error below 1 fs over the entire run.
module oscillator #(parameter integer HZ=74250000, OFFSET=0)(output reg q=0);
    localparam integer DEN=2*HZ;
    localparam integer BASE=64'd1000000000000000 / DEN;
    localparam integer REM=64'd1000000000000000 % DEN;
    integer fraction=0;
    initial begin
        #(5000000+OFFSET);
        forever begin
            q=~q;
            fraction=fraction+REM;
            if(fraction>=DEN) begin fraction=fraction-DEN; #(BASE+1); end
            else #(BASE);
        end
    end
endmodule

module tb;
    wire clk,clk1x,clk3x;
    reg reset=1;
    wire cpu_locked=1;
    integer src_ticks=0;
    `include "skew.svh"
    oscillator #(.OFFSET(PHASE)) host(clk);
    oscillator #(.HZ(101606400)) ram(clk3x);
    oscillator #(.HZ(33868800)) cpu(clk1x);
    initial begin repeat(64) @(negedge clk);reset=0;end
    always @(posedge clk3x) src_ticks<=src_ticks+1;
    old_counter old(.clk3x(clk3x),.cpu_locked(cpu_locked));
    new_counter fix(.clk3x(clk3x),.cpu_locked(cpu_locked));
    wire old_ready=SKEW ? (skewed==19'h74c58) : old.native_init_done;
    wire new_ready=fix.native_init_done;
    reg [1:0] old74=0,new74=0;
    integer premature=0,correct=0;
    always @(negedge clk3x) begin
        if(old.native_init_count!==fix.native_init_count[18:0] ||
           old.native_init_done!==fix.native_init_done ||
           fix.native_init_done!==(src_ticks>=262144)) $fatal(1,"Bad counter cycle %0d",src_ticks);
        if(src_ticks==262144) correct++;
    end
    always @(posedge clk) begin
        old74<={old74[0],old_ready};
        new74<={new74[0],new_ready};
        if(src_ticks<262144 && old74[1]) begin
            premature++;
            $display("EARLY tick=%0d",src_ticks);
        end
        if(src_ticks<262144 && new74[1]) $fatal(1,"Premature registered ready");
    end
    wire a,b;
    apf_start #(.EXPECT_FAIL(EARLY==2),.EARLY_STATUS(EARLY>0)) pre(clk,clk1x,old74[1],reset,SAMPLE,a);
    apf_start post(clk,clk1x,new74[1],reset,SAMPLE,b);
    initial begin
        wait(a && b);
        if(premature!=EARLY || correct!=1) $fatal(1,"Unexpected pulse count");
        $display("PASS early=%0d all 262144 clocks equivalent on source clock",premature);
        $finish;
    end
    initial begin repeat(325000) @(posedge clk);$fatal(1,"Timeout");end
endmodule
