`timescale 1ns/1ps
module color_bar(input pix_clk, rst_n, output reg [23:0] rgb, output de, hs, vs);
reg [10:0] x;
reg [9:0] y;
always @(posedge pix_clk or negedge rst_n)
    if (!rst_n) begin
        x <= 0;
        y <= 0;
    end else if (x == 1649) begin
        x <= 0;
        y <= y == 749 ? 0 : y + 1'b1;
    end else x <= x + 1'b1;

assign hs = x >= 1390 && x < 1430;
assign vs = y >= 725 && y < 730;
assign de = rst_n && x < 1280 && y < 720;
always @* begin
    if (!de)           rgb = 0;
    else if (x < 160)  rgb = 24'hffffff;
    else if (x < 320)  rgb = 24'hffff00;
    else if (x < 480)  rgb = 24'h00ffff;
    else if (x < 640)  rgb = 24'h00ff00;
    else if (x < 800)  rgb = 24'hff00ff;
    else if (x < 960)  rgb = 24'hff0000;
    else if (x < 1120) rgb = 24'h0000ff;
    else               rgb = 0;
end
endmodule
