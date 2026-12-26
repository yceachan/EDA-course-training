`timescale 1ns/1ps
// Bit-serial MSB-first MAC16 engineered for strict 1 GHz (1.0 ns) 3-corner (TT/SS/FF)
// 55 nm ASIC closure with ZERO timing exceptions (no multicycle/false paths):
// - Input boundary register isolates external 0.15 ns input delay from datapath.
// - Stage 0 (16 cycles): on-the-fly 4:2 carry-save recurrence
//     P_{k+1} = 4*P_k + 2*(inA*B_k + inB*A_k) + (inA & inB)
// - Backend (10 cycles within the 16-cycle inter-product window):
//     4-bit nibble-serial CPA + 4-bit shift-fed accumulator + incremental overflow flag.
// - Output TX: 24-bit MSB-first serializer from a 2-entry committed FIFO.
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
    // -------------------------------------------------------------------------
    // Input boundary register + immediate mode-change detection
    // -------------------------------------------------------------------------
    reg        mode_q, mode_valid;
    reg  [1:0] seg_id;

    reg        r_valid, r_a, r_b, r_mode, r_mode_chg;
    reg  [1:0] r_seg;

    wire mode_chg_pin = mode_valid && (mode != mode_q);
    wire [1:0] next_seg_id = mode_chg_pin ? (seg_id + 2'd1) : seg_id;

    // -------------------------------------------------------------------------
    // Stage 0: 16-cycle on-the-fly 4:2 CSA multiplier (FF-to-FF, zero input delay)
    // -------------------------------------------------------------------------
    reg        seg_first;
    reg [14:0] a_reg, b_reg;
    reg  [3:0] bits_in;
    reg        bits_zero;
    reg [29:0] ps, pc;

    wire start_fresh = r_mode_chg || bits_zero;
    wire [14:0] a_cur  = start_fresh ? 15'd0 : a_reg;
    wire [14:0] b_cur  = start_fresh ? 15'd0 : b_reg;
    wire [29:0] ps_cur = start_fresh ? 30'd0 : ps;
    wire [29:0] pc_cur = start_fresh ? 30'd0 : pc;

    wire [31:0] op0 = {ps_cur, 2'b00};
    wire [31:0] op1 = {pc_cur, 2'b00};
    wire [31:0] op2 = {16'd0, (r_a ? b_cur : 15'd0), (r_a & r_b)};
    wire [31:0] op3 = {16'd0, (r_b ? a_cur : 15'd0), 1'b0};

    wire [31:0] csa_s1  = op0 ^ op1 ^ op2;
    wire [31:0] csa_c1  = {((op0[30:0] & op1[30:0]) | (op1[30:0] & op2[30:0]) | (op0[30:0] & op2[30:0])), 1'b0};
    wire [31:0] ps_next = csa_s1 ^ csa_c1 ^ op3;
    wire [31:0] pc_next = {((csa_s1[30:0] & csa_c1[30:0]) | (csa_c1[30:0] & op3[30:0]) | (csa_s1[30:0] & op3[30:0])), 1'b0};

    wire group_done = !r_mode_chg && r_valid && (bits_in == 4'd15);

    // -------------------------------------------------------------------------
    // Backend: 10-cycle 4-bit nibble-serial CPA + 4-bit ACC (step 1..10)
    //   step 1   : CPA nib0 -> p_nib; load acc_h_shift
    //   step 2..7: CPA nib1..6; ACC nib0..5 -> t_low[23:0]
    //   step 8   : CPA nib7;    ACC nib6 -> t_hi[3:0], ovf_acc |= |acc_nib
    //   step 9   :              ACC nib7 -> t_hi[7:4], ovf_acc |= |acc_nib
    //   step 10  :              ACC top3 (3-bit inc) -> commit history, FIFO, carry
    // -------------------------------------------------------------------------
    reg  [3:0] step;
    reg        acc_mode, acc_first;
    reg  [1:0] acc_seg;
    reg [31:0] cpa_ps, cpa_pc;
    reg        cpa_c, acc_c;
    reg  [3:0] p_nib;
    reg [27:0] p_low;          // Lower 7 nibbles of product
    reg [23:0] t_low;          // Lower 6 nibbles (24 bits) of sum
    reg  [7:0] t_hi;           // Bits [31:24] of sum
    reg        ovf_acc;        // Incremental OR of sum bits [31:24]
    reg [34:0] acc_h_shift;    // Pre-gated history shift register
    reg [34:0] history;        // Six unsigned 16x16 products fit in 35 bits

    // Committed output queue (2 waiting words + 1 active TX word)
    reg [23:0] fifo [0:1];
    reg        rd, wr;
    reg  [1:0] used;
    reg [22:0] tx;
    reg  [4:0] left;

    wire [4:0] cpa_nib  = {1'b0, cpa_ps[3:0]} + {1'b0, cpa_pc[3:0]} + {4'd0, cpa_c};
    wire [4:0] acc_nib  = {1'b0, p_nib} + {1'b0, acc_h_shift[3:0]} + {4'd0, acc_c};
    wire [2:0] acc_top3 = acc_h_shift[2:0] + {2'd0, acc_c};

    wire push = (step == 4'd10);
    wire pop  = (left == 5'd0) && (used != 2'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mode_q      <= 1'b0;
            mode_valid  <= 1'b0;
            seg_id      <= 2'd0;
            r_valid     <= 1'b0;
            r_a         <= 1'b0;
            r_b         <= 1'b0;
            r_mode      <= 1'b0;
            r_mode_chg  <= 1'b0;
            r_seg       <= 2'd0;

            seg_first   <= 1'b1;
            a_reg       <= 15'd0;
            b_reg       <= 15'd0;
            bits_in     <= 4'd0;
            bits_zero   <= 1'b1;
            ps          <= 30'd0;
            pc          <= 30'd0;

            step        <= 4'd0;
            acc_mode    <= 1'b0;
            acc_first   <= 1'b0;
            acc_seg     <= 2'd0;
            cpa_ps      <= 32'd0;
            cpa_pc      <= 32'd0;
            cpa_c       <= 1'b0;
            acc_c       <= 1'b0;
            p_nib       <= 4'd0;
            p_low       <= 28'd0;
            t_low       <= 24'd0;
            t_hi        <= 8'd0;
            ovf_acc     <= 1'b0;
            acc_h_shift <= 35'd0;
            history     <= 35'd0;

            carry       <= 1'b0;
            fifo[0]     <= 24'd0;
            fifo[1]     <= 24'd0;
            rd          <= 1'b0;
            wr          <= 1'b0;
            used        <= 2'd0;
            tx          <= 23'd0;
            left        <= 5'd0;
            sum_out     <= 1'b0;
            out_ready   <= 1'b0;
        end else begin
            // Input registration & segment tracking
            mode_q     <= mode;
            mode_valid <= mode_valid || in_ready;
            seg_id     <= next_seg_id;

            r_valid    <= in_ready;
            r_a        <= inA;
            r_b        <= inB;
            r_mode     <= mode;
            r_mode_chg <= mode_chg_pin;
            r_seg      <= next_seg_id;

            // Stage 0: input shift and on-the-fly CSA multiplication
            if (r_mode_chg) begin
                seg_first <= 1'b1;
                if (r_valid) begin
                    a_reg     <= {14'd0, r_a};
                    b_reg     <= {14'd0, r_b};
                    bits_in   <= 4'd1;
                    bits_zero <= 1'b0;
                    ps        <= ps_next[29:0];
                    pc        <= pc_next[29:0];
                end else begin
                    a_reg     <= 15'd0;
                    b_reg     <= 15'd0;
                    bits_in   <= 4'd0;
                    bits_zero <= 1'b1;
                    ps        <= 30'd0;
                    pc        <= 30'd0;
                end
            end else if (r_valid) begin
                if (bits_in == 4'd15) begin
                    a_reg     <= 15'd0;
                    b_reg     <= 15'd0;
                    bits_in   <= 4'd0;
                    bits_zero <= 1'b1;
                    ps        <= 30'd0;
                    pc        <= 30'd0;
                    seg_first <= 1'b0;
                end else begin
                    a_reg     <= {a_cur[13:0], r_a};
                    b_reg     <= {b_cur[13:0], r_b};
                    bits_in   <= bits_in + 4'd1;
                    bits_zero <= 1'b0;
                    ps        <= ps_next[29:0];
                    pc        <= pc_next[29:0];
                end
            end

            // Backend 4-bit nibble-serial CPA + ACC FSM (steps 1..10)
            if (group_done) begin
                step      <= 4'd1;
                acc_mode  <= r_mode;
                acc_first <= seg_first;
                acc_seg   <= r_seg;
                cpa_ps    <= ps_next;
                cpa_pc    <= pc_next;
                cpa_c     <= 1'b0;
                acc_c     <= 1'b0;
                ovf_acc   <= 1'b0;
            end else if (step != 4'd0) begin
                if (step == 4'd10) begin
                    step     <= 4'd0;
                    history  <= acc_mode ? {acc_top3, t_hi, t_low} : {3'd0, p_nib, p_low};
                    fifo[wr] <= t_low;
                    wr       <= ~wr;
                end else begin
                    step <= step + 4'd1;
                    if (step <= 4'd8) begin
                        cpa_ps <= {4'd0, cpa_ps[31:4]};
                        cpa_pc <= {4'd0, cpa_pc[31:4]};
                        cpa_c  <= cpa_nib[4];
                        p_nib  <= cpa_nib[3:0];
                    end
                    if (step == 4'd1) begin
                        acc_h_shift <= acc_first ? 35'd0 : history;
                    end else begin
                        acc_c       <= acc_nib[4];
                        acc_h_shift <= {4'd0, acc_h_shift[34:4]};
                        if (step <= 4'd8) begin
                            p_low <= {p_nib, p_low[27:4]};
                        end
                        if (step <= 4'd7) begin
                            t_low <= {acc_nib[3:0], t_low[23:4]};
                        end else begin
                            t_hi    <= {acc_nib[3:0], t_hi[7:4]};
                            ovf_acc <= ovf_acc || (|acc_nib[3:0]);
                        end
                    end
                end
            end

            // Carry clears immediately on pin mode toggle; commits only for active segment
            if (mode_chg_pin) begin
                carry <= 1'b0;
            end else if (push && (acc_seg == seg_id) && (ovf_acc || (|acc_top3))) begin
                carry <= 1'b1;
            end

            if (push && !pop)      used <= used + 2'd1;
            else if (pop && !push) used <= used - 2'd1;

            // Output serializer
            out_ready <= pop || (left != 5'd0);
            if (pop) begin
                rd            <= ~rd;
                {sum_out, tx} <= fifo[rd];
                left          <= 5'd23;
            end else if (left != 5'd0) begin
                {sum_out, tx} <= {tx, 1'b0};
                left          <= left - 5'd1;
            end else begin
                sum_out <= 1'b0;
            end
        end
    end
endmodule
