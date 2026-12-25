`timescale 1ns/1ps
module video_tb;
    bit sys_clk,sys_rst_n;
    wire tmds_clk_n,tmds_clk_p;
    wire [2:0] tmds_data_n,tmds_data_p;
    video_bd dut(.*);
    always #10 sys_clk=~sys_clk;
    integer serial=0, edges=0, changes=0;
    always @(posedge dut.pll_clk_out2) serial++;
    always @(posedge tmds_clk_p) edges++;
    always @(tmds_data_p) changes++;
    initial begin
        #50000 $fatal(1,"clock timeout");
    end
    initial begin
        #300 sys_rst_n=1;
        wait(dut.gen_rst_n===1);
        repeat(100) @(negedge dut.pll_clk_out1);
        serial=0; edges=0; changes=0;
        repeat(1650) @(negedge dut.pll_clk_out1);
        $display("line pixels=1650 serial=%0d clock=%0d data changes=%0d",serial,edges,changes);
        if(serial!=8250 || edges!=1650 || changes==0) $fatal(1,"TMDS inactive or incorrect ratio");
        $display("PASS board clocks and TMDS activity");
        $finish;
    end
endmodule
