// SPDX-License-Identifier: GPL-2.0-only
// Join the GPU's unsorted triangle inputs to tracked depth. Missing one
// position disables the entire primitive, including both halves of a quad.
module psx_vertex_sampler(
    input wire clk, reset, ce, clear, launch,
    input wire enabled, quad, second,
    input wire load_pos, input wire [1:0] corner,
    input wire [15:0] fifo_depth,
    input wire [10:0] gate_x, gate_y,
    input wire signed [11:0] x0,y0,
    input wire signed [12:0] ex1,ey1,ex2,ey2,
    input wire [15:0] uv0,uv1,uv2,
    output wire eligible, busy,
    input wire start_row, step,
    input wire [9:0] first_x,
    input wire [8:0] first_y,
    output wire hold, use_uv,
    output wire [7:0] u,v,
    input wire span_take,
    output wire span_mode, span_valid, span_idle,
    output wire [10:0] span_first, span_limit,
    output wire [8:0] span_row
);
    reg [15:0] codes[0:3];
    reg [3:0] present;
    always @(posedge clk) begin
        if(reset) present<=0;
        else if(ce && load_pos) begin
            codes[corner]<=fifo_depth;
            present[corner]<=fifo_depth[9:0]!=0;
        end
    end
    // The register bank uses triangle indices 012 and 213. All actual
    // vertices have been written when SORTVERTICES is reached.
    wire [15:0] raw[0:2];
    wire [15:0] z[0:2];
    assign raw[0]=second ? codes[2] : codes[0];
    assign raw[1]=codes[1];
    assign raw[2]=second ? codes[3] : codes[2];
    genvar i;
    generate for(i=0;i<3;i=i+1) begin: expand
        psx_zip_z #(.BITS(10)) decoder(
            .z(16'b0), .present(1'b0), .clipped(1'b0),
            .encoded(), .stored(raw[i][9:0]), .valid(), .depth(z[i])
        );
    end endgenerate
    wire same = codes[0][9:0]==codes[1][9:0] && codes[1][9:0]==codes[2][9:0] &&
                (!quad || codes[2][9:0]==codes[3][9:0]);
    wire gate_keep;
    psx_vertex_gate size_gate(
        .clk(clk), .reset(reset), .ce(ce), .load_pos(load_pos), .first(corner==0),
        .px(gate_x), .py(gate_y), .depth(fifo_depth[9:0]), .anchor_depth(codes[0][9:0]),
        .keep(gate_keep)
    );
    assign eligible = enabled && &present[2:0] && (!quad || present[3]) && !same && gate_keep;
    wire loaded;
    assign span_mode = loaded;
    wire [11:0] x1=x0+ex1[11:0], y1=y0+ey1[11:0];
    wire [11:0] x2=x0+ex2[11:0], y2=y0+ey2[11:0];
    psx_phase_rows rows(
        .clk(clk), .reset(reset || (ce && clear)),
        .start(ce && launch && eligible),
        .x0({x0,raw[0][15:13]}), .y0({y0,raw[0][12:10]}),
        .x1({x1,raw[1][15:13]}), .y1({y1,raw[1][12:10]}),
        .x2({x2,raw[2][15:13]}), .y2({y2,raw[2][12:10]}),
        .ready(ce && span_take), .idle(span_idle), .valid(span_valid),
        .first(span_first), .limit(span_limit), .row(span_row)
    );
    psx_vertex_shader shader(
        .clk(clk), .reset(reset), .ce(ce), .clear(clear), .start(launch && eligible),
        .x0(x0), .y0(y0), .ex1(ex1), .ey1(ey1), .ex2(ex2), .ey2(ey2),
        .phase0(raw[0][15:10]), .phase1(raw[1][15:10]), .phase2(raw[2][15:10]),
        .z0(z[0]), .z1(z[1]), .z2(z[2]), .uv0(uv0), .uv1(uv1), .uv2(uv2),
        .busy(busy), .loaded(loaded), .reject(), .start_row(start_row), .step(step),
        .first_x(first_x), .first_y(first_y), .hold(hold), .use_uv(use_uv),
        .u(u), .v(v)
    );
endmodule

// SPDX-License-Identifier: GPL-2.0-only
// Compare each position against corner 0 while loading a command. Flags are
// sticky until the next command starts. A per-triangle clear cannot reset
// them because both halves of a quad use the same decision.
module psx_vertex_gate(
    input wire clk, reset, ce, load_pos, first,
    input wire [10:0] px, py,
    input wire [9:0] depth, anchor_depth,
    output wire keep
);
    reg [10:0] ax, ay;
    reg [3:0] flags;
    wire signed [11:0] dx = {px[10],px} - {ax[10],ax};
    wire signed [11:0] dy = {py[10],py} - {ay[10],ay};
    // Undo the reserved-code permutation used by the 10-bit octave codec.
    wire signed [10:0] dz = {1'b0,depth ^ 10'd1022} - {1'b0,anchor_depth ^ 10'd1022};
    wire pass_x = dx >= 12'sd3 || dx <= -12'sd3;
    wire pass_y = dy >= 12'sd3 || dy <= -12'sd3;
    wire large_xy = dx >= 12'sd12 || dx <= -12'sd12 || dy >= 12'sd12 || dy <= -12'sd12;
    wire pass_z = dz >= 11'sd3 || dz <= -11'sd3;
    always @(posedge clk) begin
        if (reset) flags <= 0;
        else if (ce && load_pos) begin
            if (first) begin
                ax <= px;
                ay <= py;
                flags <= 0;
            end else flags <= flags | {pass_x, pass_y, large_xy, pass_z};
        end
    end
    assign keep = &flags;
