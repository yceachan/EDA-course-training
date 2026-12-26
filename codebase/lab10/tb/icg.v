// Zero-delay model for the ICsprout55 CKGTX4 latch_posedge_precontrol cell.
// Yosys read_liberty -ignore_miss_func omits this latch-based clock gate.
module `ICG_CELL(input CK, E, TE, output Q);
    reg enabled;
    always @* if (!CK) enabled <= E | TE;
    assign Q = CK & enabled;
endmodule
