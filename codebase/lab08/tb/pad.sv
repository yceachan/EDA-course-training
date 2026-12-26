`timescale 1ns/1ps
module tb;
  reg release_bus=1, external_low=0, pullup_on=0;
  tri SDA;
  wire sense;
  assign (pull1,highz0) SDA = pullup_on;
  assign SDA = external_low ? 1'b0 : 1'bz;
  i2c_gpio dut (release_bus, SDA, sense);
  task check(input reg expected);
    #10;
    $display("OE_N=%b external_low=%b pullup=%b SDA=%b IN=%b",release_bus,external_low,pullup_on,SDA,sense);
    if (SDA!==expected || (expected!==1'bz && sense!==expected)) $fatal(1,"bad bus");
  endtask
  initial begin
    check(1'bz);
    pullup_on=1; check(1);
    release_bus=0; check(0);
    release_bus=1; external_low=1; check(0);
    external_low=0; check(1);
    $display("PASS");
    $finish;
  end
endmodule
