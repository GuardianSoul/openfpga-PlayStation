// SPDX-License-Identifier: GPL-2.0-only
// Perspective coordinates for a renderer with full vertex and depth inputs.
// X and Y are signed Q12.8 in native pixel units. Hold all vertex inputs
// from start through busy. Start every row explicitly once loaded.
// first_x/y are *sample* coordinates in a 1024 x 512 or 2048 x 1024 grid.
// Supply covered samples only. Scissoring, coverage and VRAM are external.
module psx_precise_uv(
    input wire clk,reset,ce,clear,start,double_grid,
    input wire signed [19:0] x0,y0,x1,y1,x2,y2,
    input wire [15:0] z0,z1,z2,uv0,uv1,uv2,
    output wire busy,loaded,reject,
    input wire start_row,step,
    input wire [10:0] first_x,
    input wire [9:0] first_y,
    output wire hold,use_uv,
    output wire [7:0] u,v
);
    // Select three to eight subpixel bits separately in X and Y.
    // For native integer span d, compare the exact extrema in local
    // units after flooring. Keep |dX| <= 8191 and
    // |dY| <= 4095. All three pairwise differences then fit the usual
    // determinant and shared multiply. Preserve the midpoint correction.
    reg [3:0] seq;
    reg full_pixel,invalid;
    reg signed [19:0] lo,hi;
    reg [2:0] sx,sy;
    reg [14:0] ax,bx,cx,ay,by,cy;
    wire prep = seq!=0;
    wire run, bad;
    wire enter=start && !busy;
    assign busy=prep || run;
    assign reject=(!prep && invalid) || bad;
    reg signed [19:0] coordinate;
    always @* begin
        case(seq[2:0])
            1: coordinate=x0;
            2: coordinate=x1;
            3: coordinate=x2;
            5: coordinate=y0;
            6: coordinate=y1;
            default: coordinate=y2;
        endcase
    end
    // For k bits the actual difference is d*2^k + high_frac-low_frac.
    // When d is exactly the limit the next bit still fits iff the upper
    // vertex has a strictly smaller fractional prefix than the lower one.
    // Compare all vertices including their fractions when finding extrema.
    wire [11:0] span = hi[19:8]-lo[19:8];
    wire [12:0] extent = seq==8 ? {span,1'b0} : {1'b0,span};
    wire [2:0] extra = extent[9] ? ((extent[8:0]==0 && hi[7:4]<lo[7:4]) ? 1 : 0) :
                       extent[8] ? ((extent[7:0]==0 && hi[7:3]<lo[7:3]) ? 2 : 1) :
                       extent[7] ? ((extent[6:0]==0 && hi[7:2]<lo[7:2]) ? 3 : 2) :
                       extent[6] ? ((extent[5:0]==0 && hi[7:1]<lo[7:1]) ? 4 : 3) :
                       extent[5] ? ((extent[4:0]==0 && hi[7:0]<lo[7:0]) ? 5 : 4) : 5;
    // The low 15 bits suffice. A covered sample and the anchor differ by
    // less than 2^14 in either axis, so subtraction modulo 32768 is exact.
    wire [2:0] drop = 3'd5 - (seq[2] ? sy : sx);
    wire [14:0] scaled = 15'(coordinate >> drop);
    always @(posedge clk) begin
        if(reset || (ce && clear)) begin seq<=0; invalid<=0; end
        else if(ce) begin
            if(enter) begin
                seq<=1;
                full_pixel<=!double_grid;
                invalid<=0;
            end else if(prep) begin
                seq<=seq+1'b1;
                case(seq)
                    1,5: begin lo<=coordinate; hi<=coordinate; end
                    2,3,6,7: begin
                        if(coordinate<lo) lo<=coordinate;
                        if(coordinate>hi) hi<=coordinate;
                    end
                    4,8: begin
                        if(|extent[12:10]) invalid<=1;
                        if(seq==4) sx<=extra;
                        else sy<=extra;
                    end
                    9: ax<=scaled;
                    10: bx<=scaled;
                    11: cx<=scaled;
                    13: ay<=scaled;
                    14: by<=scaled;
                    15: cy<=scaled;
                    default: ;
                endcase
            end
        end
    end
    wire [2:0] xshift=sx+{2'b0,full_pixel};
    wire [2:0] yshift=sy+{2'b0,full_pixel};
    wire [12:0] row_x={2'b0,first_x}<<xshift;
    wire [12:0] row_y={3'b0,first_y}<<yshift;
    // The final Y coordinate is valid on the edge which issues the
    // request. The engine starts reading edges on the following clock.
    psx_fine_planes planes(
        .clk(clk),.reset(reset),.ce(ce),.clear(clear || enter),
        .start(seq==15 && !invalid),.x0(ax),.y0(ay),
        .px1(bx[13:0]-ax[13:0]),.px2(cx[13:0]-ax[13:0]),
        .py1(by[13:0]-ay[13:0]),.py2(cy[13:0]-ay[13:0]),
        .xshift(xshift),
        .z0(z0),.z1(z1),.z2(z2),.uv0(uv0),.uv1(uv1),.uv2(uv2),
        .busy(run),.loaded(loaded),.reject(bad),
        .start_row(start_row),.step(step),.first_x(row_x),.first_y(row_y),
        .hold(hold),.use_uv(use_uv),.u(u),.v(v)
    );
endmodule
