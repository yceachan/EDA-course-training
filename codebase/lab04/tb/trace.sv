`timescale 1s/1ms
// Observe the course platform without driving its signals.
module trace;
    integer checks = 0;
    initial begin
        $dumpfile("course.vcd");
        $dumpvars(0, sim);
        #1000 $fatal(1, "course timeout");
    end
    always @(posedge sim.SYSCLK) begin
        #1.5;
        if (sim.RST_B) begin
            checks++;
            if (^{sim.MINUTE,sim.SECOND,sim.TIME_UP,
                  sim.minute,sim.second,sim.time_up} === 1'bx)
                $fatal(1, "unknown response at %t", $time);
        end
    end
    final $display("active samples=%0d monitor_error=%b", checks, sim.I_MONITOR_0.error);
endmodule
