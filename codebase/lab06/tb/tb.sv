`timescale 1ns/1ps
module tb;
    bit SYSCLK,RST_B,WR_EN,RD_EN;
    bit [7:0] FIFO_IN;
    wire EMPTY,FULL;
    wire [7:0] FIFO_OUT;
    FIFO dut(.*);
    reg [7:0] q[$];
    reg [7:0] expected=0;
    integer checks=0;
`ifdef COURSE
    wire e,f;
    wire [7:0] data;
    FIFO_GOLDEN model(.EMPTY(e),.FULL(f),.FIFO_OUT(data),.*);
`endif
    always #5 SYSCLK=!SYSCLK;
    task automatic tick(input bit wr,rd,input [7:0] word);
        integer n;
        @(negedge SYSCLK);
        WR_EN=wr; RD_EN=rd; FIFO_IN=word;
        n=q.size();
        if (rd && n>0) expected=q.pop_front();
        if (wr && n<4) q.push_back(word);
        @(posedge SYSCLK); #2;
        if ({EMPTY,FULL,FIFO_OUT}!=={q.size()==0,q.size()==4,expected})
            $fatal(1,"FIFO cycle=%d size=%d read=%h expected=%h",checks,q.size(),FIFO_OUT,expected);
`ifdef COURSE
        if ({e,f,data}!=={EMPTY,FULL,FIFO_OUT}) $fatal(1,"reference mismatch %d",checks);
`endif
        checks++;
    endtask
    initial begin
        $dumpfile("wave.vcd"); $dumpvars(0,tb);
        #8 RST_B=1;
        tick(0,1,0); tick(1,1,1);
        for(integer i=2;i<=4;i++) tick(1,0,i);
        tick(1,0,99); tick(1,1,100);
        for(integer i=5;i<17;i++) tick(1,1,i);
        repeat(4) tick(0,1,0);
        tick(1,0,42);
        #1 RST_B=0; #2;
        if ({EMPTY,FULL,FIFO_OUT}!==10'h200) $fatal(1,"async reset");
        $display("PASS cycles=%0d plus nonempty reset",checks);
        $finish;
    end
endmodule
