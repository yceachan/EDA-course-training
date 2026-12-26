`timescale 1ns/1ps
module i2c_gpio(input oe_n, inout pin, output sense);
  sky130_fd_io__top_gpiov2 pad (
    .PAD(pin), .IN(sense), .OUT(1'b0), .OE_N(oe_n), .DM(3'b100),
    .INP_DIS(1'b0), .IB_MODE_SEL(1'b0), .VTRIP_SEL(1'b0), .SLOW(1'b0),
    .HLD_H_N(1'b1), .HLD_OVR(1'b0), .ENABLE_H(1'b1), .ENABLE_INP_H(1'b0),
    .ENABLE_VDDA_H(1'b1), .ENABLE_VSWITCH_H(1'b1), .ENABLE_VDDIO(1'b1),
    .ANALOG_EN(1'b0), .ANALOG_SEL(1'b0), .ANALOG_POL(1'b0)
  );
endmodule

// sda_out is high when the slave releases the bus. OE_N=0 only drives low.
module i2c_chip(input clk, rst_n, scl, inout SDA);
  wire clock, reset_n, scl_in, sda_in, sda_out;
  i2c_gpio clock_pad (1'b1, clk, clock);
  i2c_gpio reset_pad (1'b1, rst_n, reset_n);
  i2c_gpio scl_pad (1'b1, scl, scl_in);
  i2c_gpio sda_pad (sda_out, SDA, sda_in);
  i2c_slave dut (.clk(clock), .rst_n(reset_n), .scl(scl_in),
                 .sda(sda_in), .sda_out(sda_out), .link_out());
endmodule