endmodule

// SPDX-License-Identifier: GPL-2.0-only
// Eighth-pixel intervals sampled at their midpoint, integer PSX sample lattice. Based on the Q4
// walker in ../../coverage with the multiplier-free setup in ../../spare.
// One transfer per nonempty span. X limit is exclusive. The upstream
// command still determines draw ordering, clipping, mask and transparency.
module psx_phase_rows (
    input wire clk, reset, start,
    input wire signed [14:0] x0,y0,x1,y1,x2,y2,
    input wire ready,
    output wire idle,
    output reg valid,
    output reg [10:0] first, limit,
    output reg [8:0] row
);
    localparam [3:0] IDLE=0, SORT01=1, SORT12=2, SORT02=3, LIMITS=4,
       PREP=5, LOAD=6, DIV=7, STORE=8, EDGE0=9, EDGE1=10, DRAIN=11;
    reg [3:0] state;
    assign idle = state == IDLE;
    wire room = !valid || ready;
    reg signed [14:0] ax,ay,bx,by,cx,cy;
    // Encode a clipped bound as 511 + bound. For rows 0..511,
    // following[8:0] now gives the original current row.
    function automatic [9:0] bound(input [14:0] v);
        bound = {~v[14],v[11:3] | {9{|v[14:12]}}};
    endfunction
    reg [9:0] cur,split,stop;
    wire [9:0] following = cur + 1'b1;
    reg long_edge;
    reg upper;
    wire signed [14:0] xa = long_edge || upper ? ax : bx;
    wire signed [14:0] ya = long_edge || upper ? ay : by;
    wire signed [14:0] xb = !long_edge && upper ? bx : cx;
    wire signed [14:0] yb = !long_edge && upper ? by : cy;
    wire signed [13:0] sample_y = {2'd0,following[8:0],3'b0};
    reg signed [13:0] dx;
    reg [12:0] height;
    // T = xa*height + dx*(8*y-ya). Compute across the same 13
    // clocks as the first division. For bit pair 11 add xa+dx=xb.
    reg signed [27:0] acc;
    reg [12:0] hbits,obits;
    wire signed [14:0] term = hbits[12] ?
      (obits[12] ? xb : xa) :
      (obits[12] ? {dx[13],dx} : 15'sd0);
    wire signed [13:0] distance_y=sample_y-$signed(ya[13:0]);
    reg position, negative;
    reg [12:0] quotient,remainder;
    reg [3:0] count;
    // Both vertices move one sixteenth of a pixel right and down.
    // X = (2*T+h-dx)/(16*h), evaluated only once per segment.
    // ceil(X) = 1+floor(floor((2*T+h-dx-1)/16)/h). The fixed
    // remainder advances by dx each row, including for negative slopes.
    // STORE after the first division uses the same shifted adder as
    // DIV. In that cycle the extra digit is h - dx - 1 (signed 15 bits).
    wire signed [14:0] bias = {2'd0,height} + ~{dx[13],dx};
    wire signed [14:0] digit = state==STORE ? bias : term;
    wire signed [27:0] updated = {acc[26:0],1'b0}+{{13{digit[14]}},digit};
    wire signed [27:0] scaled = acc >>> 4;
    wire signed [27:0] dividend=position ? scaled : {{14{dx[13]}},dx};
    // Normalize the signed high part before restoring division. The
    // low 13 bits pass through unchanged. The remainder is then Euclidean
    // for either sign, and the quotient needs only its saved sign bit.
    wire [12:0] high_part=dividend[25:13]+({13{dividend[27]}} & height);
    wire [13:0] shifted={remainder,quotient[12]};
    wire [13:0] diff=shifted-{1'b0,height};
    wire [12:0] new_rem=diff[13] ? shifted[12:0] : diff[12:0];
    wire [12:0] new_quo={quotient[11:0],!diff[13]};

    // Steps are constant for a whole edge. Write during the first STORE.
    // Read one clock before use, retaining the long side across stalls.
    (* ramstyle = "M10K, no_rw_check" *) reg [39:0] slopes [0:1];
    reg [39:0] slope;
    wire store_step = state==STORE && !position && !reset && !start;
    wire seed = state==DIV && count==0 && position;
    wire want_long = state==EDGE0 || (state==EDGE1 && !room);
    wire fetch_side = store_step || seed ? !long_edge : want_long;
    wire [12:0] minus_h = remainder-height;
    always @(posedge clk) begin
        if(store_step) slopes[long_edge] <= {negative,quotient,remainder,minus_h};
        slope <= slopes[fetch_side];
    end
    wire signed [13:0] walk_step=slope[39:26];
    wire [12:0] add=slope[25:13], minus_threshold=slope[12:0];
    // A second RAM contains the current intersections. Seed at the last
    // position DIV edge, so STORE can fetch the new short side before EDGE0.
    // An advancing walker writes its own side and reads the opposite one.
    (* ramstyle = "MLAB, no_rw_check" *) reg [26:0] points [0:1];
    reg [26:0] point;
    wire signed [13:0] walk_x=point[26:13];
    wire [12:0] err=point[12:0];
    // 0 < height-add < 8192. Adding the negative threshold carries
    // exactly when err >= height-add.
    wire [13:0] wrapped={1'b0,err}+{1'b0,minus_threshold};
    wire [12:0] next_err=wrapped[13] ? wrapped[12:0] : err+add;
    wire signed [13:0] next_x=walk_x+walk_step+$signed({13'd0,wrapped[13]});
    wire signed [13:0] seed_x=$signed({negative,new_quo})+14'sd1;
    wire store_pos = (seed || state==EDGE0 || (state==EDGE1 && room)) && !reset && !start;
    wire write_side = seed ? long_edge : state==EDGE1;
    always @(posedge clk) begin
        if(store_pos) points[write_side] <= seed ? {seed_x,new_rem} : {next_x,next_err};
        point <= points[fetch_side];
    end
    wire [10:0] clipped=walk_x[13] ? 11'd0 : |walk_x[12:10] ? 11'd1024 : walk_x[10:0];
    reg [10:0] edge_x;
    wire [10:0] lo=edge_x<clipped ? edge_x : clipped;
    wire [10:0] hi=edge_x<clipped ? clipped : edge_x;

    always @(posedge clk) begin
        if(reset) begin
            state<=IDLE;
            valid<=0;
        end else if(start) begin
            // Allow a fresh command to invalidate a previously clipped draw.
            ax<=x0;ay<=y0;bx<=x1;by<=y1;cx<=x2;cy<=y2;
            state<=SORT01;
            valid<=0;
        end else begin
            if(room)valid<=0;
            case(state)
              IDLE: ;
              SORT01,SORT02: begin
                  if(ay>by)begin ax<=bx;ay<=by;bx<=ax;by<=ay;end
                  state<=state==SORT01 ? SORT12 : LIMITS;
              end
              SORT12: begin
                  if(by>cy)begin bx<=cx;by<=cy;cx<=bx;cy<=by;end
                  state<=SORT02;
              end
              LIMITS: begin
                  upper<=bound(ay)!=bound(by);
                  cur<=bound(ay);split<=bound(by);stop<=bound(cy);
                  long_edge<=1;
                  if(bound(ay)==bound(cy) || (ax<0 && bx<0 && cx<0) ||
                      (ax>=8192 && bx>=8192 && cx>=8192))state<=DRAIN;
                  else state<=PREP;
              end
              PREP: begin
                  // Only triangles within the GP0 size limit can issue
                  // pixels. Their signed dx fits 14 bits and the positive
                  // height fits 12. Preserve all 15 bits for xa and xb
                  // when forming the first position on a clipped row.
                  dx<=xb[13:0]-xa[13:0];
                  height<=yb[12:0]-ya[12:0];
                  position<=0;state<=LOAD;
              end
              LOAD: begin
                  if(!position)begin
                      acc<=0;hbits<=height;obits<=distance_y[12:0];
                  end
                  negative<=dividend[27];
                  {remainder,quotient}<={high_part,dividend[12:0]};
                  count<=12;state<=DIV;
              end
              DIV: begin
                  if(!position)begin
                      acc<=updated;
                      hbits<={hbits[11:0],1'b0};
                      obits<={obits[11:0],1'b0};
                  end
                  remainder<=new_rem;
                  quotient<=new_quo;
                  count<=count-1'b1;
                  if(count==0)state<=STORE;
              end
              STORE: begin
                  if(!position)begin
                      acc<=updated;
`ifdef CHECK_PHASE_EDGE
                      if(distance_y<=0 || distance_y>$signed({1'b0,height}) ||
                          acc!=$signed(xa)*$signed({1'b0,height})+dx*distance_y)
                          $fatal(1,"phase numerator");
`endif
                      position<=1;state<=LOAD;
                  end else if(long_edge)begin
                      long_edge<=0;
                      state<=PREP;
                  end else state<=EDGE0;
              end
              EDGE0: begin edge_x<=clipped;state<=EDGE1;end
              EDGE1: if(room)begin
                  first<=lo;limit<=hi;row<=following[8:0];valid<=lo!=hi;
                  cur<=following;
                  if(following==stop)state<=DRAIN;
                  else if(following==split)begin upper<=0;state<=PREP;end
                  else state<=EDGE0;
              end
              DRAIN: if(room)state<=IDLE;
              default:state<=IDLE;
            endcase
        end
    end
endmodule
