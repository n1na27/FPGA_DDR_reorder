`timescale 1ns / 1ps
module ddr_reorder_axi_addr #(
    parameter AXI_ADDR_WIDTH = 32,
    parameter BURST_BYTES    = 4096,
    parameter D_GROUP_NUM    = 8
)(
    input  wire clk, rst_n, i_start, state_rd_req, state_wr_req,
    input  wire [AXI_ADDR_WIDTH-1:0] i_ddr_src_addr, i_ddr_dst_addr,
    input  wire [15:0] i_s_num,
    input  wire [15:0] s_cnt,
    input  wire [2:0]  t_cnt,
    input  wire [2:0]  d_group_cnt,
    input  wire [15:0] wr_burst_cnt,
    input  wire m_axi_arvalid, m_axi_arready, m_axi_awvalid, m_axi_awready,
    output reg [AXI_ADDR_WIDTH-1:0] o_m_axi_araddr, o_m_axi_awaddr,
    output wire o_addr_locked
);

    // ── Read address: T→S→D→R input layout (T outermost) ──
    // Input DDR layout: for each T, S from 0..s_num-1, within each (T,S)
    // D expands across D_GROUP_NUM bursts (8 bursts × 64 beats = 512 D values).
    //
    // burst_index(T,S,D_group) = ((T × 1024) + S) × 8 + D_group
    //                         = T × 8192 + S × 8 + D_group
    //
    // T   = t_cnt     (0..7,     3-bit)
    // S   = s_cnt     (0..1023, 16-bit)
    // D_g = d_group_cnt (0..7,   3-bit)
    //
    // T_base LUT: T×8192 has only 8 possible values → replace multiplier
    // with LUT.  S×8 = {s_cnt, 3'd0} is free wiring.  d_group_cnt
    // replaces the low 3 bits directly.
    // Eliminates both multipliers from the burst_idx combinational path.
    wire [23:0] t_base_lut [0:7];
    assign t_base_lut[0] = 24'd0;
    assign t_base_lut[1] = 24'd8192;
    assign t_base_lut[2] = 24'd16384;
    assign t_base_lut[3] = 24'd24576;
    assign t_base_lut[4] = 24'd32768;
    assign t_base_lut[5] = 24'd40960;
    assign t_base_lut[6] = 24'd49152;
    assign t_base_lut[7] = 24'd57344;

    wire [23:0] t_base    = t_base_lut[t_cnt];
    wire [23:0] burst_idx = t_base + {5'd0, s_cnt, 3'd0} + {21'd0, d_group_cnt};

    // ── Latch burst_idx on entry to state_rd_req ──
    // Breaks combinational path: counter regs → multipliers → cur_rd_addr → araddr reg.
    // arvalid is deferred by 1 cycle (via o_addr_locked → i_addr_locked in axi_valid)
    // so that cur_rd_addr has a full cycle to settle before the AXI handshake.
    reg [23:0] latched_burst_idx;
    reg        addr_locked;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            latched_burst_idx <= 0;
            addr_locked       <= 1'b0;
        end else if (i_start) begin
            latched_burst_idx <= 0;
            addr_locked       <= 1'b0;
        end else begin
            if (state_rd_req && !addr_locked) begin
                latched_burst_idx <= burst_idx;
                addr_locked       <= 1'b1;
            end else if (!state_rd_req) begin
                addr_locked       <= 1'b0;
            end
        end
    end

    assign o_addr_locked = addr_locked;

    wire [AXI_ADDR_WIDTH-1:0] cur_rd_addr = i_ddr_src_addr + (latched_burst_idx * BURST_BYTES);

    // ── Write address: linear S-D-T-R output ──
    wire [AXI_ADDR_WIDTH-1:0] cur_wr_addr = i_ddr_dst_addr + (wr_burst_cnt * BURST_BYTES);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_m_axi_araddr <= 0;
        else if (i_start) o_m_axi_araddr <= i_ddr_src_addr;
        else if (state_rd_req && addr_locked && !m_axi_arvalid) o_m_axi_araddr <= cur_rd_addr;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_m_axi_awaddr <= 0;
        else if (i_start) o_m_axi_awaddr <= i_ddr_dst_addr;
        else if (state_wr_req && !m_axi_awvalid) o_m_axi_awaddr <= cur_wr_addr;
endmodule
