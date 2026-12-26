`timescale 1ns/1ps
module mac16(input clk, rst_n, mode, in_ready, inA, inB,
             output reg sum_out, out_ready, carry);
    reg mode_q;
    reg [14:0] a, b;
    reg [3:0] bits_in;
    reg [34:0] history; // six unsigned products fit in 35 bits
    wire [31:0] product = {a,inA} * {b,inB};
    wire [34:0] total = history + {3'd0,product};

    // Up to two waiting words in addition to the word on the wire.
    reg [23:0] fifo [0:1];
    reg rd, wr;
    reg [1:0] used;
    reg [22:0] tx;
    reg [4:0] left;
    wire mode_change = mode != mode_q;
    wire push = !mode_change && in_ready && bits_in == 15;
    wire pop = left == 0 && used != 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mode_q <= 0;
            a <= 0; b <= 0; bits_in <= 0;
            history <= 0; carry <= 0;
            rd <= 0; wr <= 0; used <= 0;
            fifo[0] <= 0; fifo[1] <= 0;
            tx <= 0; left <= 0; sum_out <= 0; out_ready <= 0;
        end else begin
            mode_q <= mode;
            // Start a new arithmetic segment without interrupting committed words.
            if (mode_change) begin
                a <= {14'd0, in_ready && inA};
                b <= {14'd0, in_ready && inB};
                bits_in <= {3'd0, in_ready};
                history <= 0; carry <= 0;
            end else if (in_ready) begin
                a <= {a[13:0],inA};
                b <= {b[13:0],inB};
                bits_in <= bits_in + 1'b1;
            end
            if (push) begin
                history <= mode ? total : {3'd0,product};
                carry <= carry | (|total[34:24]);
                fifo[wr] <= total[23:0];
                wr <= ~wr;
            end
            if (push && !pop) used <= used + 1'b1;
            if (pop && !push) used <= used - 1'b1;

            out_ready <= pop || left != 0;
            if (pop) begin
                rd <= ~rd;
                {sum_out,tx} <= fifo[rd];
                left <= 23;
            end else if (left != 0) begin
                {sum_out,tx} <= {tx,1'b0};
                left <= left - 1'b1;
            end else sum_out <= 0;
        end
    end
endmodule
