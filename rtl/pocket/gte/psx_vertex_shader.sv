// SPDX-License-Identifier: GPL-2.0-only
// Eighth-dot GTE positions in the integer rasterizer. Feed edges and UVs in
// unsorted triangle order, sampled on launch. Hold phases and depth until busy drops. Inputs are integer edges and separate phase bits X,Y.
// Nonpositive/unknown depth or zero area selects the ordinary affine path.
module psx_vertex_shader(
    input wire clk, reset, ce, clear, start,
    input wire signed [11:0] x0,y0,
    input wire signed [12:0] ex1,ey1,ex2,ey2,
    input wire [5:0] phase0, phase1, phase2,
    input wire [15:0] z0,z1,z2, uv0,uv1,uv2,
    output wire busy, loaded, reject,
    input wire start_row, step,
    input wire [9:0] first_x,
    input wire [8:0] first_y,
    output wire hold, use_uv,
    output wire [7:0] u,v
);
    // A 1023 by 511 box permits horizontal differences through
    // 8191 and vertical differences through 4095. Use signed 14-bit
    // edges. A triangle in this box has |det| < 2^25.
    wire wide = ex1<=-13'sd1024 || ex1>=13'sd1024 || ey1<=-13'sd512 || ey1>=13'sd512 ||
                ex2<=-13'sd1024 || ex2>=13'sd1024 || ey2<=-13'sd512 || ey2>=13'sd512;
    // SORT_READ1..3 overwrite the affine unit's working vertices.
    // Keep the unsorted deltas and UVs. The width check and the anchor
    // still consume live inputs on launch. Z and phase are stored in
    // the packet bank and remain stable until the next ISSUE or IDLE.
    reg [10:0] lat_ex1, lat_ey1, lat_ex2, lat_ey2;
    reg [15:0] lat_uv0, lat_uv1, lat_uv2;
    always @(posedge clk) if(ce && start) begin
        lat_ex1<=ex1[10:0];
        lat_ey1<=ey1[10:0];
        lat_ex2<=ex2[10:0];
        lat_ey2<=ey2[10:0];
        lat_uv0<=uv0;
        lat_uv1<=uv1;
        lat_uv2<=uv2;
    end
    wire signed [13:0] px1={lat_ex1[10:0],phase1[5:3]} - 14'(phase0[5:3]);
    wire signed [13:0] py1={lat_ey1[10:0],phase1[2:0]} - 14'(phase0[2:0]);
    wire signed [13:0] px2={lat_ex2[10:0],phase2[5:3]} - 14'(phase0[5:3]);
    wire signed [13:0] py2={lat_ey2[10:0],phase2[2:0]} - 14'(phase0[2:0]);
    // A single signed multiply-add datapath. The factor is consumed MSB
    // first. All operands live in a 32-entry synchronous RAM, including the
    // initial signed x edges and the constant for the rounding bias.
    localparam [4:0] SX1=0,SX2=1,SZ1=2,SZ2=3,SZ0=4,HALF=5,
                     Q0=6,Q1=7,Q2=8,G0=9,D1=10,D2=11,TEMP=12,
                     GX=17,GY=18,GXY=19,ORIGIN=15,BIAS=20;
    localparam [3:0] IDLE=0,INIT=1,LOAD=2,MUL=3,STORE=4,ADD=5,NORM=6,
                     SHIFT=7,STORE_XY=8,DRAW=9,BAD=10;
    reg [3:0] state,op,count;
    reg [1:0] lane;
    reg [6:0] scale_by;
    reg [3:0] l2;
    reg [2:0] r5;
    reg [5:0] wd,wq;
    reg reverse,subtract,wrap_left;
    reg [24:0] determinant;
    reg [26:0] factor;
    reg signed [67:0] acc;
    reg signed [54:0] operand;
    reg signed [16:0] init_data;
    always @* case (op)
        0: init_data=17'(px1);
        1: init_data=17'(px2);
        2: init_data={1'b0,z1};
        3: init_data={1'b0,z2};
        4: init_data={1'b0,z0};
        5: init_data=17'd16384;
        default: init_data=0;
    endcase
    // Scale by a signed right shift k=max(S,19)-33. Pick the shortest
    // nonnegative L,R with 5R-2L=k. L is the number of left-by-two
    // steps, R the number of right-by-five steps. The default covers
    // S<=19. See proof.py for exhaustive checks and the bit mapping.
    function automatic [6:0] plan(input [5:0] s);
        begin
            case(s)
                20: plan={4'd9,3'd1};
                21: plan={4'd6,3'd0};
                22: plan={4'd8,3'd1};
                23: plan={4'd5,3'd0};
                24: plan={4'd7,3'd1};
                25: plan={4'd4,3'd0};
                26: plan={4'd6,3'd1};
                27: plan={4'd3,3'd0};
                28: plan={4'd5,3'd1};
                29: plan={4'd2,3'd0};
                30: plan={4'd4,3'd1};
                31: plan={4'd1,3'd0};
                32: plan={4'd3,3'd1};
                33: plan={4'd0,3'd0};
                34: plan={4'd2,3'd1};
                35: plan={4'd4,3'd2};
                36: plan={4'd1,3'd1};
                37: plan={4'd3,3'd2};
                38: plan={4'd0,3'd1};
                39: plan={4'd2,3'd2};
                40: plan={4'd4,3'd3};
                41: plan={4'd1,3'd2};
                42: plan={4'd3,3'd3};
                43: plan={4'd0,3'd2};
                44: plan={4'd2,3'd3};
                45: plan={4'd4,3'd4};
                46: plan={4'd1,3'd3};
                47: plan={4'd3,3'd4};
                48: plan={4'd0,3'd3};
                49: plan={4'd2,3'd4};
                50: plan={4'd4,3'd5};
                51: plan={4'd1,3'd4};
                52: plan={4'd3,3'd5};
                53: plan={4'd0,3'd4};
                54: plan={4'd2,3'd5};
                55: plan={4'd4,3'd6};
                56: plan={4'd1,3'd5};
                57: plan={4'd3,3'd6};
                default: plan={4'd7,3'd0};
            endcase
        end
    endfunction
    function automatic [26:0] channel(input [1:0] c,input [15:0] tex);
        // Positive signed factors 2, 2U+1 and 2V+1, padded to even widths.
        channel=c==0 ? {2'b10,25'd0} :
                         {1'b0,c==1 ? tex[7:0] : tex[15:8],1'b1,17'd0};
    endfunction
    function automatic [5:0] width32(input [31:0] x);
        integer i;
        begin
            width32=0;
            for(i=0;i<32;i=i+1) if(x[i]) width32=6'(i+1);
        end
    endfunction
    // Traverse 0 -> a -> b -> 0 on each axis. Three points have
    // a single minimum and maximum value, so the positive steps
    // sum to max(0,a,b)-min(0,a,b), even with duplicates. Alternate
    // X and Y. The last step retires on INIT 6, before MUL 0.
    wire signed [13:0] first_leg=op[0] ? py1 : px1;
    wire signed [13:0] other_leg=op[0] ? py2 : px2;
    wire signed [13:0] from_leg=op[2] ? other_leg : op[1] ? first_leg : 14'sd0;
    wire signed [13:0] to_leg=op[2] ? 14'sd0 : op[1] ? other_leg : first_leg;
    reg signed [14:0] jump;
    reg [14:0] total_span;
    reg [18:0] span_mask;
    always @(posedge clk) if(ce) begin
        if(state==INIT) begin
            jump<=to_leg-from_leg;
            if(op==0) total_span<=0;
            else if(!jump[14]) total_span<=total_span+jump[14:0];
        end
        if(state==MUL && op==0)
            span_mask<={total_span,4'd0}-{4'd0,total_span}-19'd1;
    end
    wire [31:0] width_input=acc[31:0] |
        ((op==1 || op==15) ? {13'd0,span_mask} : 32'd0);
    wire [5:0] width_now=width32(width_input);
    wire [5:0] used=wd+wq;
    reg [4:0] src,dst,extra,result_slot;
    // Issue a RAM read as the previous result is committed. At the
    // determinant branch (1,15), keep the separate LOAD for the TEMP
    // dependency. Operation 11 reads GX, and 13 primes the row engine.
    wire next_read=state==STORE && (op==0 || op==2 || op==3 ||
                   (op>=5 && op<=10) || op==12);
    wire dispatch=state==LOAD || next_read || state==NORM ||
                  state==STORE_XY || (state==INIT && op==6);
    wire [3:0] issue_op=state==STORE_XY ? 4'd12 :
                        state==INIT ? 4'd0 : next_read ? op+1'b1 : op;
    reg signed [13:0] edge_b;
    reg [3:0] length;
    reg [26:0] multiplier;
    reg neg;

    always @* begin
        src=SX1; dst=TEMP; extra=TEMP;
        edge_b=py2; length=7; multiplier=0; neg=0;
        case(issue_op)
            // Signed determinant, then three unsigned Z products.
            0: begin src=SX1; edge_b=py2; end
            1: begin src=SX2; edge_b=py1; neg=1; end
            2: begin src=SZ1; multiplier={2'd0,z2,9'd0}; length=9; dst=Q0; end
            3: begin src=SZ2; multiplier={2'd0,z0,9'd0}; length=9; dst=Q1; end
            4: begin src=SZ0; multiplier={2'd0,z1,9'd0}; length=9; dst=Q2; end
            // For one channel form G0, G1-G0 and G2-G0.
            5: begin src=Q0; multiplier=channel(lane,lat_uv0); length=lane==0 ? 1 : 5; neg=lane==0; dst=G0; end
            6: begin src=Q1; multiplier=channel(lane,lat_uv1); length=lane==0 ? 1 : 5; neg=lane==0; dst=D1; extra=G0; end
            7: begin src=Q2; multiplier=channel(lane,lat_uv2); length=lane==0 ? 1 : 5; neg=lane==0; dst=D2; extra=G0; end
            // Form the two gradients. Fold the determinant sign into both.
            8: begin src=D1; edge_b=py2; neg=reverse; end
            9: begin src=D2; edge_b=py1; neg=!reverse; dst=GX; end
           10: begin src=D2; edge_b=px1; neg=reverse; end
           11: begin src=D1; edge_b=px2; neg=!reverse; dst=GY; end
           12: begin src=G0; multiplier={1'b0,determinant,1'b0}; length=13; dst=ORIGIN; extra=HALF; end
           // A signed offset has no excess-16384 term. Retain the
           // half-step sample bias by multiplying by -16, then ROR5.
           13: begin src=GXY; multiplier={6'b110000,21'd0}; length=3; extra=ORIGIN; dst=BIAS; end
           15: begin src=TEMP; multiplier={2'b11,25'd0}; length=1; end
           default: ;
        endcase
        if(length==7) multiplier={edge_b,13'd0};
    end

    // A leading run of 5 equal bits contributes 2 zero radix-4 digits.
    // Skip them only when at least one digit is left for memory prefetch.
    wire trim=length>4'd2 && (multiplier[26:22]==0 || &multiplier[26:22]);
    wire [26:0] digit_start=trim ? multiplier<<4 : multiplier;
    wire [3:0] digits=trim ? length-4'd2 : length;

    // During rasterization the last lane uses words 16..20 in the same
    // RAM. During setup the X and XY work slots are replaced every lane.
    wire discard,advance;
    wire [2:0] fetch;
    (* ramstyle="M10K, no_rw_check" *) reg signed [54:0] tmp[0:31];
    // The reference starts warming its default first row at the end
    // of setup, even before a caller explicitly restarts the row.
    reg [2:0] row_address;
    wire [4:0] read_sel=loaded ? {2'b10,fetch} : dispatch ? src :
        state==STORE && op==13 ? {2'b10,discard ? fetch : row_address} :
        state==STORE ? GX : extra;
    wire [4:0] write_sel=state==INIT ? (op==6 ? 5'd16 : {1'b0,op}) :
                          state==STORE_XY ? GXY : result_slot;
    wire signed [54:0] wd_tmp=state==INIT ? 55'(init_data) : acc[54:0];
    always @(posedge clk) if(ce) begin
        // On the final digit consume the old operand and prefetch the
        // extra summand for the following ADD in the same clock.
        if(dispatch || (state==MUL && count==1) || state==STORE || (loaded && (discard || advance)))
            operand<=tmp[read_sel];
        if(state==INIT || state==STORE_XY || state==STORE)
            tmp[write_sel]<=wd_tmp;
    end
    // Signed radix-4 Booth, MSB first. The overlapping low bit of
    // each three-bit group supplies the carry from the next digit.
    // At the last digit the trailing low bit is always zero.
    wire sum_step=state==ADD;
    wire one=sum_step || (factor[25]^factor[24]);
    wire two=!one && (factor[26]^factor[25]);
    wire do_sub=sum_step ? (op==6 || op==7) : subtract^factor[26];
    wire [67:0] extended={{13{operand[54]}},operand};
    wire [67:0] rhs=one ? extended : two ? extended<<1 : 68'd0;
    // A scale toward the right can wrap through bit zero. A scale
    // toward the left zero-fills, then rotates out at most five zeros.
    wire [1:0] low=(state==SHIFT && wrap_left) ? acc[67:66] : 2'd0;
    wire [67:0] lhs=sum_step ? acc : {acc[65:0],low};
    wire [67:0] total=lhs+(rhs^{68{do_sub}})+68'(do_sub);

    assign loaded=state==DRAW;
    assign reject=state==BAD;
    assign busy=state!=IDLE && !loaded && !reject;
    always @(posedge clk) begin
        if(reset || (ce && clear)) state<=IDLE;
        else if(ce) begin
            if(dispatch) begin
                acc<=0; subtract<=neg;
                factor<=digit_start; count<=digits;
                result_slot<=dst;
            end
            case(state)
            IDLE,DRAW,BAD: if(start) begin
                state<=(wide || !(|z0) || !(|z1) || !(|z2)) ? BAD : INIT;
                op<=0; lane<=0; acc<=0;
            end
            INIT: begin
                op<=op+1'b1;
                if(op==6) begin op<=0; state<=MUL; end
            end
            LOAD: state<=MUL;
            MUL: begin
                acc<=total;
                factor<=factor<<2;
                count<=count-1'b1;
                if(count==1) begin
                    {l2,r5}<=scale_by;
                    case(op)
                        1,6,7,9,11: state<=ADD;
                        12,13: state<=SHIFT;
                        default: state<=STORE;
                    endcase
                end
            end
            ADD: begin
                acc<=total;
                case(op)
                    9,11: state<=SHIFT;
                    14: state<=STORE_XY;
                    default: state<=STORE;
                endcase
            end
            SHIFT: begin
                // After all factor bits drain, the multiply path
                // performs the left step with a zero addend.
                if(op==13) begin acc<={acc[4:0],acc[67:5]}; state<=ADD; end
                else if(l2!=0) begin acc<=total; l2<=l2-1'b1; end
                else if(r5!=0) begin acc<={acc[4:0],acc[67:5]}; r5<=r5-1'b1; end
                // Retire on the final shift instead of spending an idle edge.
                if(op!=13 && ((l2<=1 && r5==0) || (l2==0 && r5==1)))
                    state<=op==12 ? ADD : STORE;
            end
            STORE: begin
                op<=op+1'b1;
                state<=next_read ? MUL : LOAD;
                case(op)
                    1,15: begin
                        if(op==1) reverse<=acc[67];
                        determinant<=acc[24:0];
                        wd<=width_now;
                        if(acc==0 || (!acc[67] && acc[25])) state<=BAD;
                        // Negate through the shared multiplier if required.
                        op<=acc[67] ? 4'd15 : 4'd2;
                    end
                    2,3,4: begin
                        if(op==2 || width_now>wq) wq<=width_now;
                        if(op==4) state<=NORM;
                    end
                    11: begin
                        // Add the rounded-down gradients for the XY lookup.
                        op<=14; state<=ADD;
                    end
                    13: begin
                        if(lane==2) state<=DRAW;
                        else begin lane<=lane+1'b1; op<=5; end
                    end
                    default: ;
                endcase
            end
            NORM: begin
                wrap_left<=used>33;
                scale_by<=plan(used);
                state<=MUL;
            end
            STORE_XY: begin op<=12; state<=MUL; end
            default: state<=IDLE;
            endcase
        end
    end

    // Plane addresses 0,1,2,3,4 contain 0,dx,dy,dx+dy,biased origin.
    // Signed eighth-dot deltas use the top bit with weight -1.
    // Each following step shifts that weight left. Dropping repeated
    // copies of the sign does not change the dot product.
    wire valid, ok;
    assign discard=reset || (ce && (clear || start || start_row));
    assign advance=ce && loaded && (!valid || step);
    reg signed [14:0] anchor_x,anchor_y;
    reg [14:0] ix,iy;
    reg [3:0] bits;
    reg sending,sign_digit;
    wire [14:0] start_x={2'b00,first_x,3'b0}-15'(anchor_x);
    wire [14:0] start_y={3'b000,first_y,3'b0}-15'(anchor_y);
    wire narrow=((&start_x[14:9]) || !(|start_x[14:9])) &&
                ((&start_y[14:9]) || !(|start_y[14:9]));
    always @(posedge clk) begin
        if(ce && start) begin anchor_x<={x0,phase0[5:3]}; anchor_y<={y0,phase0[2:0]}; end
        if(discard) begin
            ix<=narrow ? start_x<<5 : start_x;
            iy<=narrow ? start_y<<5 : start_y;
            bits<=narrow ? 10 : 15;
            sending<=0; sign_digit<=1;
        end else if(advance) begin
            sign_digit<=0;
            ix<=ix<<1; iy<=iy<<1;
            if(bits!=0) bits<=bits-1'b1;
            else sending<=1;
        end
    end
    assign fetch=discard ? {1'b0,start_y[14],start_x[14]} :
                     bits==0 ? 3'd1 : bits==1 ? 3'd4 : {1'b0,iy[13],ix[13]};
    wire zero=state==INIT;
    wire save=state==STORE_XY || (state==STORE && (op==9 || op==11 || op==13));
    wire [2:0] target=zero ? 3'd0 : state==STORE_XY ? 3'd3 :
                      op==9 ? 3'd1 : op==11 ? 3'd2 : 3'd4;
    // Each plane is 40 bits in an M10K and 3 bits in a small MLAB.
    // Keep their address, write and output enables identical.
    // Hold each synchronous RAM's output when its row is stalled.
    // Prime both planes on the last cycle of setup. A new row or
    // discard still has priority over a retained warm-up address.
    reg [42:0] c0,c1;
    wire prime=ce && state==STORE && op==13 && lane==2;
    wire [2:0] address=(discard || advance) ? fetch : row_address;
    (* ramstyle="M10K, no_rw_check" *) reg [39:0] coeff0_lo[0:7];
    (* ramstyle="MLAB, no_rw_check" *) reg [2:0] coeff0_hi[0:7];
    (* ramstyle="M10K, no_rw_check" *) reg [39:0] coeff1_lo[0:7];
    (* ramstyle="MLAB, no_rw_check" *) reg [2:0] coeff1_hi[0:7];
    always @(posedge clk) begin
        if(ce && (zero || (save && lane==0))) begin
            coeff0_lo[target]<=acc[39:0];
            coeff0_hi[target]<=acc[42:40];
        end
        if(ce && (zero || (save && lane==1))) begin
            coeff1_lo[target]<=acc[39:0];
            coeff1_hi[target]<=acc[42:40];
        end
        if(discard || advance) row_address<=fetch;
        if(discard || advance || prime) begin
            c0<={coeff0_hi[address],coeff0_lo[address]};
            c1<={coeff1_hi[address],coeff1_lo[address]};
        end
    end
    wire [42:0] dot[0:2],data[0:2];
    assign data[0]=c0;
    assign data[1]=c1;
    assign data[2]=operand[42:0];
    genvar p;
    generate for(p=0;p<3;p=p+1) begin: components
        reg [42:0] value;
        wire [42:0] addend=(sending ? data[p]<<3 : data[p]) ^ {43{sign_digit}};
        always @(posedge clk) begin
            if(discard) value<=0;
            // The first column subtracts its coefficient. The rest
            // add, followed by the origin and whole-pixel x steps.
            else if(advance) value<=(bits==0 ? value : value<<1)+addend+43'(sign_digit);
        end
        assign dot[p]=value;
    end endgenerate

    // At W < 256, a one-unit error in the rounded denominator can
    // amplify to multiple texels. Let the affine renderer handle it.
    wire safe = dot[0][42:35]==0 && (|dot[0][34:23]);
    psx_uv_ratio ratio(.clk(clk),.reset(discard),.ce(advance),
        .in_valid(sending),.nu(dot[1][42:15]),.nv(dot[2][42:15]),
        .w(safe ? dot[0][34:15] : 20'd0),
        .out_valid(valid),.out_ok(ok),.u(u),.v(v));
    assign hold = loaded && !valid;
    assign use_uv = loaded && ok;
endmodule
