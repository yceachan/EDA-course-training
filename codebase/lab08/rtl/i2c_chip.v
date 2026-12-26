`timescale 1ns/1ps
// ICsprout55 55nm 3.3V GPIO open-drain wrapper:
// A=0, OE=~oe_n pulls PAD low when oe_n=0 and releases PAD to high-Z when oe_n=1.
module i2c_gpio(input oe_n, inout pin, output sense);
  PDBSDU pad (
    .PAD(pin), .C(sense), .A(1'b0), .OE(~oe_n),
    .IE(1'b1), .PU(1'b0), .PD(1'b0), .ST(1'b1),
    .S0(1'b1), .S1(1'b1), .S2(1'b1)
  );
endmodule

// sda_out is high when the slave releases the bus. OE=1 (sda_out=0) pulls SDA low.
module i2c_chip(input clk, rst_n, scl, inout SDA);
  wire clock, reset_n, scl_in, sda_in, sda_out;
  PDISDU clock_pad (.PAD(clk),   .C(clock),   .IE(1'b1), .PU(1'b0), .PD(1'b0), .ST(1'b1));
  PDISDU reset_pad (.PAD(rst_n), .C(reset_n), .IE(1'b1), .PU(1'b0), .PD(1'b0), .ST(1'b1));
  PDISDU scl_pad   (.PAD(scl),   .C(scl_in),  .IE(1'b1), .PU(1'b0), .PD(1'b0), .ST(1'b1));
  i2c_gpio sda_pad (sda_out, SDA, sda_in);
  i2c_slave dut (.clk(clock), .rst_n(reset_n), .scl(scl_in),
                 .sda(sda_in), .sda_out(sda_out), .link_out());
endmodule
