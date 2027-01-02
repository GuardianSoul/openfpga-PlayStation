// SPDX-License-Identifier: GPL-2.0-only
// Exercise the production sampler, early eligibility and both quad halves.
module bench;
   reg clk=0, reset=0, ce=1, clear=0, launch=0, enabled=1;
   reg quad=0, second=0, load_pos=0;
   reg [1:0] corner=0;
   reg [15:0] fifo_depth=0;
   reg [10:0] gate_x=0, gate_y=0;
   wire eligible, busy, hold, use_uv;
   wire [7:0] u,v;
   psx_vertex_sampler dut(
       .x0(12'd0),.y0(12'd0),.ex1(13'd32),.ey1(13'd0),.ex2(13'd0),.ey2(13'd32),
       .uv0(16'd0),.uv1(16'd32),.uv2(16'h2000),
       .start_row(1'b0),.step(1'b0),.first_x(10'd0),.first_y(9'd0),.span_take(1'b0),.span_mode(),.span_valid(),.span_idle(),.span_first(),.span_limit(),.span_row(),.*);
   integer x[0:3],y[0:3],z[0:3];
   integer commands=0,passed=0,halves=0,stopped=0;
   function automatic integer distance(input integer a,input integer b);
       distance=a>b ? a-b : b-a;
   endfunction
   task automatic tick;
       #1 clk=1; #1 clk=0; #1;
   endtask
   task automatic check_primitive(input integer n, input integer manual);
       integer i,j,ax,ay,az;
       reg want, valid;
       begin
           quad=n==4;
           second=0; launch=0; clear=0; ce=1;
           ax=0;ay=0;az=0;valid=enabled;
           for(i=0;i<n;i=i+1) begin
               if(x[i]<-1024||x[i]>1023||y[i]<-1024||y[i]>1023||z[i]<0||z[i]>1023)
                   $fatal(1,"invalid synthetic input");
               if(distance(x[i],x[0])>ax)ax=distance(x[i],x[0]);
               if(distance(y[i],y[0])>ay)ay=distance(y[i],y[0]);
               if(distance(z[i],z[0])>az)az=distance(z[i],z[0]);
               if(z[i]==1022)valid=0; // reserved depth code
               // The ignored pos would force an excessive spread if sampled.
               ce=0;load_pos=1;corner=i[1:0];gate_x=-1024;gate_y=1023;fifo_depth=1;tick;
               ce=1;gate_x=x[i][10:0];gate_y=y[i][10:0];fifo_depth={6'b010111,z[i][9:0]^10'd1022};tick;
               load_pos=0;gate_x=1023;gate_y=-1024;fifo_depth=0;tick;
           end
           want=valid && ax>=3 && ay>=3 && (ax>=12 || ay>=12) && az>=3;
           if(manual>=0 && want!==manual[0])$fatal(1,"bad synthetic oracle");
           commands=commands+1;
           if(want)passed=passed+1;
           for(j=0;j<n-2;j=j+1) begin
               // Native ISSUE clears setup between halves. All gate flags must survive.
               clear=1; tick; clear=0; second=j[0]; tick;
               if(eligible!==want || busy || hold || use_uv)$fatal(1,"eligibility or clear");
               launch=1; ce=0; tick;
               if(eligible!==want || busy)$fatal(1,"paused launch");
               ce=1; tick; launch=0;
               if(busy!==want || eligible!==want)$fatal(1,"wrong launch or extra cycle");
               if(!want)stopped=stopped+1;
               halves=halves+1;
           end
           clear=1; tick; clear=0;
       end
   endtask
   integer i,r,seed=33551;
   initial begin
       reset=1;ce=0;tick;reset=0;ce=1;
       for(i=0;i<4;i=i+1)begin x[i]=0;y[i]=0;z[i]=130;end
       x[1]=11;y[2]=3;z[1]=133;check_primitive(3,0);
       x[1]=12;check_primitive(3,1);
       x[1]=-12;y[2]=-3;z[1]=127;check_primitive(3,1);
       y[2]=-2;check_primitive(3,0);
       y[2]=-3;z[1]=128;check_primitive(3,0);
       x[1]=3;y[2]=12;z[3]=127;check_primitive(4,1);
       z[3]=1022;check_primitive(4,0); // absent fourth vertex masks both halves
       z[1]=130;z[3]=130;check_primitive(4,0);
       z[3]=133;x[1]=1;x[3]=3;check_primitive(4,1); // only last supplies X and Z
       enabled=0;check_primitive(4,0);enabled=1;
       x[0]=-1024;x[1]=1023;y[0]=1023;y[1]=-1024;z[0]=0;z[1]=1023;check_primitive(3,1);
       x[0]=1023;x[1]=-1024;y[0]=-1024;y[1]=1023;z[0]=1023;z[1]=0;check_primitive(3,1);
       for(r=0;r<1536;r=r+1)begin
           for(i=0;i<4;i=i+1)begin
               x[i]=($random(seed)%17);
               y[i]=($random(seed)%17);
               z[i]=128+($random(seed)%5);
           end
           if((r%13)==0)z[r%3]=1022;
           if((r%17)==0)begin x[0]=-1000;y[0]=1010;end
           check_primitive(3+(r&1),-1);
       end
       reset=1; ce=0; tick;
       if(eligible!==0 || busy!==0 || dut.gate_keep!==0)$fatal(1,"reset");
       $display("PASS commands=%0d eligible=%0d launches_checked=%0d affine=%0d",commands,passed,halves,stopped);
       $finish;
   end
endmodule
