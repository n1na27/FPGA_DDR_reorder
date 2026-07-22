`timescale 1ns / 1ps
module ddr_reorder_bram_addr #(parameter RAM_ADDR_WIDTH = 10) (
    input  wire                      pp_wr_sel, pp_rd_sel,
    input  wire [2:0]                t_cnt,
    input  wire [5:0]                beat_cnt,
    input  wire [2:0]                wr_sub_burst,
    input  wire                      i_prefetch,
    input  wire                      i_next_beat,
    output wire [RAM_ADDR_WIDTH-1:0] o_ram_wr_addr, o_ram_rd_addr
);
    // Write address: {pp, beat_cnt[5:0], t_cnt[2:0]} = {pp, sb, di, T}
    // Read address:  {pp, wr_sub_burst[2:0], beat[5:3], beat[2:0]} = {pp, T, sb, di}
    //
    // i_next_beat (asserted on a W-channel handshake): target the NEXT beat.
    // ram_32x1024_ip has the Port-B output register ENABLED (xci:
    // C_HAS_MEM_OUTPUT_REGS_B=1, generated netlist DOB_REG(1)) → hardware
    // read latency is 2 cycles, while simulation models behave as latency 1.
    // Issuing the next beat's read on the handshake cycle makes the read
    // schedule correct for BOTH latencies (latency 2: data arrives exactly at
    // the next wvalid=1 offer; latency 1: it arrives one cycle early and holds).
    assign o_ram_wr_addr = {pp_wr_sel, beat_cnt, t_cnt};
    wire [5:0] rd_beat     = i_next_beat ? (beat_cnt + 6'd1) : beat_cnt;
    wire [5:0] rd_d_offset = i_prefetch ? {wr_sub_burst, 3'd0} : {wr_sub_burst, rd_beat[5:3]};
    wire [2:0] rd_t_idx    = i_prefetch ? 3'd0 : rd_beat[2:0];
    assign o_ram_rd_addr = {pp_rd_sel, rd_d_offset, rd_t_idx};
endmodule
