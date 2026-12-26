`timescale 1ns/1ps
module tb;
    bit SYSCLK,RST_B,IN_VALID;
    bit [1:0] MODE;
    bit [3:0] DATA_IN;
    wire OUT_VALID;
    wire [3:0] DATA_OUT;
    integer checks=0;
    SEQ_DETECTOR dut(.*);
`ifdef COURSE
    wire flag;
    wire [3:0] result;
    SEQ_DETECTOR_GOLDEN model(.OUT_VALID(flag),.DATA_OUT(result),.*);
`endif
    always #5 SYSCLK=!SYSCLK;
    task automatic send(input bit valid,input [1:0] mode,input [3:0] value,input bit hit);
        @(negedge SYSCLK);
        RST_B=1; IN_VALID=valid; MODE=mode; DATA_IN=value;
        @(posedge SYSCLK);
        if ({OUT_VALID,DATA_OUT}!=={hit,hit?value:4'd0}) $fatal(1,"sample %d",checks);
        checks++;
`ifdef COURSE
        if ({flag,result}!=={OUT_VALID,DATA_OUT}) begin
            $display("DIFF t=%0d valid=%b mode=%b value=%d DUT=%b/%h ref=%b/%h",
                     $time,valid,mode,value,OUT_VALID,DATA_OUT,flag,result);
            if (valid || !flag || result!==value) $fatal(1,"unexpected mismatch");
        end
`endif
    endtask
    initial begin
        $dumpfile("wave.vcd"); $dumpvars(0,tb);
        send(1,0,15,0); send(1,0,0,0); send(1,0,1,0);
        send(0,0,2,0); send(1,3,9,0); send(1,0,2,1); send(1,0,3,1);
        send(1,1,0,0); send(1,1,15,0); send(1,1,14,0); send(1,1,13,1);
        repeat (3) send(1,2,0,0);
        send(1,2,0,1);
        send(1,0,1,0); send(1,0,2,0); send(0,1,7,0);
        send(1,0,3,0); send(1,0,4,1);
        $display("PASS spec checks=%0d",checks);
        $finish;
    end
endmodule
