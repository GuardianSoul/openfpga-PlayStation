// SPDX-License-Identifier: MIT
// Extra Dock pads. All inputs and outputs here are in the APF clock domain.
// Carry the complete sample in pad2_analog's existing held config packet.
module psx_pocket_tap_inputs (
    input wire clk_74a, bridge_wr,
    input wire [31:0] bridge_addr, bridge_wr_data,
    input wire [31:0] cont2_key, cont3_key, cont4_key, cont3_joy, cont4_joy,
    output wire dualshock_setting, pad2_attached,
    output wire [35:0] tap_packet
);
    // Values 0 and 1 preserve both saved values of the old checkbox.
    wire [2:0] menu = bridge_wr_data[2:0] | bridge_wr_data[10:8] |
                      bridge_wr_data[18:16] | bridge_wr_data[26:24];
    reg [2:0] controller = 3'b000;
    always @(posedge clk_74a)
        if (bridge_wr && bridge_addr == 32'h50000040)
            controller <= menu;
    assign dualshock_setting = controller == 3'd1;
    wire [1:0] tap = {controller == 3'd4, controller == 3'd2};
    // Type 2/3 = Dock digital/analog gamepad. Keep the release's presence
    // rule outside multitap mode. A mouse/keyboard is not a tap player.
    assign pad2_attached = (|tap) ? cont2_key[31:29] == 3'b001 : |cont2_key[31:28];

    function automatic [16:0] digital_pad(input [31:0] key, input [31:0] joy);
        reg [3:0] dirs;
        begin
            dirs = 4'b0;
            // As on pad 2, reject absent stick packets. Match the signed
            // -64 / +64 stick-to-D-pad thresholds after removing the bias.
            if (key[31:28] == 4'h3 && joy != 0 && joy != 32'hffffffff)
                dirs = {joy[7:0] >= 192, joy[7:0] <= 64,
                        joy[15:8] >= 192, joy[15:8] <= 64};
            digital_pad = {key[31:29] == 3'b001, key[15:4], key[3:0] | dirs};
        end
    endfunction
    assign tap_packet = {tap, digital_pad(cont4_key,cont4_joy), digital_pad(cont3_key,cont3_joy)};
endmodule
