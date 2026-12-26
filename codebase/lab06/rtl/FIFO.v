`timescale 1ns/1ps
module FIFO(input SYSCLK, RST_B, WR_EN, RD_EN, input [7:0] FIFO_IN,
            output EMPTY, FULL, output reg [7:0] FIFO_OUT);
    reg [7:0] data [0:3];
    reg [1:0] head, tail;
    reg [2:0] used;
    assign FULL = used == 4;
    assign EMPTY = used == 0;
    wire push = WR_EN && !FULL;
    wire pop = RD_EN && !EMPTY;

    // A reset invalidates all entries. Only occupied words are ever read.
    always @(posedge SYSCLK)
        if (push) data[tail] <= FIFO_IN;
    always @(posedge SYSCLK or negedge RST_B)
        if (!RST_B) begin
            head <= 0;
            tail <= 0;
            used <= 0;
            FIFO_OUT <= 0;
        end else begin
            if (pop) begin
                FIFO_OUT <= data[head];
                head <= head + 1'b1;
            end
            if (push) tail <= tail + 1'b1;
            if (push && !pop) used <= used + 1'b1;
            else if (pop && !push) used <= used - 1'b1;
        end
endmodule
