`timescale 1ns/1ps
module MONITOR(input SYSCLK, RST_B, PSEL, PENABLE, PWRITE, INT_B, INT_B_GOLDEN,
               input [31:0] PRDATA, PRDATA_GOLDEN);
    reg previous_irq;
    integer reads=0, cycles=0, differences=0;
    always @(posedge SYSCLK) if (RST_B && PSEL && PENABLE && !PWRITE) begin
        if (PRDATA !== PRDATA_GOLDEN || ^PRDATA === 1'bx)
            $fatal(1,"read mismatch %h vs %h",PRDATA,PRDATA_GOLDEN);
        reads++;
    end
    always @(posedge SYSCLK) begin
        #4;
        if (!RST_B) previous_irq=1;
        else begin
            cycles++;
            if (^{INT_B,INT_B_GOLDEN} === 1'bx) $fatal(1,"unknown IRQ");
            // The example commits in setup. Compare the DUT with that value one clock later.
            if (INT_B !== previous_irq) $fatal(1,"IRQ differs after phase alignment");
            previous_irq=INT_B_GOLDEN;
            if (INT_B !== INT_B_GOLDEN) begin
                differences++;
                $display("IRQ mismatch t=%0d dut=%b ref=%b",$time,INT_B,INT_B_GOLDEN);
            end
        end
    end
    task summary;
        $display("reads=%0d irq_checks=%0d irq_differences=%0d",reads,cycles,differences);
        if (reads!=2 || !cycles || !INT_B) $fatal(1,"incomplete test");
    endtask
endmodule
