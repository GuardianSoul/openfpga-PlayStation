// SPDX-License-Identifier: MIT
// Optional DualShock tap. Setting bit zero requests analog sticks. Keep
// type/presence and all four axes for each new pad in the same held packet.
module psx_pocket_tap_inputs_ds (
    input wire clk_74a, bridge_wr,
    input wire [31:0] bridge_addr, bridge_wr_data,
    input wire [31:0] cont2_key, cont3_key, cont4_key, cont3_joy, cont4_joy,
    output wire dualshock_setting, pad2_attached,
    output wire [100:0] tap_packet
);
    wire [2:0] mode = bridge_wr_data[2:0] | bridge_wr_data[10:8] |
                      bridge_wr_data[18:16] | bridge_wr_data[26:24];
    wire want_sticks = mode == 3'd3 || mode == 3'd5;
    reg tap_ds = 1'b0;
    always @(posedge clk_74a)
        if (bridge_wr && bridge_addr == 32'h50000040)
            tap_ds <= want_sticks;
    wire direct_ds;
    psx_pocket_tap_inputs digital (
        .clk_74a(clk_74a), .bridge_wr(bridge_wr), .bridge_addr(bridge_addr),
        .bridge_wr_data({29'b0,mode[2:1],mode[0] && !want_sticks}),
        .cont2_key(cont2_key), .cont3_key(cont3_key), .cont4_key(cont4_key),
        .cont3_joy(tap_ds ? 32'd0 : cont3_joy), .cont4_joy(tap_ds ? 32'd0 : cont4_joy),
        .dualshock_setting(direct_ds), .pad2_attached(pad2_attached), .tap_packet(tap_packet[35:0]));
    assign dualshock_setting = direct_ds || tap_ds;
    function automatic [31:0] sticks(input [31:0] key, input [31:0] joy);
        sticks = (key[31:29] == 3'b001 && joy != 0 && joy != 32'hffffffff) ? joy : 32'h80808080;
    endfunction
    assign tap_packet[100:36] = {sticks(cont4_key,cont4_joy),sticks(cont3_key,cont3_joy),tap_ds};
endmodule
