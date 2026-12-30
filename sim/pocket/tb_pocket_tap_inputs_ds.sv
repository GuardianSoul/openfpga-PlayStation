// SPDX-License-Identifier: MIT
`timescale 1ns/1ps
module tb_pocket_tap_inputs_ds;
    reg host=0, cpu=0, rst_n=0, wr=0;
    reg [31:0] addr=0, data=0, k2=0, k3=0, k4=0, j2=0, j3=0, j4=0;
    wire dual, p2, dst2;
    wire [100:0] packet, dst;
    wire [31:0] dstjoy;
    localparam [31:0] CENTER=32'h80808080;
    always #6.75 host=~host;
    always #14.76 cpu=~cpu;
    psx_pocket_tap_inputs_ds apf(host,wr,addr,data,k2,k3,k4,j3,j4,dual,p2,packet);
    psx_pocket_analog #(.PASS_CONFIG(1),.CONFIG_W(101),.CONFIG_RESET(101'b0))
        bridge(cpu,rst_n,host,p2,k2[31:28],j2,packet,dst2,dstjoy,dst);

    reg observe;
    reg [133:0] held;
    integer checks=0, transfers=0, i, lane;
    always @(posedge cpu) begin
        observe=rst_n && bridge.req_s[1]!=bridge.ack;
        held=bridge.hold;
        #0.01;
        if (observe) begin
            if ({dst,dst2,dstjoy} !== held) $fatal(1,"torn DS held packet");
            transfers=transfers+1;
        end
    end
    task set_mode(input [31:0] where, input [31:0] request);
        begin
            @(negedge host); wr=1; addr=where; data=request;
            @(negedge host); wr=0; addr=0; data=0;
        end
    endtask
    task check_packet(input [2:0] route, input ds, input attached,
                      input [16:0] a, input [16:0] b, input [31:0] ja, input [31:0] jb);
        reg [100:0] expected;
        begin
            #1; expected={jb,ja,route,b,a};
            if ({packet,dual,p2} !== {expected,ds,attached})
                $fatal(1,"Host key/axis/route error %h %b %b expected %h %b %b",packet,dual,p2,expected,ds,attached);
            repeat(14) @(negedge cpu);
            if ({dst,dst2} !== {expected,attached}) $fatal(1,"CPU key/axis/route error %h",dst);
            checks=checks+1;
        end
    endtask

    initial begin
        repeat(4) @(negedge cpu); rst_n=1;
        check_packet(0,0,0,0,0,CENTER,CENTER);
        k2=32'h40001234; k3=32'h30000020; k4=32'h30008002;
        j3=32'h113340c0; j4=32'h5577c040;
        for (lane=0;lane<4;lane=lane+1) begin
            set_mode(32'h50000040,1<<(8*lane)); check_packet(0,1,1,17'h10029,17'h18006,j3,j4);
            set_mode(32'h50000040,2<<(8*lane)); check_packet(1,0,0,17'h10029,17'h18006,j3,j4);
            set_mode(32'h50000040,3<<(8*lane)); check_packet(5,1,0,17'h10020,17'h18002,j3,j4);
            set_mode(32'h50000050,0);           check_packet(5,1,0,17'h10020,17'h18002,j3,j4);
            set_mode(32'h50000040,4<<(8*lane)); check_packet(2,0,0,17'h10029,17'h18006,j3,j4);
            set_mode(32'h50000040,5<<(8*lane)); check_packet(6,1,0,17'h10020,17'h18002,j3,j4);
            set_mode(32'h50000040,0);           check_packet(0,0,1,17'h10029,17'h18006,j3,j4);
        end
        set_mode(32'h50000040,3);
        k2=32'h3000aa55; j2=32'h9abcdef0; j3=32'h21436587; j4=32'ha9cbed0f;
        check_packet(5,1,1,17'h10020,17'h18002,j3,j4);
        if (dstjoy!==j2) $fatal(1,"bad P2 sticks");
        for (i=0;i<16;i=i+1) begin
            k2={i[3:0],28'b0}; k3=k2; k4=k2;
            check_packet(5,1,(i==2||i==3),{(i==2||i==3),16'd0},{(i==2||i==3),16'd0},
                         (i==2||i==3)?j3:CENTER,(i==2||i==3)?j4:CENTER);
        end
        k2=32'h30000000; k3=32'h2000c30a; k4=32'h30001234;
        j3=32'd0; j4=32'hffffffff; check_packet(5,1,1,17'h1c30a,17'h11234,CENTER,CENTER);
        j3=32'hffffffff; j4=32'd0; check_packet(5,1,1,17'h1c30a,17'h11234,CENTER,CENTER);

        // Check that same-host-cycle keys and all 12 stick bytes remain paired.
        for (i=0;i<2500;i=i+1) begin
            @(negedge host);
            k3={16'h2000,i[15:0]}; k4={16'h3000,~i[15:0]};
            j3={16'hff36,i[15:0]}; j4=~j3; j2={i[15:0],16'hef42};
            if (i>60 && (dst[15:0]!==~dst[32:17] || dst[36:34]!==5 ||
                dst[68:37]!==~dst[100:69] || dst[52:37]!==dst[15:0] ||
                dstjoy[31:16]!==dst[15:0] || !dst[16] || !dst[33]))
                $fatal(1,"packet alignment");
        end
        @(negedge cpu); rst_n=0;
        repeat(5) @(negedge cpu);
        if ({dst,dst2}!==102'd0 || dstjoy!==CENTER) $fatal(1,"reset");
        rst_n=1; check_packet(5,1,1,{1'b1,k3[15:0]},{1'b1,k4[15:0]},j3,j4);
        if (transfers < 100) $fatal(1,"handshake stalled");
        $display("PASS APF analog tap inputs, %0d checks, %0d CDC transfers",checks,transfers);
        $finish;
    end
endmodule
