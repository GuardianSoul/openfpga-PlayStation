// SPDX-License-Identifier: MIT
`timescale 1ns/1ps
module tb_pocket_tap_inputs;
    reg host=0, cpu=0, rst_n=0, wr=0;
    reg [31:0] addr=0, data=0, k2=0, k3=0, k4=0, j2=0, j3=0, j4=0;
    wire dual, p2, dst2;
    wire [35:0] packet, dst;
    wire [31:0] dstjoy;
    // Deliberately different clock periods. Never change inputs at a
    // sampling edge in the host domain.
    always #6.75 host=~host;
    always #14.76 cpu=~cpu;
    psx_pocket_tap_inputs apf(host,wr,addr,data,k2,k3,k4,j3,j4,dual,p2,packet);
    psx_pocket_analog #(.PASS_CONFIG(1),.CONFIG_W(36),.CONFIG_RESET(36'b0))
        bridge(cpu,rst_n,host,p2,k2[31:28],j2,packet,dst2,dstjoy,dst);
    integer checks=0, transfers=0;
    reg [68:0] sampled;
    reg remembered;
    always @(posedge cpu) begin
        remembered = rst_n && bridge.req_s[1] != bridge.ack;
        sampled = bridge.hold;
        #0.01;
        if (remembered) begin
            if ({dst,dst2,dstjoy} !== sampled) $fatal(1,"torn APF packet");
            transfers=transfers+1;
        end
    end
    task write_setting(input [31:0] where, input [31:0] value);
        begin
            @(negedge host); wr=1; addr=where; data=value;
            @(negedge host); wr=0; addr=0; data=0;
        end
    endtask
    task confirm(input [1:0] mode, input ds, input present, input [16:0] a, input [16:0] b);
        begin
            #1;
            if ({packet,dual,p2} !== {mode,b,a,ds,present}) $fatal(1,"APF %h DS %d P2 %d",packet,dual,p2);
            repeat(14) @(negedge cpu);
            if ({dst,dst2} !== {mode,b,a,present}) $fatal(1,"CDC %h P2 %d",dst,dst2);
            checks=checks+1;
        end
    endtask
    integer lane, i;
    initial begin
        repeat(4) @(negedge cpu); rst_n=1;
        confirm(0,0,0,0,0);
        k2=32'h40001234; k3=32'h2000a5c0; k4=32'h30001230;
        for (lane=0;lane<4;lane=lane+1) begin
            write_setting(32'h50000040,1<<(8*lane)); confirm(0,1,1,17'h1a5c0,17'h11230);
            write_setting(32'h50000050,3<<(8*lane)); confirm(0,1,1,17'h1a5c0,17'h11230);
            write_setting(32'h50000040,2<<(8*lane)); confirm(1,0,0,17'h1a5c0,17'h11230);
            write_setting(32'h50000040,4<<(8*lane)); confirm(2,0,0,17'h1a5c0,17'h11230);
            write_setting(32'h50000040,0); confirm(0,0,1,17'h1a5c0,17'h11230);
        end
        write_setting(32'h50000040,2);
        k2=32'h30001234; j2=32'h8040c080;
        k3=32'h30000020; k4=32'h30008002;
        j3=32'h808040c0; j4=32'h8080c040; confirm(1,0,1,17'h10029,17'h18006);
        if (dstjoy !== j2) $fatal(1,"lost P2 sticks");
        j3=32'h808041bf; j4=32'h8080bf41; confirm(1,0,1,17'h10020,17'h18002);
        j3=0; j4=32'hffffffff; confirm(1,0,1,17'h10020,17'h18002);
        k3=32'h20004001; j3=32'h8080c0c0; k4=32'h10000000; confirm(1,0,1,17'h14001,0);
        for (i=0;i<16;i=i+1) begin
            k2={i[3:0],28'b0}; k3=k2; k4=k2; j3=0; j4=0;
            confirm(1,0,(i==2||i==3),{(i==2||i==3),16'd0},{(i==2||i==3),16'd0});
        end
        // Every following accepted pair must contain mutual complements.
        k2=32'h20000000;
        for (i=0;i<2500;i=i+1) begin
            @(negedge host);
            k3={16'h2000,i[15:0]}; k4={16'h2000,~i[15:0]};
            if (i>50 && (dst[15:0] !== ~dst[32:17] || !dst[16] || !dst[33]))
                $fatal(1,"cross-player skew");
        end
        @(negedge cpu); rst_n=0;
        repeat(5) @(negedge cpu);
        if ({dst,dst2} !== 37'd0 || dstjoy !== 32'h80808080) $fatal(1,"reset");
        rst_n=1;
        confirm(1,0,1,{1'b1,k3[15:0]},{1'b1,k4[15:0]});
        if (transfers<100) $fatal(1,"handshake stopped");
        $display("PASS APF tap inputs, %0d checks, %0d CDC transfers",checks,transfers);
        $finish;
    end
endmodule
