// SPDX-License-Identifier: MIT
// The status and slot transactions never use data-table contents.
module mf_datatable(input [9:0] address_a,address_b,input clock_a,clock_b,
    input [31:0] data_a,data_b,input wren_a,wren_b,output wire [31:0] q_a,q_b);
    assign q_a=0;
    assign q_b=0;
endmodule
module psx_dsp_count #(parameter W=20)(input clk,ena,load,input [W-1:0] step,
        output reg [W-1:0] value=0);
    always @(posedge clk) if(ena) value<=(load?'0:value)+step;
endmodule
// Behavioral FIFO contract used for the loader test only. Quartus builds use
// Intel scfifo. This does not claim to validate vendor CDC or physical I/O.
module scfifo #(parameter lpm_width=49,lpm_numwords=256,lpm_widthu=8,
    lpm_showahead="ON",use_eab="ON",add_ram_output_register="OFF",
    overflow_checking="ON",underflow_checking="ON") (
    input clock,sclr, input [lpm_width-1:0] data, input wrreq,rdreq,
    output [lpm_width-1:0] q, output empty,full);
    reg [lpm_width-1:0] ram[0:lpm_numwords-1];
    integer head=0,tail=0,count=0;
    assign q=ram[head],empty=count==0,full=count==lpm_numwords;
    always @(posedge clock) if(sclr) begin head<=0;tail<=0;count<=0;end
    else begin
        if(wrreq) begin
            if(full) $fatal(1,"FIFO overflow");
            ram[tail]<=data;tail<=(tail+1)%lpm_numwords;
        end
        if(rdreq) begin
            if(empty) $fatal(1,"FIFO underflow");
            head<=(head+1)%lpm_numwords;
        end
        count<=count+wrreq-rdreq;
    end
endmodule
