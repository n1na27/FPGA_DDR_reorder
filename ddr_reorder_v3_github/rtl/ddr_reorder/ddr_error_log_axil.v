`timescale 1ns / 1ps
// ============================================================================
// AXI4-Lite Slave — DDR Reorder Error Data Export via PCIe XDMA
//
// Exposes error capture registers from ddr_reorder_test_top via AXI4-Lite,
// readable by the XDMA M_AXI_LITE master.  PC software (MATLAB) reads error
// data through PCIe BAR0 → XDMA driver → this module.
//
// CDC: Error data is produced in s_clk_ddr domain but is STATIC after
//      test_done asserts (Phase DONE).  A 2-FF synchronizer on test_done
//      guarantees safe multi-bit capture in the axi_aclk domain.
// ============================================================================

module ddr_error_log_axil (
    // AXI4-Lite clock & reset (from XDMA axi_aclk / axi_aresetn)
    input  wire         axi_aclk,
    input  wire         axi_aresetn,

    // ── AXI4-Lite Slave (connected to XDMA M_AXI_LITE master) ──
    // Write address
    input  wire [15:0]  s_axil_awaddr,
    input  wire         s_axil_awvalid,
    output wire         s_axil_awready,
    // Write data
    input  wire [31:0]  s_axil_wdata,
    input  wire [3:0]   s_axil_wstrb,
    input  wire         s_axil_wvalid,
    output wire         s_axil_wready,
    // Write response
    output wire [1:0]   s_axil_bresp,
    output wire         s_axil_bvalid,
    input  wire         s_axil_bready,
    // Read address
    input  wire [15:0]  s_axil_araddr,
    input  wire         s_axil_arvalid,
    output wire         s_axil_arready,
    // Read data
    output wire [31:0]  s_axil_rdata,
    output wire [1:0]   s_axil_rresp,
    output wire         s_axil_rvalid,
    input  wire         s_axil_rready,

    // ── Error data from test_top (s_clk_ddr domain, STATIC after test_done) ──
    input  wire         i_test_done,
    input  wire         i_first_err_valid,
    input  wire [15:0]  i_first_err_burst,
    input  wire [5:0]   i_first_err_beat,
    input  wire [3:0]   i_first_err_lane,
    input  wire [31:0]  i_first_err_expected,
    input  wire [31:0]  i_first_err_actual,
    input  wire [15:0]  i_err_cnt,
    input  wire [3:0]   i_phase
);

    // ========================================================================
    // CDC: test_done synchronizer (s_clk_ddr → axi_aclk)
    // ========================================================================
    reg test_done_sync0, test_done_sync1, test_done_sync2;
    always @(posedge axi_aclk or negedge axi_aresetn) begin
        if (!axi_aresetn) begin
            test_done_sync0 <= 1'b0;
            test_done_sync1 <= 1'b0;
            test_done_sync2 <= 1'b0;
        end else begin
            test_done_sync0 <= i_test_done;
            test_done_sync1 <= test_done_sync0;
            test_done_sync2 <= test_done_sync1;
        end
    end

    // Rising-edge detect on synchronized test_done
    wire test_done_posedge = test_done_sync1 && !test_done_sync2;

    // Write-clear: PC writes 1 to offset 0x00 bit 0 → clears all captured data
    wire cap_clear = wr_active && s_axil_bvalid && s_axil_bready && (wr_addr == 8'd0) && wr_data[0];

    // ========================================================================
    // Error data capture (latched on test_done rising edge in axi_aclk domain)
    // ========================================================================
    reg        cap_valid;
    reg [15:0] cap_burst;
    reg [5:0]  cap_beat;
    reg [3:0]  cap_lane;
    reg [31:0] cap_expected;
    reg [31:0] cap_actual;
    reg [15:0] cap_err_cnt;
    reg [3:0]  cap_phase;

    always @(posedge axi_aclk or negedge axi_aresetn) begin
        if (!axi_aresetn) begin
            cap_valid    <= 1'b0;
            cap_burst    <= 16'd0;
            cap_beat     <= 6'd0;
            cap_lane     <= 4'd0;
            cap_expected <= 32'd0;
            cap_actual   <= 32'd0;
            cap_err_cnt  <= 16'd0;
            cap_phase    <= 4'd0;
        end else if (cap_clear) begin
            // PC write-clear takes priority
            cap_valid    <= 1'b0;
            cap_burst    <= 16'd0;
            cap_beat     <= 6'd0;
            cap_lane     <= 4'd0;
            cap_expected <= 32'd0;
            cap_actual   <= 32'd0;
            cap_err_cnt  <= 16'd0;
            cap_phase    <= 4'd0;
        end else if (test_done_posedge) begin
            // All input signals are static at this point — safe to sample
            cap_valid    <= i_first_err_valid;
            cap_burst    <= i_first_err_burst;
            cap_beat     <= i_first_err_beat;
            cap_lane     <= i_first_err_lane;
            cap_expected <= i_first_err_expected;
            cap_actual   <= i_first_err_actual;
            cap_err_cnt  <= i_err_cnt;
            cap_phase    <= i_phase;
        end
    end

    // ========================================================================
    // AXI4-Lite Slave Read Logic (pipelined: 1 cycle latency)
    // ========================================================================
    localparam ST_IDLE = 1'b0;
    localparam ST_RESP = 1'b1;

    reg         rd_state;
    reg [7:0]   rd_addr;   // latched read address (only 8 bits needed for 32 regs)

    // Read address handshake
    assign s_axil_arready = (rd_state == ST_IDLE);

    always @(posedge axi_aclk or negedge axi_aresetn) begin
        if (!axi_aresetn) begin
            rd_state <= ST_IDLE;
            rd_addr  <= 8'd0;
        end else begin
            case (rd_state)
                ST_IDLE: begin
                    if (s_axil_arvalid && s_axil_arready) begin
                        rd_addr  <= s_axil_araddr[9:2];  // word-aligned offset
                        rd_state <= ST_RESP;
                    end
                end
                ST_RESP: begin
                    if (s_axil_rvalid && s_axil_rready) begin
                        rd_state <= ST_IDLE;
                    end
                end
                default: rd_state <= ST_IDLE;
            endcase
        end
    end

    assign s_axil_rvalid = (rd_state == ST_RESP);
    assign s_axil_rresp  = 2'b00;   // always OKAY

    // Read data mux (combinational from captured registers)
    reg [31:0] rd_data;
    always @(*) begin
        case (rd_addr)
            8'd0:  rd_data = {cap_err_cnt, 12'd0, cap_phase};           // 0x00: err_cnt | phase
            8'd1:  rd_data = {cap_burst, cap_beat, cap_lane, cap_valid}; // 0x04: burst | beat | lane | valid
            8'd2:  rd_data = cap_expected;                                // 0x08: first_err_expected
            8'd3:  rd_data = cap_actual;                                  // 0x0C: first_err_actual
            8'd4:  rd_data = {31'd0, cap_valid};                          // 0x10: reserved | valid
            default: rd_data = 32'hDEAD_BEEF;                             // unmapped
        endcase
    end

    assign s_axil_rdata = rd_data;

    // ========================================================================
    // AXI4-Lite Slave Write Logic (write to 0x00 clears capture)
    // ========================================================================
    reg         wr_awdone;
    reg         wr_wdone;

    wire wr_aw_handshake = s_axil_awvalid && s_axil_awready;
    wire wr_w_handshake  = s_axil_wvalid  && s_axil_wready;

    assign s_axil_awready = !wr_awdone;   // ready when not already latched
    assign s_axil_wready  = !wr_wdone;    // ready when not already latched

    reg         wr_active;
    reg [7:0]   wr_addr;
    reg [31:0]  wr_data;

    always @(posedge axi_aclk or negedge axi_aresetn) begin
        if (!axi_aresetn) begin
            wr_awdone <= 1'b0;
            wr_wdone  <= 1'b0;
            wr_active <= 1'b0;
            wr_addr   <= 8'd0;
            wr_data   <= 32'd0;
        end else begin
            if (wr_aw_handshake) begin
                wr_addr   <= s_axil_awaddr[9:2];
                wr_awdone <= 1'b1;
            end
            if (wr_w_handshake) begin
                wr_data   <= s_axil_wdata;
                wr_wdone  <= 1'b1;
            end
            // When both AW and W are received, assert BVALID
            if ((wr_awdone || wr_aw_handshake) && (wr_wdone || wr_w_handshake)) begin
                wr_active <= 1'b1;
            end
            // B handshake completes
            if (wr_active && s_axil_bvalid && s_axil_bready) begin
                wr_awdone <= 1'b0;
                wr_wdone  <= 1'b0;
                wr_active <= 1'b0;
            end
        end
    end

    assign s_axil_bvalid = wr_active;
    assign s_axil_bresp  = 2'b00;   // always OKAY

endmodule
