// SPDX-License-Identifier: GPL-2.0-only
// Production projection FIFO + extracted encoder and enabled read register.
`timescale 1ns/1ps
`default_nettype none
module source_test;
    reg clk2x=0, ce=1, reset=1, busy=0, gte_readEna=1;
    reg push_z=0, push_x=0, push_y=0, clipped=0, cpu_write=0;
    reg [5:0] rd_addr=14, wr_addr=14;
    reg [3:0] fraction;
    reg [15:0] h=1, z;
    reg [31:0] asynchronous_read=0, gte_readData;
    wire [24:0] vertex_meta;
    psx_projected_fifo project(.clk(clk2x), .meta(vertex_meta), .*);
    `include "source.inc"

    task automatic tick;
        begin
            #1; clk2x=1; #1; clk2x=0; #1;
        end
    endtask

    // Independent integer reference for the 10-bit nearest-octave code.
    // Bins 1022 and 1023 merge. Skip 1022 to reserve encoded zero.
    function automatic [9:0] code(input integer v);
        integer e, n;
        begin
            if (v<256) code=0;
            else begin
                e=0;
                while (v >= (512<<e)) e=e+1;
                n=(v>>(e+1)) + 128*(e-1);
                if (n>=1022) n=1023; else if(n!=1021) n=n+((v>>e)&1);
                code=n^1022;
            end
        end
    endfunction
    integer checks=0;
    task automatic check(input [15:0] want);
        begin
            tick();
            if (gte_depth !== want || gte_readData!==asynchronous_read)
                $fatal(1,"source mismatch got %h want %h @Z=%h",gte_depth,want,z);
            checks=checks+1;
        end
    endtask

    task automatic vertex(input [15:0] depth,input [3:0] x,y,input [1:0] clipxy);
        begin
            z=depth; push_z=1; tick(); push_z=0;
            push_x=1; fraction=x; clipped=clipxy[1]; tick(); push_x=0;
            push_y=1; fraction=y; clipped=clipxy[0]; tick(); push_y=0; clipped=0;
            asynchronous_read=asynchronous_read+1;
            check(clipxy || depth<256 || h>=2*depth ? 16'd0 : {x[3:1],y[3:1],code(depth)});
        end
    endtask

    integer i;
    initial begin
        tick(); reset=0; check(0);
        // Exercise both nonzero phase bits for every rejected low depth.
        for(i=0;i<65536;i=i+1) vertex(i,i<256 ? 15 : i>>1,i<256 ? 15 : i>>2,0);
        for(i=0;i<256;i=i+1) vertex(4444,i>>4,i,0);
        vertex(1024,15,8,1); vertex(1024,15,8,2);
        h=2048; vertex(1024,15,8,0); h=2047;
        vertex(1024,15,8,0); vertex(1024,8,7,0); vertex(1024,7,8,0);
        rd_addr=12; check({6'b111100,code(1024)});
        rd_addr=13; check({6'b100011,code(1024)});
        rd_addr=14; ce=0; check({6'b100011,code(1024)});
        ce=1; gte_readEna=0; check({6'b100011,code(1024)});
        gte_readEna=1; check({6'b011100,code(1024)});
        busy=1; check(0); busy=0; rd_addr=11; check(0);
        rd_addr=15; check({6'b011100,code(1024)});
        cpu_write=1; check({6'b011100,code(1024)}); cpu_write=0; check(0);
        rd_addr=13; check({6'b100011,code(1024)});
        reset=1; tick(); if (gte_depth!==0) $fatal(1,"reset");
        $display("PASS source all_Z=65536 fixed_Z_fraction_pairs=256 checks=%0d",checks);
        $finish;
    end
endmodule
