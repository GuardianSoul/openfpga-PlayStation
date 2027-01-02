// SPDX-License-Identifier: GPL-2.0-only
// Last step of a perspective interpolator, isolated arithmetic experiment.
// nu and nv are interpolated (texture_coordinate + 0.5) / Z, and w is
// interpolated 1 / Z. All share a positive scale. This block does no setup.
// One accepted pixel per enabled edge. The first result appears at edge 8.
// If either coordinate falls outside [0,256), the caller should use its
// normal affine result. Reset discards all pending pixels, even on a stall.
module psx_uv_ratio (
    input  wire clk, reset, ce, in_valid,
    input  wire [27:0] nu, nv,
    input  wire [19:0] w,
    output wire out_valid, out_ok,
    output wire [7:0] u, v
);
    // Non-restoring division. After the first trial qr[0] is the
    // previous quotient bit. When zero the stored high part encodes
    // r-den instead of r. In that case add the divisor after doubling.
    // The trial lies in [-den,den) and bit 20 is its sign.
    function automatic [27:0] trial_step(input [27:0] qr, input [19:0] den, input first);
        reg [20:0] diff;
        reg subtract;
        begin
            subtract = first | qr[0];
            diff = qr[27:7] + ({1'b0,den} ^ {21{subtract}}) + {20'b0,subtract};
            trial_step = {diff[19:0],qr[6:0],~diff[20]};
        end
    endfunction
    wire [27:0] qu [0:8], qv [0:8];
    wire [19:0] d [0:7];
    reg [7:0] active, good;
    assign d[0] = w;
    assign qu[0] = nu;
    assign qv[0] = nv;
    // The high part must be smaller than the divisor. This also rejects
    // division by zero. No partial result is marked usable.
    wire accepted = (nu[27:8] < w) && (nv[27:8] < w);
    always @(posedge clk) begin
        if (reset) begin
            active <= 8'b0;
            good <= 8'b0;
        end else if (ce) begin
            active <= {active[6:0],in_valid};
            good <= {good[6:0],in_valid && accepted};
        end
    end
    genvar i;
    generate for(i=0;i<8;i=i+1) begin: g_bit
        reg [27:0] a,b;
        always @(posedge clk) if (ce) begin
            a <= trial_step(qu[i],d[i],i==0);
            b <= trial_step(qv[i],d[i],i==0);
        end
        assign qu[i+1] = a;
        assign qv[i+1] = b;
        if (i<7) begin: g_delay
            reg [19:0] den;
            always @(posedge clk) if (ce) den <= d[i];
            assign d[i+1] = den;
        end
    end endgenerate
    assign out_valid = active[7];
    assign out_ok = good[7];
    assign u = good[7] ? qu[8][7:0] : 8'b0;
    assign v = good[7] ? qv[8][7:0] : 8'b0;
endmodule
