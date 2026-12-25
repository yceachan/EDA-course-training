`timescale 1s/1ms
// Figure 0.4.1: drive on falling edges, check each tick after registers settle.
module tb;
    bit SYSCLK, RST_B, START;
    bit [2:0] TIME_MIN;
    bit [5:0] TIME_SEC;
    wire [2:0] MINUTE;
    wire [5:0] SECOND;
    wire TIME_UP;
    integer checks = 0;

    TIMER dut(.*);
`ifdef COURSE
    wire [2:0] gm;
    wire [5:0] gs;
    wire gu;
    TIMER_GOLDEN gold(.MINUTE(gm), .SECOND(gs), .TIME_UP(gu), .*);
`endif
    always #2 SYSCLK = !SYSCLK;

    task automatic check(input integer elapsed, input bit pulse);
        reg [2:0] m;
        reg [5:0] s;
        begin
            m = elapsed / 60;
            s = elapsed % 60;
            checks++;
            if ({MINUTE,SECOND,TIME_UP} !== {m,s,pulse})
                $fatal(1, "t=%t target=%d:%d DUT=%d:%d/%b expected=%d:%d/%b",
                       $time,TIME_MIN,TIME_SEC,MINUTE,SECOND,TIME_UP,m,s,pulse);
`ifdef COURSE
            if ({gm,gs,gu} !== {m,s,pulse})
                $fatal(1, "t=%t target=%d:%d ref=%d:%d/%b expected=%d:%d/%b",
                       $time,TIME_MIN,TIME_SEC,gm,gs,gu,m,s,pulse);
`endif
        end
    endtask

    task automatic start_timer(input integer target);
        begin
            @(negedge SYSCLK);
            RST_B = 0;
            #1.5; check(0,0);
            @(negedge SYSCLK);
            RST_B = 1;
            TIME_MIN = target / 60;
            TIME_SEC = target % 60;
            START = 1;
            #0.5; check(0,target==0);
        end
    endtask

    task automatic run_case(input integer target);
        integer tick;
        begin
            start_timer(target);
            for (tick=1; tick<=target+3; tick++) begin
                @(posedge SYSCLK); #1.5;
                check(tick<target ? tick : target, target==0 ? tick==1 : tick==target);
                if (tick==1) begin
                    @(negedge SYSCLK);
                    START = 0;
                    #0.5; check(target==0 ? 0 : 1, target==1);
                end
            end
            $display("PASS %0d:%02d",target/60,target%60);
        end
    endtask

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0,tb);
        run_case(228);
        run_case(0);
        run_case(1);
        run_case(60);
        run_case(479);
        start_timer(10);
        @(negedge SYSCLK); START=0;
        @(posedge SYSCLK); #1.5; check(2,0);
        @(negedge SYSCLK); RST_B=0;
        #0.1; // Check the DUT before the reference's unit delay expires.
        if ({MINUTE,SECOND,TIME_UP} !== 10'b0) $fatal(1,"asynchronous reset");
        #1.4; check(0,0);
        $display("PASS asynchronous reset, checks=%0d",checks);
        $finish;
    end
endmodule
