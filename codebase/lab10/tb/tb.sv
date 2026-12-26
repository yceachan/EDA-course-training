`timescale 1ns/1ps
module tb;
    bit clk, rst_n, mode, in_ready, inA, inB;
    wire out_ready, sum_out, carry;
    mac16 dut(.*);
    always #0.5 clk = !clk;

    logic [15:0] a[0:5], b[0:5];
    logic [63:0] expected[0:5], product[0:5];
    bit sticky;
    integer cycle, first, rx, idx, complete, peak;
    reg [23:0] word;
    task automatic tick(input integer group_no, input integer k);
        @(negedge clk);
        in_ready = (k>=0);
        inA = in_ready ? a[group_no][k] : 0;
        inB = in_ready ? b[group_no][k] : 0;
        @(posedge clk);
        if (dut.push && dut.used==2 && !dut.pop) $fatal(1,"queue overflow");
        #0.1;
        cycle++;
        if (dut.used > peak) peak = dut.used;
        if (k==0) begin
            sticky |= expected[group_no] > 64'hffffff;
            $display("input %0d end=%0d expected=%0d carry=%b queued=%0d",
                group_no+1,cycle,expected[group_no],sticky,dut.used);
        end
        if (carry !== sticky) $fatal(1,"carry at %0d",cycle);
        if (out_ready===1'b1) begin
            if (idx>=6) $fatal(1,"extra result");
            if (rx==0) first=cycle;
            word={word[22:0],sum_out};
            if (sum_out!==expected[idx][23-rx]) $fatal(1,"wrong bit group=%0d bit=%0d",idx+1,rx);
            rx++;
            if (rx==24) begin
                $display("output %0d cycles=%0d..%0d word=%06h",idx+1,first,cycle,word);
                complete++; idx++; rx=0;
            end
        end else if ({out_ready,sum_out}!==2'b00 || rx) $fatal(1,"idle or gap at %0d",cycle);
    endtask

    task automatic run(input integer scenario);
        $display("CASE %0d",scenario);
        if (scenario!=0) @(negedge clk);
        rst_n=0; in_ready=0; mode=(scenario==1);
        repeat(2) @(posedge clk);
        #0.1;
        if ({out_ready,sum_out,carry}!==0) $fatal(1,"reset");
        rst_n=1;
        cycle=0; idx=0; rx=0; complete=0; sticky=0; peak=0;
        for (integer i=0;i<6;i++) begin
            if (i==3 && scenario>=2) begin
                if (scenario==3)
                    while (complete<3 && cycle<125) tick(0,-1);
                $display("switch after=%0d sent=%0d partial=%0d waiting=%0d",cycle,complete,rx,dut.used);
                if (scenario==2 && (complete!=1 || rx!=8 || dut.used!=1)) $fatal(1,"unexpected truncation");
                if (scenario==3 && complete!=3) $fatal(1,"drain timeout");
                mode=1; sticky=0; rx=0; idx=3;
                tick(0,-1);
                if ({out_ready,sum_out,carry,dut.used,dut.left,dut.history}!==0) $fatal(1,"switch");
            end
            product[i]=a[i]*b[i];
            expected[i]=product[i];
            if (i!=0 && !(i==3 && scenario>=2))
                expected[i]+=mode ? expected[i-1] : product[i-1];
            for(integer k=15;k>=0;k--) tick(i,k);
            if (scenario==1 && i<5) repeat(i+1) tick(0,-1);
        end
        repeat(100) tick(0,-1);
        $display("complete=%0d peak_waiting=%0d",complete,peak);
        if (idx!=6 || rx || dut.used!=0) $fatal(1,"Simulation Failed: timeout");
        if (scenario==2 && complete==4)
            $display("Simulation Failed: six-word criterion timed out, groups 2 and 3 flushed as specified");
        else if (complete==6) $display("Simulation Passed");
        else $fatal(1,"Simulation Failed: wrong count");
    endtask

    initial begin
        $dumpfile("wave.vcd"); $dumpvars(0,tb);
        a[0]=2; a[1]=8; a[2]=14; a[3]=116; a[4]=1546; a[5]=20698;
        b[0]=6; b[1]=30; b[2]=71; b[3]=828; b[4]=1152; b[5]=728;
        for (integer s=0;s<4;s++) run(s);
        $finish;
    end
endmodule
