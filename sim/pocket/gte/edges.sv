// SPDX-License-Identifier: GPL-2.0-only
module edges;
    reg clk=0, reset=1, start=0, ready=0;
    reg signed [14:0] x0,y0,x1,y1,x2,y2;
    wire valid,idle;
    wire [8:0] row;
    wire [10:0] first,limit;
    psx_phase_rows dut(.*);

    integer fd,n,remaining,y,l,r,cycles;
    integer items=0,spans=0,dots=0,stalls=0;
    task tick;
        begin #1;clk=1;#1;clk=0;#1; end
    endtask

    initial begin
        tick;
        reset=0;
        // Leave a nonempty row pending, then interrupt this draw on restart.
        x0=0;y0=0;x1=800;y1=0;x2=0;y2=800;
        start=1;tick;start=0;
        for(cycles=0;cycles<200 && !valid;cycles=cycles+1)tick;
        if(valid!==1)$fatal(1,"missing initial row");
        fd=$fopen("vectors.txt","r");
        if(!fd)$fatal(1,"missing vectors");
        n=$fscanf(fd,"%d %d %d %d %d %d %d",x0,y0,x1,y1,x2,y2,remaining);
        while(n==7)begin
            start=1;tick;start=0;
            if(valid!==0)$fatal(1,"wrong span after restart");
            {x0,y0,x1,y1,x2,y2}='x;
            for(cycles=0;cycles<4096 && idle!==1;cycles=cycles+1)begin
                ready=1;
                if(valid===1)begin
                    if(remaining<=0 || $fscanf(fd,"%d %d %d",y,l,r)!=3)$fatal(1,"wrong span count");
                    if(spans%7==0)begin
                        ready=0;
                        repeat(4)begin
                            tick;
                            if(valid!==1 || row!==y || first!==l || limit!==r)
                                $fatal(1,"wrong span during stall");
                            stalls=stalls+1;
                        end
                        ready=1;
                    end
                    if(row!==y || first!==l || limit!==r)
                        $fatal(1,"wrong span at %0d, got %0d:[%0d,%0d) want %0d:[%0d,%0d)",
                               items,row,first,limit,y,l,r);
                    spans=spans+1;
                    dots=dots+limit-first;
                    remaining=remaining-1;
                end
                tick;
            end
            if(idle!==1 || valid!==0 || remaining!=0)$fatal(1,"wrong span count at %0d",items);
            items=items+1;
            n=$fscanf(fd,"%d %d %d %d %d %d %d",x0,y0,x1,y1,x2,y2,remaining);
        end
        if(!$feof(fd) || !items || !stalls)$fatal(1,"incomplete vector file");
        $display("PASS %0d triangles %0d rows %0d dots %0d stalled clocks",items,spans,dots,stalls);
        $finish;
    end
endmodule
