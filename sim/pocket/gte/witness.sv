// SPDX-License-Identifier: GPL-2.0-only
// Verify projection at an interior sample in all six orders despite row restarts.
module witness;
  bit clk,reset,ce=1,clear,launch,enabled=1,quad,second,load_pos,start_row,step,span_take;
  reg [1:0] corner;
  reg [15:0] fifo_depth;
  reg [10:0] gate_x,gate_y;
  reg signed [11:0] x0,y0;
  reg signed [12:0] ex1,ey1,ex2,ey2;
  reg [15:0] uv0,uv1,uv2;
  reg [9:0] first_x; reg [8:0] first_y;
  wire eligible,busy,hold,use_uv,span_mode,span_valid,span_idle;
  wire [7:0] u,v;
  wire [10:0] span_first,span_limit;
  wire [8:0] span_row;
  psx_vertex_sampler dut(.*);
  task tick; begin #1; clk=1; #1;clk=0; #1; end endtask
  integer xx[0:2],yy[0:2],z[0:2],ph[0:2],uv[0:2];
  integer j,h,r,rot,t,s,which,ix,w,cn;
  function integer idx(input integer m);
    idx=(rot+(r==0?m:3-m))%3;
  endfunction
  initial begin
    xx[0]=5;yy[0]=5;z[0]=256;ph[0]=14;uv[0]='h0800;
    xx[1]=148;yy[1]=208;z[1]=640;ph[1]=10;uv[1]='h00ff;
    xx[2]=210;yy[2]=297;z[2]=0;ph[2]=57;uv[2]='hff08;
    reset=1;tick();reset=0;
    for(rot=0;rot<3;rot=rot+1) for(r=0;r<2;r=r+1)begin
      clear=1;tick();clear=0;
      for(j=0;j<3;j=j+1)begin
        ix=idx(j);
        gate_x=xx[ix];gate_y=yy[ix];corner=j;
        fifo_depth=(ph[ix]<<10)|(z[ix]^1022);
        load_pos=1;tick();
      end
      x0=xx[idx(0)];y0=yy[idx(0)];
      ex1=xx[idx(1)]-x0;ey1=yy[idx(1)]-y0;
      ex2=xx[idx(2)]-x0;ey2=yy[idx(2)]-y0;
      uv0=uv[idx(0)];uv1=uv[idx(1)];uv2=uv[idx(2)];
      if(eligible!==1)$fatal(1,"gate");
      load_pos=0;launch=1;tick();launch=0;
      if (rot==0 && r==0 && (dut.z[0]!==1024 || dut.z[1]!==8192 || dut.z[2]!==256)) $fatal(1,"depth");
      t=0;
      while(busy===1 && t<600) begin ce=(t%7)!=1;tick();t=t+1;end
      if (span_mode!==1 || dut.shader.reverse!==r[0] || dut.shader.determinant!==144)$fatal(1,"setup");
      span_take=1;t=0;
      while(!(span_valid && span_row==133) && t<700)begin
        ce=(t%3)!=1;tick();t=t+1;
      end
      if(t==700 || !(span_first<=95 && span_limit>95)) $fatal(1,"walker");
      ce=1;tick();span_take=0;
      for(h=0;h<=25;h=h+1) begin
        // Prior retained UV, in-flight ratio, interrupted signed digit sequence, immediate restart.
        first_x=xx[idx(0)];first_y=yy[idx(0)];start_row=1;tick();start_row=0;
        repeat(h) tick();
        first_x=95;first_y=133;start_row=1;ce=0;tick();ce=1;tick();start_row=0;
        first_x=123;first_y=38;w=-1;cn=0;
        if(hold!==1 || use_uv!==0)$fatal(1,"restart");
        for(t=0;t<50 && hold;t=t+1)begin
          ce=(t%3)!=2;
          if (dut.shader.sending && w==-1)w=dut.shader.dot[0]>>15;
          tick();cn=cn+ce;
        end
        if(cn!=24 || hold!==0)$fatal(1,"warmup");
        if(w!=278 || use_uv!==1 || u!==8 || v!==186)$fatal(1,"precise w=%d u=%d v=%d",w,u,v);

        if(h==0)$display("rot=%d reverse=%b width=%d W=%d use_uv=%b U=%d V=%d",rot,dut.shader.reverse,dut.shader.wd,w,use_uv,u,v);
        ce=1;
      end
    end
    $display("PASS all 6 orders x 26 restarts");
    $finish;
  end
endmodule
