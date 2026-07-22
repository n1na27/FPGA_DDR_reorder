`timescale 1ns / 1ps
module ddr_reorder_axi_valid (
    input  wire clk, rst_n, state_rd_req, state_wr_req, state_wr_data,
    input  wire [5:0] beat_cnt,
    input  wire m_axi_arready, m_axi_awready, m_axi_wready,
    input  wire i_addr_locked,
    output reg  o_m_axi_arvalid, o_m_axi_awvalid, o_m_axi_wvalid, o_m_axi_wlast
);
    parameter BURST_LEN = 64;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_m_axi_arvalid <= 0;
        else if (state_rd_req && i_addr_locked && !o_m_axi_arvalid) o_m_axi_arvalid <= 1;
        else if (o_m_axi_arvalid && m_axi_arready) o_m_axi_arvalid <= 0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_m_axi_awvalid <= 0;
        else if (state_wr_req && !o_m_axi_awvalid) o_m_axi_awvalid <= 1;
        else if (o_m_axi_awvalid && m_axi_awready) o_m_axi_awvalid <= 0;

    // AXI-legal 50%-max-duty wvalid (2026-07-21, replaces the free-running
    // toggle `wvalid <= ~wvalid`, which dropped wvalid mid-offer without
    // waiting for wready — a protocol violation):
    //   - idle cycle after each handshake lets the BRAM Port-B read of the
    //     next beat complete (read is issued on the handshake cycle itself,
    //     see wr_beat_hs in ddr_pingpong_16ram_reorder_v3);
    //   - once asserted, wvalid HOLDS until the handshake completes.  During
    //     a stall no BRAM read is issued, so doutb (and hence wdata) stays
    //     stable — valid+data stable as AXI requires.
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            o_m_axi_wvalid <= 0;
            o_m_axi_wlast  <= 0;
        end else if (state_wr_req) begin
            o_m_axi_wvalid <= 0;
            o_m_axi_wlast  <= 0;
        end else if (state_wr_data) begin
            if (!o_m_axi_wvalid)
                o_m_axi_wvalid <= 1'b1;        // start a new offer
            else if (m_axi_wready)
                o_m_axi_wvalid <= 1'b0;        // handshake done → one idle cycle
            o_m_axi_wlast  <= (beat_cnt == BURST_LEN-1);
        end else begin
            o_m_axi_wvalid <= 0;
            o_m_axi_wlast  <= 0;
        end
endmodule
