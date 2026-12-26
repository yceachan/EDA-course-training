`timescale 1ns/1ps
// Pure black-box testbench reusable for both RTL and post-synthesis gate-level simulation.
module tb #(parameter COMMIT_DELAY = 11);
    bit clk, mode, in_ready, inA, inB;
    logic rst_n;
    wire out_ready, sum_out, carry;
    mac16 dut(.*);
    always #0.5 clk = !clk;

    logic [15:0] a[0:5], b[0:5];
    logic [63:0] expected[0:5], product[0:5];
    bit sticky, prev_mode;
    integer overflow_at, active_case;
    time start_ps;
    integer cycle, first, rx, idx;
    reg [23:0] word;

    task automatic tick(input integer group_no, input integer k);
        @(negedge clk);
        in_ready = (k >= 0);
        inA = in_ready ? a[group_no][k] : 1'b0;
        inB = in_ready ? b[group_no][k] : 1'b0;
        @(posedge clk);
        #0.1;
        cycle++;
        if (prev_mode != mode) begin
            sticky = 0;
            overflow_at = -1;
        end
        prev_mode = mode;
        if (k == 0 && expected[group_no] > 64'hffffff)
            overflow_at = cycle + COMMIT_DELAY;
        if (cycle == overflow_at) sticky = 1;
        if (carry !== sticky)
            $fatal(1, "Simulation Failed: cycle=%0d carry=%b expected=%b", cycle, carry, sticky);
        if (k == 0) begin
            $display("input %0d end=%0d expected=%0d", group_no + 1, cycle, expected[group_no]);
        end
        if (out_ready === 1'b1) begin
            if (idx >= 6) $fatal(1, "Simulation Failed: extra result at cycle %0d", cycle);
            if (rx == 0) first = cycle;
            word = {word[22:0], sum_out};
            if (sum_out !== expected[idx][23 - rx])
                $fatal(1, "Simulation Failed: wrong bit group=%0d bit=%0d got=%b exp=%b",
                       idx + 1, rx, sum_out, expected[idx][23 - rx]);
            rx++;
            if (rx == 24) begin
                $display("output %0d cycles=%0d..%0d word=%06h carry=%b",
                         idx + 1, first, cycle, word, carry);
                idx++;
                // VCD ticks are picoseconds. End just after the last valid bit.
                if (idx == 6)
                    $display("WINDOW %0d %0d %0d", active_case, start_ps, $rtoi($realtime * 1000));
                rx = 0;
            end
        end else if ({out_ready, sum_out} !== 2'b00 || rx != 0) begin
            $fatal(1, "Simulation Failed: idle or gap at cycle %0d (out_ready=%b sum_out=%b rx=%0d)",
                   cycle, out_ready, sum_out, rx);
        end
    endtask

    task automatic run(input integer scenario);
        integer i, k;
        $display("CASE %0d", scenario);
        if (scenario != 0) @(negedge clk);
        rst_n = 0; in_ready = 0; inA = 0; inB = 0;
        mode = (scenario == 1);
        repeat (2) @(posedge clk);
        #0.1;
        if ({out_ready, sum_out, carry} !== 3'b000)
            $fatal(1, "Simulation Failed: reset outputs=%b", {out_ready, sum_out, carry});
        rst_n = 1;
        cycle = 0; idx = 0; rx = 0; sticky = 0;
        prev_mode = mode; overflow_at = -1; active_case = scenario;
        start_ps = $rtoi($realtime * 1000);

        for (i = 0; i < 6; i++) begin
            if (i == 3 && scenario >= 2) begin
                if (scenario == 4) begin
                    // Allow group 3 overflow to commit (5 cycles) so carry=1 is observed before switch.
                    repeat (5) tick(0, -1);
                    if (COMMIT_DELAY <= 5 && carry !== 1'b1)
                        $fatal(1, "Simulation Failed: expected carry=1 before switch");
                end
                $display("switch after=%0d sent=%0d partial=%0d carry_before=%b",
                         cycle, idx, rx, carry);
                mode = 1;
                if (scenario == 3) begin
                    repeat (5) tick(0, -1);
                    if (carry !== 1'b0)
                        $fatal(1, "Simulation Failed: carry not cleared during switch gap");
                end
            end

            product[i] = a[i] * b[i];
            expected[i] = product[i];
            if (i != 0 && !(i == 3 && scenario >= 2))
                expected[i] += mode ? expected[i - 1] : product[i - 1];

            for (k = 15; k >= 0; k--) tick(i, k);

            if (scenario == 1 && i < 5)
                repeat (i + 1) tick(0, -1);
        end

        repeat (110) tick(0, -1);
        $display("complete=%0d final_carry=%b expected_carry=%b", idx, carry, sticky);
        if (idx != 6 || rx != 0)
            $fatal(1, "Simulation Failed: timeout (idx=%0d rx=%0d)", idx, rx);
        $display("Simulation Passed");
    endtask

    initial begin
`ifndef GATE
        $dumpfile("wave.vcd");
        $dumpvars(0, tb);
`else
        $dumpfile("gate.vcd");
        $dumpvars(1, tb.dut);
`endif
        a[0] = 2;     b[0] = 6;
        a[1] = 8;     b[1] = 30;
        a[2] = 14;    b[2] = 71;
        a[3] = 116;   b[3] = 828;
        a[4] = 1546;  b[4] = 1152;
        a[5] = 20698; b[5] = 728;

        for (integer s = 0; s < 4; s++) run(s);

        // Case 4: verify old overflow sets carry=1, then mode switch clears it.
        // Case 5: back-to-back switch right after overflow; late commit must not pollute new carry.
        a[2] = 16'hffff; b[2] = 16'hffff;
        a[3] = 16'h8001; b[3] = 1;
        run(4);
        a[4] = 10; b[4] = 10; a[5] = 20; b[5] = 20;
        run(5);

        $finish;
    end
endmodule
