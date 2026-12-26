`timescale 1ns/1ps
module SEQ_DETECTOR(input SYSCLK, RST_B, IN_VALID, input [1:0] MODE,
                    input [3:0] DATA_IN, output OUT_VALID, output [3:0] DATA_OUT);
    reg [3:0] prev;
    reg [1:0] mode_q, length;
    wire valid = IN_VALID && MODE != 3;
    wire [3:0] delta = DATA_IN - prev;
    wire follows = MODE == mode_q &&
        ((MODE == 0 && delta == 1) || (MODE == 1 && delta == 15) ||
         (MODE == 2 && delta == 0));

    // Prior run length saturates at three. The current sample completes the window.
    assign OUT_VALID = valid && follows && length == 3;
    assign DATA_OUT = OUT_VALID ? DATA_IN : 0;
    always @(posedge SYSCLK or negedge RST_B)
        if (!RST_B) begin
            prev <= 0;
            mode_q <= 3;
            length <= 0;
        end else if (valid) begin
            prev <= DATA_IN;
            mode_q <= MODE;
            if (!follows) length <= 1;
            else if (length != 3) length <= length + 1'b1;
        end
endmodule
