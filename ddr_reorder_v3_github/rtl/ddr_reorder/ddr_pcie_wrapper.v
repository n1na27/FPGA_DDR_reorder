`timescale 1ps / 1ps
// ============================================================================
// DDR PCIe Wrapper — XDMA PCIe Gen3 x4 + Error Log AXI4-Lite Slave
//
// Encapsulates all PCIe-related logic:
//   - IBUFDS_GTE3 for 100 MHz PCIe reference clock
//   - XDMA PCIe DMA IP (Gen3 x4, AXI-MM only)
//   - ddr_error_log_axil (AXI4-Lite slave for error data export)
//
// M_AXI (256-bit) is tied off for now — reserved for future DDR sharing.
// M_AXI_LITE (32-bit) connects to ddr_error_log_axil.
//
// PC reads error data via:  XDMA driver → BAR0 → M_AXI_LITE → error_log
// ============================================================================

module ddr_pcie_wrapper (
    // ── PCIe physical interface (to board pins) ──
    input  wire         pcie_rstn,          // PCIe PERSTN (active-low)
    input  wire         pcie_clk_p,         // 100 MHz PCIe refclk (differential +)
    input  wire         pcie_clk_n,         // 100 MHz PCIe refclk (differential -)
    output wire [3:0]   pcie_txp,
    output wire [3:0]   pcie_txn,
    input  wire [3:0]   pcie_rxp,
    input  wire [3:0]   pcie_rxn,

    // ── Status outputs ──
    output wire         pcie_user_lnk_up,   // PCIe link up flag
    output wire         pcie_axi_aclk,      // XDMA AXI clock (for external use)
    output wire         pcie_axi_aresetn,   // XDMA AXI reset (active-low)

    // ── Error data inputs (from ddr_reorder_test_top, s_clk_ddr domain) ──
    // These are STATIC after test_done asserts — see CDC strategy in error_log
    input  wire         i_test_done,
    input  wire         i_first_err_valid,
    input  wire [15:0]  i_first_err_burst,
    input  wire [5:0]   i_first_err_beat,
    input  wire [3:0]   i_first_err_lane,
    input  wire [31:0]  i_first_err_expected,
    input  wire [31:0]  i_first_err_actual,
    input  wire [15:0]  i_err_cnt,
    input  wire [3:0]   i_phase,

    // ── M_AXI (256-bit, 64-bit addr) — to AXI SmartConnect ──
    // AW channel
    output wire [3:0]   m_axi_awid,
    output wire [63:0]  m_axi_awaddr,
    output wire [7:0]   m_axi_awlen,
    output wire [2:0]   m_axi_awsize,
    output wire [1:0]   m_axi_awburst,
    output wire [2:0]   m_axi_awprot,
    output wire         m_axi_awvalid,
    output wire         m_axi_awlock,
    output wire [3:0]   m_axi_awcache,
    input  wire         m_axi_awready,
    // W channel
    output wire [255:0] m_axi_wdata,
    output wire [31:0]  m_axi_wstrb,
    output wire         m_axi_wlast,
    output wire         m_axi_wvalid,
    input  wire         m_axi_wready,
    // B channel
    input  wire [3:0]   m_axi_bid,
    input  wire [1:0]   m_axi_bresp,
    input  wire         m_axi_bvalid,
    output wire         m_axi_bready,
    // AR channel
    output wire [3:0]   m_axi_arid,
    output wire [63:0]  m_axi_araddr,
    output wire [7:0]   m_axi_arlen,
    output wire [2:0]   m_axi_arsize,
    output wire [1:0]   m_axi_arburst,
    output wire [2:0]   m_axi_arprot,
    output wire         m_axi_arvalid,
    output wire         m_axi_arlock,
    output wire [3:0]   m_axi_arcache,
    input  wire         m_axi_arready,
    // R channel
    input  wire [3:0]   m_axi_rid,
    input  wire [255:0] m_axi_rdata,
    input  wire [1:0]   m_axi_rresp,
    input  wire         m_axi_rlast,
    input  wire         m_axi_rvalid,
    output wire         m_axi_rready
);

    // ========================================================================
    // PCIe Reference Clock Buffer (IBUFDS_GTE3 for 100 MHz)
    // ========================================================================
    wire sys_clk;       // 100 MHz, from ODIV2 (fabric clock)
    wire sys_clk_gt;    // 100 MHz, from O (GT reference clock)

    IBUFDS_GTE3 #(
        .REFCLK_HROW_CK_SEL(2'b00)
    ) u_pcie_refclk_ibuf (
        .O      (sys_clk_gt),
        .ODIV2  (sys_clk),
        .I      (pcie_clk_p),
        .CEB    (1'b0),
        .IB     (pcie_clk_n)
    );

    // ========================================================================
    // XDMA PCIe DMA IP
    // ========================================================================
    // M_AXI_LITE (32-bit, 32-bit addr) — to error_log
    wire [31:0]  m_axil_awaddr;
    wire [2:0]   m_axil_awprot;
    wire         m_axil_awvalid;
    wire         m_axil_awready;
    wire [31:0]  m_axil_wdata;
    wire [3:0]   m_axil_wstrb;
    wire         m_axil_wvalid;
    wire         m_axil_wready;
    wire         m_axil_bvalid;
    wire [1:0]   m_axil_bresp;
    wire         m_axil_bready;
    wire [31:0]  m_axil_araddr;
    wire [2:0]   m_axil_arprot;
    wire         m_axil_arvalid;
    wire         m_axil_arready;
    wire [31:0]  m_axil_rdata;
    wire [1:0]   m_axil_rresp;
    wire         m_axil_rvalid;
    wire         m_axil_rready;

    xdma_pcie u_xdma (
        .sys_clk                (sys_clk),
        .sys_clk_gt             (sys_clk_gt),
        .sys_rst_n              (pcie_rstn),

        .user_lnk_up            (pcie_user_lnk_up),

        .pci_exp_txp            (pcie_txp),
        .pci_exp_txn            (pcie_txn),
        .pci_exp_rxp            (pcie_rxp),
        .pci_exp_rxn            (pcie_rxn),

        .axi_aclk               (pcie_axi_aclk),
        .axi_aresetn            (pcie_axi_aresetn),

        .usr_irq_req            (1'b0),     // no interrupts used
        .usr_irq_ack            (),
        .msi_enable             (),
        .msi_vector_width       (),

        // M_AXI (256-bit) — to AXI SmartConnect
        .m_axi_awid             (m_axi_awid),
        .m_axi_awaddr           (m_axi_awaddr),
        .m_axi_awlen            (m_axi_awlen),
        .m_axi_awsize           (m_axi_awsize),
        .m_axi_awburst          (m_axi_awburst),
        .m_axi_awprot           (m_axi_awprot),
        .m_axi_awvalid          (m_axi_awvalid),
        .m_axi_awready          (m_axi_awready),
        .m_axi_awlock           (m_axi_awlock),
        .m_axi_awcache          (m_axi_awcache),
        .m_axi_wdata            (m_axi_wdata),
        .m_axi_wstrb            (m_axi_wstrb),
        .m_axi_wlast            (m_axi_wlast),
        .m_axi_wvalid           (m_axi_wvalid),
        .m_axi_wready           (m_axi_wready),
        .m_axi_bid              (m_axi_bid),
        .m_axi_bresp            (m_axi_bresp),
        .m_axi_bvalid           (m_axi_bvalid),
        .m_axi_bready           (m_axi_bready),
        .m_axi_arid             (m_axi_arid),
        .m_axi_araddr           (m_axi_araddr),
        .m_axi_arlen            (m_axi_arlen),
        .m_axi_arsize           (m_axi_arsize),
        .m_axi_arburst          (m_axi_arburst),
        .m_axi_arprot           (m_axi_arprot),
        .m_axi_arvalid          (m_axi_arvalid),
        .m_axi_arready          (m_axi_arready),
        .m_axi_arlock           (m_axi_arlock),
        .m_axi_arcache          (m_axi_arcache),
        .m_axi_rid              (m_axi_rid),
        .m_axi_rdata            (m_axi_rdata),
        .m_axi_rresp            (m_axi_rresp),
        .m_axi_rlast            (m_axi_rlast),
        .m_axi_rvalid           (m_axi_rvalid),
        .m_axi_rready           (m_axi_rready),

        // M_AXI_LITE — to error log slave
        .m_axil_awaddr          (m_axil_awaddr),
        .m_axil_awprot          (m_axil_awprot),
        .m_axil_awvalid         (m_axil_awvalid),
        .m_axil_awready         (m_axil_awready),
        .m_axil_wdata           (m_axil_wdata),
        .m_axil_wstrb           (m_axil_wstrb),
        .m_axil_wvalid          (m_axil_wvalid),
        .m_axil_wready          (m_axil_wready),
        .m_axil_bvalid          (m_axil_bvalid),
        .m_axil_bresp           (m_axil_bresp),
        .m_axil_bready          (m_axil_bready),
        .m_axil_araddr          (m_axil_araddr),
        .m_axil_arprot          (m_axil_arprot),
        .m_axil_arvalid         (m_axil_arvalid),
        .m_axil_arready         (m_axil_arready),
        .m_axil_rdata           (m_axil_rdata),
        .m_axil_rresp           (m_axil_rresp),
        .m_axil_rvalid          (m_axil_rvalid),
        .m_axil_rready          (m_axil_rready),

        .cfg_mgmt_addr          (19'd0),
        .cfg_mgmt_write         (1'b0),
        .cfg_mgmt_write_data    (32'd0),
        .cfg_mgmt_byte_enable   (4'd0),
        .cfg_mgmt_read          (1'b0),
        .cfg_mgmt_read_data     (),
        .cfg_mgmt_read_write_done (),
        .cfg_mgmt_type1_cfg_reg_access (1'b0),

        .int_qpll1lock_out      (),
        .int_qpll1outrefclk_out (),
        .int_qpll1outclk_out    ()
    );

    // ========================================================================
    // Error Log AXI4-Lite Slave
    // ========================================================================
    ddr_error_log_axil u_error_log (
        .axi_aclk               (pcie_axi_aclk),
        .axi_aresetn            (pcie_axi_aresetn),

        .s_axil_awaddr          (m_axil_awaddr[15:0]),
        .s_axil_awvalid         (m_axil_awvalid),
        .s_axil_awready         (m_axil_awready),
        .s_axil_wdata           (m_axil_wdata),
        .s_axil_wstrb           (m_axil_wstrb),
        .s_axil_wvalid          (m_axil_wvalid),
        .s_axil_wready          (m_axil_wready),
        .s_axil_bresp           (m_axil_bresp),
        .s_axil_bvalid          (m_axil_bvalid),
        .s_axil_bready          (m_axil_bready),
        .s_axil_araddr          (m_axil_araddr[15:0]),
        .s_axil_arvalid         (m_axil_arvalid),
        .s_axil_arready         (m_axil_arready),
        .s_axil_rdata           (m_axil_rdata),
        .s_axil_rresp           (m_axil_rresp),
        .s_axil_rvalid          (m_axil_rvalid),
        .s_axil_rready          (m_axil_rready),

        .i_test_done            (i_test_done),
        .i_first_err_valid      (i_first_err_valid),
        .i_first_err_burst      (i_first_err_burst),
        .i_first_err_beat       (i_first_err_beat),
        .i_first_err_lane       (i_first_err_lane),
        .i_first_err_expected   (i_first_err_expected),
        .i_first_err_actual     (i_first_err_actual),
        .i_err_cnt              (i_err_cnt),
        .i_phase                (i_phase)
    );

endmodule
