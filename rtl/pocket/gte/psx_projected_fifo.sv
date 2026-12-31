// SPDX-License-Identifier: GPL-2.0-only
// Observe the Pocket GTE register file. No path returns to the CPU, the
// arithmetic pipeline, flags or the architectural X/Y and Z FIFOs.
// Bit 24 says a store can retain this record. Otherwise invalidate its tag.
module psx_projected_fifo (
    input  wire clk, ce, reset, busy,
    input  wire cpu_write,
    input  wire [5:0] wr_addr, rd_addr,
    input  wire push_z, push_x, push_y,
    input  wire [15:0] h, z,
    input  wire [3:0] fraction,
    input  wire clipped,
    output wire [24:0] meta
);
    reg [24:0] s0, s1, s2;
    reg [15:0] saved_z;
    reg [3:0] fx;
    reg have_z, have_x, ok;
    wire [24:0] selected = rd_addr[1] ? s2 : rd_addr[0] ? s1 : s0;
    // The real SXY FIFO shifts the two halves on successive instructions
    // within the microprogram. Offer nothing while they disagree.
    assign meta = !reset && !busy && !have_x && rd_addr[5:2] == 4'd3 &&
                  selected[24] ? selected : 25'd0;

    always @(posedge clk) if (ce) begin
        if (reset ||
            (cpu_write && (push_z || push_x || push_y)) ||
            (push_z && (push_x || push_y || have_x)) ||
            (push_x && (push_y || have_x)) ||
            (push_y && !have_x) || (have_x && cpu_write)) begin
            // A conflict or an unexpected order cannot prove provenance.
            have_z <= 0;
            have_x <= 0;
            ok <= 0;
            s0 <= 0;
            s1 <= 0;
            s2 <= 0;
        end else if (cpu_write) begin
            have_z <= 0;
            case (wr_addr)
                12: s0 <= 0;
                13: s1 <= 0;
                14: s2 <= 0;
                15: begin s0 <= s1; s1 <= s2; s2 <= 0; end
                default: ;
            endcase
        end else if (push_z) begin
            saved_z <= z;
            have_z <= 1;
            // Match the divide saturation test. The GTE uses unsigned
            // 16-bit operands here, including values above 32767.
            ok <= {1'b0,h} < {z,1'b0};
        end else if (push_x) begin
            have_x <= 1;
            ok <= have_z && ok && !clipped;
            fx <= fraction;
        end else if (push_y) begin
            have_z <= 0;
            have_x <= 0;
            s0 <= s1;
            s1 <= s2;
            s2 <= {ok && !clipped,fx,fraction,saved_z};
        end
    end
endmodule
