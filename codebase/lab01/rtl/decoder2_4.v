`timescale 1ns/1ps
module decoder2_4(input [1:0] in, output [3:0] out);
assign out = {&in, in[1] & ~in[0], ~in[1] & in[0], ~|in};
endmodule
