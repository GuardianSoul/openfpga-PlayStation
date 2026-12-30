// SPDX-License-Identifier: MIT
// Optional scanout-only smoothing. If all three RGB555 components are no
// further than one step from the adjacent source pixel, average in RGB888.
// Never feed a filtered sample back. The output remains combinational so
// pixel CE, both line buffers, sync and the scaler slot stay aligned.
module psx_pocket_smooth (
    input  wire        clk, ce, active, enabled, rgb555,
    input  wire [23:0] source_rgb,
    output wire [23:0] display_rgb
);
    reg valid = 1'b0;
    reg [14:0] prev = 15'b0;
    wire [14:0] sample_rgb = {source_rgb[23:19],source_rgb[15:11],source_rgb[7:3]};
    always @(posedge clk) begin
        if (!active || !enabled)
            valid <= 1'b0;
        else if (ce) begin
            valid <= rgb555;
            prev <= sample_rgb;
        end
    end

    function automatic near_step(input [4:0] a, input [4:0] b);
        reg [5:0] delta;
        begin
            delta = {1'b0,a} - {1'b0,b};
            near_step = delta == 6'h3f || delta[5:1] == 0;
        end
    endfunction

    function automatic [7:0] mean(input [4:0] a, input [4:0] b);
        reg [8:0] sum;
        begin
            sum = {1'b0,a,a[4:2]} + {1'b0,b,b[4:2]} + 9'd1;
            mean = sum[8:1];
        end
    endfunction

    wire mix = active && enabled && rgb555 && valid &&
               near_step(sample_rgb[14:10],prev[14:10]) &&
               near_step(sample_rgb[9:5],prev[9:5]) &&
               near_step(sample_rgb[4:0],prev[4:0]);
    assign display_rgb = mix ? {mean(sample_rgb[14:10],prev[14:10]),
                                mean(sample_rgb[9:5],prev[9:5]),
                                mean(sample_rgb[4:0],prev[4:0])} : source_rgb;
endmodule
