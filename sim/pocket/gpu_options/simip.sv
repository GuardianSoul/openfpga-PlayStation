// SPDX-License-Identifier: GPL-2.0-only
// Simulation-only implementations of the selected device RAM and DSP modes.
module psx_gpu_poly_dsp(input clk,enable,load,subtract,input [19:0] operand,output reg [19:0] value=0);
 always @(posedge clk) if (enable) value <= (load?20'b0:value)+(subtract?-operand:operand);
endmodule
module pocket_dpram_sdp #(parameter addr_width=8,data_width=8,narrow_bits=0)(
 input clock_a,clken_a,input [addr_width-1:0] address_a,input [data_width-1:0] data_a,input wren_a,output [data_width-1:0] q_a,
 input clock_b,clken_b,input [addr_width+narrow_bits-1:0] address_b,input [(data_width>>narrow_bits)-1:0] data_b,
 input wren_b,output [(data_width>>narrow_bits)-1:0] q_b);
 dpram_dif #(.addr_width_a(addr_width),.addr_width_b(addr_width+narrow_bits),
   .data_width_a(data_width),.data_width_b(data_width>>narrow_bits)) model(.*);
endmodule
module altsyncram #(
 parameter string address_reg_b="",clock_enable_input_a="",clock_enable_input_b="",clock_enable_output_a="",clock_enable_output_b="",
 indata_reg_b="",intended_device_family="",lpm_type="",operation_mode="",ram_block_type="",outdata_aclr_a="",outdata_aclr_b="",
 outdata_reg_a="",outdata_reg_b="",power_up_uninitialized="",read_during_write_mode_port_a="",read_during_write_mode_port_b="",
 read_during_write_mode_mixed_ports="",wrcontrol_wraddress_reg_b="",init_file="",rdcontrol_reg_b="",
 parameter integer numwords_a=1,numwords_b=1,widthad_a=1,widthad_b=1,width_a=1,width_b=1,width_byteena_a=1,width_byteena_b=1,byte_size=0,maximum_depth=0)(
 input [widthad_a-1:0] address_a,input [widthad_b-1:0] address_b,input clock0,clock1,clocken0,clocken1,
 input [width_a-1:0] data_a,input [width_b-1:0] data_b,input wren_a,wren_b,rden_a,rden_b,
 input [width_byteena_a-1:0] byteena_a,input [width_byteena_b-1:0] byteena_b,
 output reg [width_a-1:0] q_a=0,output reg [width_b-1:0] q_b=0);
 localparam CHUNK=width_a/width_byteena_a;
 localparam MULT=width_b/CHUNK;
 reg [CHUNK-1:0] ram[0:(1<<widthad_a)*width_byteena_a-1];
 wire clk_b=address_reg_b=="CLOCK0"?clock0:clock1;
 wire ce_b=address_reg_b=="CLOCK0"?clocken0:clocken1;
 initial if(width_b%CHUNK || width_b*(1<<widthad_b)!=width_a*(1<<widthad_a))
     $fatal(1,"Unexpected RAM width");
 always @(posedge clock0) if(clocken0) for(integer k=0;k<width_byteena_a;k++) begin
   if(wren_a && byteena_a[k]) ram[address_a*width_byteena_a+k]<=data_a[k*CHUNK+:CHUNK];
   if(rden_a) q_a[k*CHUNK+:CHUNK]<=wren_a&&byteena_a[k]?data_a[k*CHUNK+:CHUNK]:ram[address_a*width_byteena_a+k];
 end
 always @(posedge clk_b) if(ce_b) begin
   if(wren_b) $fatal(1,"unexpected RAM B port write");
   if(rden_b) for(integer k=0;k<MULT;k++) q_b[k*CHUNK+:CHUNK]<=ram[address_b*MULT+k];
 end
endmodule
