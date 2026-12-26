`timescale 1ns/1ps
module tb;
initial begin
    $dumpfile("wave.vcd");
    $dumpvars(0,tb);
end
reg [1:0] in;
wire [3:0] out;
decoder2_4 dut(.*);
task check(input [1:0] code);
    in=code; #1;
    if (out !== (4'b1 << code)) $fatal(1,"in=%d out=%b",in,out);
    $display("%b -> %b",in,out);
endtask
initial begin
    check(0); check(3); check(1); check(2);
    $display("PASS 4 codes");
end
endmodule
