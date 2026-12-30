// SPDX-License-Identifier: MIT
`timescale 1ns/1ps
module tb_pocket_smooth;
    reg clk=0, ce=1, active=1, enabled=1, rgb555=1;
    reg [23:0] pixel=0;
    wire [23:0] out;
    always #5 clk=~clk;
    psx_pocket_smooth dut(clk,ce,active,enabled,rgb555,pixel,out);
    integer samples=0, changed=0, errors=0;
    function automatic [7:0] expand(input [4:0] a);
        expand = {a,a[4:2]};
    endfunction
    function automatic [23:0] colour(input [4:0] r,g,b);
        colour={expand(r),expand(g),expand(b)};
    endfunction
    function automatic [23:0] reference_mix(input [23:0] a,b);
        integer i, x, y, delta;
        reg ok;
        begin
            ok=1;
            for (i=0;i<24;i=i+8) begin
                x=a[i+:8]; y=b[i+:8];
                delta=(x>>3)-(y>>3);
                if (delta < -1 || delta > 1) ok=0;
                reference_mix[i+:8]=(x+y+1)/2;
            end
            if (!ok) reference_mix=a;
        end
    endfunction
    reg [23:0] last, answer;
    reg valid=0;
    task send(input [23:0] p);
        begin
            @(negedge clk); pixel=p;
            answer=(enabled && active && valid && rgb555) ? reference_mix(p,last) : p;
            #1;
            if (ce && out !== answer) begin
                if (errors<8) $display("FAIL was %h gave %h want %h prev %h",p,out,answer,last);
                errors=errors+1;
            end
            if (ce && active && out!==pixel) changed=changed+1;
            if (!enabled || !active) valid=0;
            else if (ce) begin last=p; valid=rgb555; end
            samples=samples+1;
            @(posedge clk); #1;
        end
    endtask
    integer i,j,k;
    initial begin
        active=0; send(0); active=1;
        // A one-step checkerboard must collapse to a uniform grey except at the line boundary.
        for(i=0;i<320;i=i+1) begin
            send(i[0] ? colour(16,16,16) : colour(15,15,15));
            if (i && answer!==24'h808080) $fatal(1,"checkerboard still visible");
        end
        if (changed!=319) $fatal(1,"checkerboard");
        for(k=0;k<3;k=k+1) for(i=0;i<32;i=i+1) for(j=0;j<32;j=j+1) begin
            send(colour(i,i,i));
            case(k)
                0: send(colour(j,i,i));
                1: send(colour(i,j,i));
                2: send(colour(i,i,j));
            endcase
        end
        for (i=0;i<512;i=i+1) begin
            enabled=0; send($random); enabled=1;
            send(colour(7,16,19)); ce=0; send($random); ce=1; send(colour(6,17,18));
            rgb555=0; send($random); send(colour(6,17,18));
            rgb555=1; send(colour(7,16,19));
            ce=0; active=0; send($random); ce=1; active=1; send(colour(6,17,18));
        end
        if (errors) $fatal(1,"%0d smoother mismatches",errors);
        $display("PASS smooth, %0d samples, %0d changed, alternating 123/132 -> 128",samples,changed);
        $finish;
    end
endmodule
