`timescale 1ns/1ps
module tb;
    bit SYSCLK,RST_B,PSEL,PENABLE,PWRITE;
    bit [4:0] PADDR;
    bit [31:0] PWDATA;
    wire [31:0] PRDATA;
    wire INT_B;
    APB_BUS dut(.*);
`ifdef COURSE
    wire [31:0] ref_data;
    wire ref_irq;
    APB_BUS_GOLDEN model(.PRDATA(ref_data),.INT_B(ref_irq),.*);
`endif
    always #20 SYSCLK=!SYSCLK;
    task automatic access(input bit wr,input [4:0] addr,input [31:0] word);
        @(negedge SYSCLK);
        PSEL=1; PWRITE=wr; PADDR=addr; PWDATA=word;
        @(negedge SYSCLK); PENABLE=1;
        @(posedge SYSCLK);
        if (!wr && PRDATA!==word) $fatal(1,"read %d got %h expected %h",addr,PRDATA,word);
`ifdef COURSE
        if (!wr && ref_data!==word) $fatal(1,"reference read %h",ref_data);
`endif
        #1; PSEL=0; PENABLE=0;
    endtask
    initial begin
        $dumpfile("wave.vcd"); $dumpvars(0,tb);
        #30 RST_B=1;
        access(0,0,0); access(0,1,'1);
        access(1,1,3); access(0,1,3); access(1,0,6);
        repeat(3) begin
            @(posedge SYSCLK); #1;
            if(INT_B!==1) $fatal(1,"early interrupt");
        end
        @(posedge SYSCLK); #1;
        if(INT_B!==0) $fatal(1,"interrupt missing");
        access(1,0,8);
        if(INT_B!==1) $fatal(1,"clear failed");
        access(1,1,1); access(1,0,6);
        access(1,0,14); // second edge collides with count == 1
        if(INT_B!==1) $fatal(1,"clear must dominate");
`ifdef COURSE
        #3;
        $display("clear collision t=%0d DUT=%b ref=%b",$time,INT_B,ref_irq);
`endif
        access(1,0,2);
        repeat(4) @(posedge SYSCLK);
        if(INT_B!==1) $fatal(1,"masked interrupt");
        access(1,0,0);
        @(posedge SYSCLK); #2;
        if (dut.count!==0) $fatal(1,"stop");
        access(1,0,6);
        repeat (2) @(posedge SYSCLK);
        #2;
        if (INT_B!==0) $fatal(1,"restart");
        $display("PASS stop and restart");
        $display("PASS reset, period, readback, interrupt, clear collision, mask");
        $finish;
    end
endmodule
