`timescale 1ns/1ps
// MSB-first online product. Appending bits a,b to prefixes A,B gives
// (2A+a)(2B+b) = 4AB + 2(aB+bA) + ab.
// The last bit reaches the CSA one clock after sampling. Commit follows
// ten clocks later, before another 16-bit group can finish.
module mac16(
    input  wire clk,
    input  wire rst_n,
    input  wire mode,
    input  wire in_ready,
    input  wire inA,
    input  wire inB,
    output reg  sum_out,
    output reg  out_ready,
    output reg  carry
);
    reg mode_q, mode_valid, seg_first;
    reg [1:0] seg_id;
    wire mode_chg_pin = mode_valid && (mode != mode_q);

    // Register the two cross terms from the prefixes before appending a,b.
    reg [14:0] a_reg, b_reg;
    reg [3:0] bits_in;
    reg [15:0] cross_a;
    reg [14:0] cross_b;
    reg valid, first_bit, group_done;
    wire last_bit = in_ready && !mode_chg_pin && (bits_in == 4'd15);

    // Prefixes up to 15 bits need 30 product bits. The final step uses all 32.
    reg [29:0] ps, pc;
    wire [31:0] op0 = {ps, 2'b00};
    wire [31:0] op1 = {pc, 2'b00};
    wire [31:0] op2 = {16'd0, cross_a};
    wire [31:0] op3 = {16'd0, cross_b, 1'b0};

    wire [31:0] csa_s1  = op0 ^ op1 ^ op2;
    wire [31:0] csa_c1  = {((op0[30:0] & op1[30:0]) | (op1[30:0] & op2[30:0]) | (op0[30:0] & op2[30:0])), 1'b0};
    wire [31:0] ps_next = csa_s1 ^ csa_c1 ^ op3;
    wire [31:0] pc_next = {((csa_s1[30:0] & csa_c1[30:0]) | (csa_c1[30:0] & op3[30:0]) | (csa_s1[30:0] & op3[30:0])), 1'b0};

    // A one-hot token advances from the first CPA nibble to commit.
    reg [10:1] step;
    reg        acc_mode, acc_first;
    reg  [1:0] acc_seg;
    reg [31:0] cpa_ps, cpa_pc;
    reg        cpa_c, acc_c;
    reg  [3:0] p_nib;
    reg [31:0] product, total;
    reg [34:0] acc_h_shift;    // Pre-gated history shift register
    reg [34:0] history;        // Six unsigned 16x16 products fit in 35 bits

    // Committed output queue (2 waiting words + 1 active TX word)
    reg [23:0] fifo [0:1];
    reg        rd, wr;
    reg  [1:0] used;
    reg [6:0] tx;
    reg [15:0] tail;
    reg  [4:0] left;
    reg        busy;

    wire [4:0] cpa_nib  = {1'b0, cpa_ps[3:0]} + {1'b0, cpa_pc[3:0]} + {4'd0, cpa_c};
    wire [4:0] acc_nib  = {1'b0, p_nib} + {1'b0, acc_h_shift[3:0]} + {4'd0, acc_c};
    wire [2:0] acc_top3 = acc_h_shift[2:0] + {2'd0, acc_c};

    wire push = step[10];
    wire pop = !busy && (used != 2'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mode_q      <= 1'b0;
            mode_valid  <= 1'b0;
            seg_id      <= 2'd0;
            seg_first   <= 1'b1;
            a_reg       <= 15'd0;
            b_reg       <= 15'd0;
            bits_in     <= 4'd0;
            cross_a     <= 16'd0;
            cross_b     <= 15'd0;
            valid       <= 1'b0;
            first_bit   <= 1'b0;
            group_done  <= 1'b0;
            ps          <= 30'd0;
            pc          <= 30'd0;

            step        <= 10'd0;
            acc_mode    <= 1'b0;
            acc_first   <= 1'b0;
            acc_seg     <= 2'd0;
            cpa_ps      <= 32'd0;
            cpa_pc      <= 32'd0;
            cpa_c       <= 1'b0;
            acc_c       <= 1'b0;
            p_nib       <= 4'd0;
            product     <= 32'd0;
            total       <= 32'd0;
            acc_h_shift <= 35'd0;
            history     <= 35'd0;

            carry       <= 1'b0;
            fifo[0]     <= 24'd0;
            fifo[1]     <= 24'd0;
            rd          <= 1'b0;
            wr          <= 1'b0;
            used        <= 2'd0;
            tx          <= 7'd0;
            tail        <= 16'd0;
            left        <= 5'd0;
            busy        <= 1'b0;
            sum_out     <= 1'b0;
            out_ready   <= 1'b0;
        end else begin
            // Input registration & segment tracking
            mode_q     <= mode;
            mode_valid <= mode_valid || in_ready;
            if (mode_chg_pin) begin
                seg_id    <= seg_id + 2'd1;
                seg_first <= 1'b1;
            end else if (group_done) begin
                seg_first <= 1'b0;
            end

            if (mode_chg_pin) begin
                bits_in <= {3'd0, in_ready};
                a_reg   <= {14'd0, in_ready && inA};
                b_reg   <= {14'd0, in_ready && inB};
            end else if (in_ready) begin
                bits_in <= bits_in + 4'd1;
                a_reg   <= last_bit ? 15'd0 : {a_reg[13:0], inA};
                b_reg   <= last_bit ? 15'd0 : {b_reg[13:0], inB};
            end
            if (in_ready) begin
                cross_a <= {inA ? b_reg : 15'd0, inA & inB};
                cross_b <= inB ? a_reg : 15'd0;
            end
            valid      <= in_ready;
            first_bit  <= mode_chg_pin || (bits_in == 0);
            group_done <= last_bit;

            // The first product is just a*b, even when changing mode mid-word.
            // Keep the first-bit select after the two compressors.
            if (valid && !group_done) begin
                ps <= first_bit ? {29'd0, cross_a[0]} : ps_next[29:0];
                pc <= first_bit ? 30'd0 : pc_next[29:0];
            end

            // There are at least 16 cycles between group_done pulses.
            step <= {step[9:1], group_done};
            if (group_done) begin
                acc_mode  <= mode_q;
                acc_first <= seg_first;
                acc_seg   <= seg_id;
                cpa_ps    <= ps_next;
                cpa_pc    <= pc_next;
            end else if (|step[7:1]) begin
                cpa_ps <= {4'd0, cpa_ps[31:4]};
                cpa_pc <= {4'd0, cpa_pc[31:4]};
            end
            cpa_c <= !group_done && cpa_nib[4];
            if (|step[8:1]) p_nib <= cpa_nib[3:0];

            // CPA runs on steps 1..8, accumulation on 2..9. By step 10
            // eight shifts have replaced every nibble of product and total.
            if (step[1])
                acc_h_shift <= acc_first ? 35'd0 : history;
            else if (|step[9:2])
                acc_h_shift <= {4'd0, acc_h_shift[34:4]};
            acc_c   <= !step[1] && acc_nib[4];
            // Two successive nibbles per byte, then stop clocking the byte.
            for (integer i = 0; i < 4; i = i + 1) begin
                if (|step[2*i+2+:2]) begin
                    product[8*i+:8] <= {p_nib, product[8*i+4+:4]};
                    total[8*i+:8]   <= {acc_nib[3:0], total[8*i+4+:4]};
                end
            end

            if (push) begin
                history  <= acc_mode ? {acc_top3, total} : {3'd0, product};
                fifo[wr] <= total[23:0];
                wr       <= ~wr;
            end

            // Carry clears immediately on pin mode toggle; commits only for active segment
            if (mode_chg_pin) begin
                carry <= 1'b0;
            end else if (push && (acc_seg == seg_id) && ((|total[31:24]) || (|acc_top3))) begin
                carry <= 1'b1;
            end

            if (push && !pop)      used <= used + 2'd1;
            else if (pop && !push) used <= used - 2'd1;

            // Output serializer
            out_ready <= pop || busy;
            busy <= pop || (busy && left != 5'd1);
            if (pop) begin
                rd            <= ~rd;
                {sum_out, tx, tail} <= fifo[rd];
                left          <= 5'd23;
            end else if (busy) begin
                if (left == 16 || left == 8) begin
                    {sum_out, tx} <= tail[15:8];
                    tail[15:8] <= tail[7:0];
                end else begin
                    {sum_out, tx} <= {tx, 1'b0};
                end
                left          <= left - 5'd1;
            end else begin
                sum_out <= 1'b0;
            end
        end
    end
endmodule
