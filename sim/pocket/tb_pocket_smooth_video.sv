// SPDX-License-Identifier: MIT
// Check both line banks, including packed deinterlacing, against the stock
// scaler. A second stock instance receives an independent reference blend.
`timescale 1ns/1ps
module tb_pocket_smooth_video;
    reg clk=0, ce=0, hsync=0, hblank=1, vblank=1, dispblank=1, blank=0;
    reg [23:0] rgb_in=0, expected=0;
    reg [17:0] packed_data=0;
    reg eligible=0, enabled=0;
    always #1 clk=~clk;
    wire [23:0] raw, mixed, reference;
    wire [3:0] a, b, c;
`define CONFIG #(.INTERLACE_FEATURE(1),.PAL288(1),.BOB480(1),.BOB_SET(1),.BOB_SMOOTH(2),.DEINT(1),.LOG(1))
`define COMMON .clk(clk),.ce(ce),.hsync(hsync),.vsync(1'b0),.hblank(hblank),.vblank(vblank),.dispblank(dispblank), \
    .interlace(1'b0),.blank(blank),.weave(1'b1),.field_swap(1'b0),.stretch(1'b0),.wide(1'b0),.hide_overscan(1'b0), \
    .dock_mode(2'b0),.wide_even(1'b0),.fill_phase(1'b0),.pal_in(1'b0),.bob_en(1'b0),.bob_only(1'b0),.dpx_in(packed_data)
    psx_apf_video_stock `CONFIG stock(`COMMON, .rgb_in(rgb_in),
        .hs(a[0]),.vs(a[1]),.de(a[2]),.skip(a[3]),.rgb(raw));
    psx_apf_video_stock `CONFIG filtered(`COMMON, .rgb_in(expected),
        .hs(b[0]),.vs(b[1]),.de(b[2]),.skip(b[3]),.rgb(reference));
    psx_apf_video_wide `CONFIG dut(`COMMON, .rgb_in(rgb_in),.rgb555(eligible),.smooth_frame(enabled),
        .hs(c[0]),.vs(c[1]),.de(c[2]),.skip(c[3]),.rgb(mixed));
`undef CONFIG
`undef COMMON

    integer pixels=0, changes=0, checks=0;
    always @(posedge clk) begin
        checks=checks+1;
        if (a!==c || b!==c || mixed!==reference || stock.hash!==dut.hash ||
            stock.wx!==dut.wx || stock.wb!==dut.wb || stock.pic_n!==dut.pic_n)
            $fatal(1,"scaler mismatch at cycle %0d, got %h expected %h",checks,mixed,reference);
        if (a[2]) begin
            pixels=pixels+1;
            if ((^mixed)===1'bx) $fatal(1,"unknown output");
            if (raw!==mixed) changes=changes+1;
        end else if (raw!==mixed) $fatal(1,"non-display data changed");
    end
    integer widths[0:4], intervals[0:4], w, dt, mode, block, x, line, pos;
    integer tally;
    initial begin
        widths[0]=256; widths[1]=320; widths[2]=368; widths[3]=512; widths[4]=640;
        intervals[0]=10; intervals[1]=8; intervals[2]=7; intervals[3]=5; intervals[4]=4;
        for (mode=0;mode<5;mode=mode+1) begin
            w=widths[mode]; dt=intervals[mode];
            for (block=0;block<4;block=block+1) begin
                tally=changes;
                // Off, enabled 15-bit, 24-bit/overlay, packed 480i. Leave two lines to drain.
                for (line=0;line<8;line=line+1) for (x=0;x<3413;x=x+1) begin
                    @(negedge clk);
                    ce=x%dt==0; enabled=block!=0; eligible=block<2;
                    hsync=x>=3100 && x<3350; vblank=line>=6;
                    hblank=!(x>=280 && x<280+w*dt);
                    pos=(x-280)/dt;
                    dispblank=hblank || vblank || (pos>=100 && pos<104);
                    packed_data=(block==3) ? {2'b01,line[0],pos[9:0],5'b11011} : 0;
                    rgb_in=pos[0]^line[0] ? 24'h848484 : 24'h7b7b7b;
                    if (pos>=150 && pos<157) rgb_in=24'h0000ff;
                    expected=rgb_in;
                    if (block==1 && pos>0 && (pos<100 || pos>104) && (pos<150 || pos>157))
                        expected=24'h808080;
                end
                if (block==1 && changes-tally<3000) $fatal(1,"no smoothing at width %0d",w);
                if (block!=1 && changes!=tally) $fatal(1,"bypass changed at width %0d, block %0d",w,block);
            end
        end
        if (pixels!=5*4*6*640) $fatal(1,"display count %0d",pixels);
        $display("PASS scaler, %0d cycles, %0d output pixels, %0d smoothed, 5 widths",checks,pixels,changes);
        $finish;
    end
endmodule
