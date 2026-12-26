module pixel_if(input pix_clk, locked, sys_rst_n, output rst_n,
                output [23:0] rbg, output de, hs, vs);
    wire ready = locked && sys_rst_n;
    (* ASYNC_REG="TRUE" *) reg [1:0] sync;
    always @(posedge pix_clk or negedge ready)
        if (!ready) sync <= 0;
        else sync <= {sync[0],1'b1};
    assign rst_n = sync[1];
    wire [23:0] rgb;
    color_bar bars(.pix_clk(pix_clk),.rst_n(rst_n),.rgb(rgb),.de(de),.hs(hs),.vs(vs));
    assign rbg = {rgb[23:16],rgb[7:0],rgb[15:8]};
endmodule
