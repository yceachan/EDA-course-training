`timescale 1ns/1ps
module APB_BUS(input SYSCLK, RST_B, PSEL, PENABLE, PWRITE,
               input [4:0] PADDR, input [31:0] PWDATA,
               output [31:0] PRDATA, output INT_B);
    reg [31:0] period, count, control;
    reg pending;
    wire wr = PSEL && PENABLE && PWRITE;
    wire control_write = wr && PADDR == 0;
    wire clear = control_write ? PWDATA[3] : control[3];
    assign PRDATA = PADDR == 0 ? control : PADDR == 1 ? period : 0;
    assign INT_B = !(pending && control[2]);

    always @(posedge SYSCLK or negedge RST_B)
        if (!RST_B) begin
            period <= 32'hffffffff;
            control <= 0;
            count <= 0;
            pending <= 0;
        end else begin
            if (control_write) control <= PWDATA;
            if (wr && PADDR == 1) period <= PWDATA;
            if (!control[1] || count == period) count <= 0;
            else count <= count + 1'b1;
            if (clear) pending <= 0;
            else if (control[1] && count == period && control[2]) pending <= 1;
        end
endmodule
