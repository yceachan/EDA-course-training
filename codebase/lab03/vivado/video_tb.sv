`timescale 1ns/1ps
module video_tb;
    bit clk_in1_0, hdmi_in_clk, hdmi_in_hs, hdmi_in_vs, hdmi_in_de;
    bit [23:0] hdmi_in_data;
    wire adv_scl_0, adv_sda_0, TMDS_0_clk_p, TMDS_0_clk_n;
    wire [2:0] TMDS_0_data_p, TMDS_0_data_n;
    video_bd dut(.*);
    always #5 clk_in1_0 = ~clk_in1_0;
    always #3.367 hdmi_in_clk = ~hdmi_in_clk;

    bit ack;
    assign adv_sda_0 = ack ? 1'b0 : 1'bz;
    wire [31:0] expected;
    wire [8:0] size;
    integer addr=0, bytes_seen=0, edges=0, pixels=0, chan0=0, chan1=0, chan2=0;
    ui7611reg rom(.REG_INDEX(addr[8:0]),.REG_SIZE(size),.REG_DATA(expected));
    reg [7:0] octet;
    integer i,j;
    bit inject;
    initial begin
        #5000000 $fatal(1,"timeout index=%d",addr);
    end
    always @(posedge TMDS_0_clk_p) edges++;
    always @(posedge TMDS_0_data_p[0]) chan0++;
    always @(posedge TMDS_0_data_p[1]) chan1++;
    always @(posedge TMDS_0_data_p[2]) chan2++;
    initial begin
        wait(dut.delay_rst_o === 1'b1);
        for (addr=0;addr<182;addr++) begin
            @(negedge adv_sda_0);
            if (adv_scl_0!==1) $fatal(1,"bad START");
            for (j=0;j<3;j++) begin
                for (i=0;i<8;i++) begin
                    @(posedge adv_scl_0);
                    octet={octet[6:0],adv_sda_0};
                end
                if(octet!==expected[23-8*j-:8])
                    $fatal(1,"index=%d byte=%d got=%h expected=%h",addr,j,octet,expected);
                bytes_seen++;
                @(negedge adv_scl_0);
                inject = $test$plusargs("NACK") && (addr==7 && j==1);
                ack=!inject;
                @(posedge adv_scl_0);
                if (adv_sda_0!==inject) $fatal(1,"ACK");
                @(negedge adv_scl_0); ack=0;
                if(inject) break;
            end
            @(posedge adv_scl_0); // STOP begins after SDA is driven low again
            @(posedge adv_sda_0);
            if(adv_scl_0!==1 || dut.cfg_cfg_done!==0) $fatal(1,"bad STOP/done");
            $display("WRITE %0d %h nack=%b t=%t",addr,expected[23:0],inject,$time);
        end
        wait(dut.cfg_cfg_done===1);
        if (bytes_seen != ($test$plusargs("NACK") ? 545 : 546)) $fatal(1,"byte count");
        $display("CFG_DONE transactions=%0d bytes=%0d",addr,bytes_seen);
        repeat(500) @(posedge hdmi_in_clk);
        // Two reduced raster frames from the receiver's parallel output.
        edges=0; chan0=0; chan1=0; chan2=0;
        for(integer f=0;f<2;f++)
            for(integer y=0;y<12;y++)
                for(integer x=0;x<40;x++) begin
                    @(negedge hdmi_in_clk);
                    hdmi_in_de=x<32 && y<8;
                    hdmi_in_hs=x==35;
                    hdmi_in_vs=y==10;
                    hdmi_in_data=hdmi_in_de ? {x[7:0],y[7:0],f[7:0]} : 0;
                    @(posedge hdmi_in_clk);
                    if ({dut.tx.vid_pData,dut.tx.vid_pVDE,dut.tx.vid_pHSync,dut.tx.vid_pVSync}
                        !== {hdmi_in_data,hdmi_in_de,hdmi_in_hs,hdmi_in_vs}) $fatal(1,"pixel mismatch");
                    pixels+=hdmi_in_de;
                end
        if (!edges || !chan0 || !chan1 || !chan2 || pixels!=512) $fatal(1,"missing video");
        $display("PASS active=%0d TMDS clock=%0d channel rises=%0d/%0d/%0d",pixels,edges,chan0,chan1,chan2);
        $finish;
    end
endmodule
