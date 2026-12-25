`timescale 1ns/1ps
module TIMER (
    input wire SYSCLK, RST_B, START,
    input wire [2:0] TIME_MIN,
    input wire [5:0] TIME_SEC,
    output reg [2:0] MINUTE,
    output reg [5:0] SECOND,
    output wire TIME_UP
);
    reg running;
    wire active = START || running;
    wire at_target = {MINUTE, SECOND} == {TIME_MIN, TIME_SEC};

    // Zero duration must respond while START is high, before the first tick.
    assign TIME_UP = RST_B && active && at_target;

    always @(posedge SYSCLK or negedge RST_B) begin
        if (!RST_B) begin
            running <= 1'b0;
            MINUTE <= 3'd0;
            SECOND <= 6'd0;
        end else begin
            running <= active && !at_target;
            if (active && !at_target) begin
                if (SECOND == 6'd59) begin
                    MINUTE <= MINUTE + 1'b1;
                    SECOND <= 6'd0;
                end else begin
                    SECOND <= SECOND + 1'b1;
                end
            end
        end
    end
endmodule
