`timescale 1ns/1ps
module tb;
initial begin
    $dumpfile("wave.vcd");
    $dumpvars(0,tb);
end
bit pix_clk, rst_n;
wire [23:0] rgb;
wire de,hs,vs;
color_bar dut(.*);
always #6.734 pix_clk=~pix_clk;
localparam [191:0] palette=192'h000000_0000ff_ff0000_ff00ff_00ff00_00ffff_ffff00_ffffff;
integer i,x,y,active=0,hcount=0,vcount=0;
reg [23:0] expected;
initial begin
    repeat(3) @(negedge pix_clk);
    rst_n=1;
    for(i=0;i<=1650*750;i=i+1) begin
        #1;
        x=i%1650; y=i/1650%750;
        expected=(x<1280 && y<720) ? palette[(x/160)*24+:24] : 0;
        if ({de,hs,vs,rgb} !== {x<1280 && y<720,x>=1390 && x<1430,y>=725 && y<730,expected})
            $fatal(1,"x=%d y=%d rgb=%h expected=%h",x,y,rgb,expected);
        if(i<1650*750) begin
            active+=de; hcount+=hs; vcount+=vs;
        end
        @(negedge pix_clk);
    end
    $display("PASS active=%0d HS/line=%0d VS lines=%0d next=%h",active,hcount/750,vcount/1650,expected);
    $finish;
end
endmodule
