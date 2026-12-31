// SPDX-License-Identifier: GPL-2.0-only
// Independent combinational write/read payloads. Keep the address tag,
// provenance checks and invalidation logic in the surrounding cache.
// BITS = 10,11,12,14. MODE 0 exact low range, 1 linear floor,
// 2 linear midpoint, 3 octave midpoint, 4 nearest octave.
module psx_zip_z #(parameter integer BITS=12, MODE=4) (
    input  wire [15:0] z,
    input  wire present, clipped,
    output wire [BITS-1:0] encoded,
    input  wire [BITS-1:0] stored,
    output wire valid,
    output wire [15:0] depth
);
    localparam F = BITS-3;
    localparam [BITS-1:0] TOP = {BITS{1'b1}};
    // With at least nine fraction bits the first octave contains unused
    // odd indices. Otherwise omit the second last representable depth.
    localparam [BITS-1:0] HOLE = BITS >= 12 ? {{(BITS-1){1'b0}},1'b1} :
                                              {{(BITS-1){1'b1}},1'b0};
    wire [BITS-1:0] payload;
    wire [15:0] restored;
    assign encoded = present && !clipped && |z[15:8] ? payload : {BITS{1'b0}};
    assign valid = |stored && |restored[15:8];
    assign depth = valid ? restored : 16'd0;
    generate
        if (MODE==0) begin : short_range
            assign payload = |z[15:BITS] ? {BITS{1'b0}} : z[BITS-1:0];
            assign restored = {{(16-BITS){1'b0}},stored};
        end else if (MODE<3) begin : linear
            assign payload = z[15 -: BITS];
            assign restored = {stored, MODE==2, {(15-BITS){1'b0}}};
        end else begin : octave
            reg [2:0] exponent;
            always @* casez (z[15:9])
                7'b1??????: exponent=7;
                7'b01?????: exponent=6;
                7'b001????: exponent=5;
                7'b0001???: exponent=4;
                7'b00001??: exponent=3;
                7'b000001?: exponent=2;
                7'b0000001: exponent=1;
                default:    exponent=0;
            endcase
            wire [15:0] normalized = z << (~exponent);
            wire [BITS-1:0] bin = {exponent,normalized[14 -: F]};
            wire up = MODE==4 && normalized[14-F];
            wire [BITS-1:0] rounded = bin + {{(BITS-1){1'b0}},up};
            wire [BITS-1:0] level;
            if (BITS<12) begin : merge
                // On either side of the removed level, split at that
                // exact value. Degrees of freedom elsewhere are unchanged.
                assign level = (&bin[BITS-1:1]) ? TOP :
                    ((&bin[BITS-1:2]) && bin[0] ? bin : rounded);
            end else begin : saturate
                assign level = &bin ? TOP : rounded;
            end
            assign payload = level ^ HOLE;
            wire [BITS-1:0] raw = stored ^ HOLE;
            wire midpoint = MODE==3 && !(BITS<12 && &raw);
            wire [15:0] significand = {1'b1,raw[F-1:0],midpoint,{(14-F){1'b0}}};
            assign restored = significand >> (~raw[BITS-1:F]);
        end
    endgenerate
endmodule
