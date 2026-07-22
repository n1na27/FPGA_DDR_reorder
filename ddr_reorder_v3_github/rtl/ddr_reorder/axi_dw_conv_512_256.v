`timescale 1ns / 1ps
// ============================================================================
// AXI4 Data Width Converter: 512-bit Slave → 256-bit Master
//
// Converts a 512-bit AXI4 master (DUT) to a 256-bit AXI4 interface,
// splitting/merging beats with correct byte-level address mapping.
//
// Write path (512→256):
//   Each 512-bit W beat → 2 × 256-bit W beats:
//     Beat 2n:   lower 256 bits at byte offset +0
//     Beat 2n+1: upper 256 bits at byte offset +32
//   AWLEN: N → 2N+1, AWSIZE: 6→5
//
// Read path (256→512):
//   2 × 256-bit R beats → 1 × 512-bit R beat
//   ARLEN: N → 2N+1, ARSIZE: 6→5
//
// B channel: pass-through (same transaction ID)
// ============================================================================

module axi_dw_conv_512_256 (
    input  wire         clk,
    input  wire         rst_n,

    // ========================================================================
    // Slave interface (512-bit, AXI4) — connects to DUT
    // ========================================================================
    // AW channel
    input  wire [31:0]  s_awaddr,
    input  wire [7:0]   s_awlen,
    input  wire [2:0]   s_awsize,
    input  wire [1:0]   s_awburst,
    input  wire [2:0]   s_awprot,
    input  wire [3:0]   s_awid,
    input  wire         s_awlock,
    input  wire [3:0]   s_awcache,
    input  wire [3:0]   s_awqos,
    input  wire [3:0]   s_awregion,
    input  wire         s_awvalid,
    output wire         s_awready,

    // W channel
    input  wire [511:0] s_wdata,
    input  wire [63:0]  s_wstrb,
    input  wire         s_wlast,
    input  wire         s_wvalid,
    output wire         s_wready,

    // B channel
    output wire [3:0]   s_bid,
    output wire [1:0]   s_bresp,
    output wire         s_bvalid,
    input  wire         s_bready,

    // AR channel
    input  wire [31:0]  s_araddr,
    input  wire [7:0]   s_arlen,
    input  wire [2:0]   s_arsize,
    input  wire [1:0]   s_arburst,
    input  wire [2:0]   s_arprot,
    input  wire [3:0]   s_arid,
    input  wire         s_arlock,
    input  wire [3:0]   s_arcache,
    input  wire [3:0]   s_arqos,
    input  wire [3:0]   s_arregion,
    input  wire         s_arvalid,
    output wire         s_arready,

    // R channel
    output wire [511:0] s_rdata,
    output wire [1:0]   s_rresp,
    output wire         s_rlast,
    output wire [3:0]   s_rid,
    output wire         s_rvalid,
    input  wire         s_rready,

    // ========================================================================
    // Master interface (256-bit, AXI4) — connects to Interconnect
    // ========================================================================
    // AW channel
    output reg  [31:0]  m_awaddr,
    output reg  [7:0]   m_awlen,
    output reg  [2:0]   m_awsize,
    output reg  [1:0]   m_awburst,
    output reg  [2:0]   m_awprot,
    output reg  [3:0]   m_awid,
    output reg          m_awlock,
    output reg  [3:0]   m_awcache,
    output reg  [3:0]   m_awqos,
    output reg  [3:0]   m_awregion,
    output reg          m_awvalid,
    input  wire         m_awready,

    // W channel
    output reg  [255:0] m_wdata,
    output reg  [31:0]  m_wstrb,
    output reg          m_wlast,
    output reg          m_wvalid,
    input  wire         m_wready,

    // B channel
    input  wire [3:0]   m_bid,
    input  wire [1:0]   m_bresp,
    input  wire         m_bvalid,
    output wire         m_bready,

    // AR channel
    output reg  [31:0]  m_araddr,
    output reg  [7:0]   m_arlen,
    output reg  [2:0]   m_arsize,
    output reg  [1:0]   m_arburst,
    output reg  [2:0]   m_arprot,
    output reg  [3:0]   m_arid,
    output reg          m_arlock,
    output reg  [3:0]   m_arcache,
    output reg  [3:0]   m_arqos,
    output reg  [3:0]   m_arregion,
    output reg          m_arvalid,
    input  wire         m_arready,

    // R channel
    input  wire [255:0] m_rdata,
    input  wire [1:0]   m_rresp,
    input  wire         m_rlast,
    input  wire [3:0]   m_rid,
    input  wire         m_rvalid,
    output wire         m_rready
);

    // ========================================================================
    // AW Channel: 512→256 conversion
    //
    // AWSIZE: 3'b110 (64B/beat) → 3'b101 (32B/beat)
    // AWLEN:  N → 2N+1 (double the beat count, minus 1 for len)
    //
    // AW is registered and sent to master side. Backpressure:
    //   s_awready = !aw_pending || m_awready
    // ========================================================================
    reg aw_pending;
    reg [31:0] aw_addr_saved;
    reg [7:0]  aw_len_saved;

    // s_awready: accept new AW when no pending AW or when pending AW is being accepted by master
    assign s_awready = !aw_pending;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            aw_pending   <= 1'b0;
            m_awvalid    <= 1'b0;
            m_awaddr     <= 32'd0;
            m_awlen      <= 8'd0;
            m_awsize     <= 3'd5;
            m_awburst    <= 2'd1;
            m_awprot     <= 3'd0;
            m_awid       <= 4'd0;
            m_awlock     <= 1'b0;
            m_awcache    <= 4'd0;
            m_awqos      <= 4'd0;
            m_awregion   <= 4'd0;
            aw_addr_saved<= 32'd0;
            aw_len_saved <= 8'd0;
        end else begin
            // Accept new AW from slave (DUT) side
            if (s_awvalid && s_awready && !aw_pending) begin
                aw_addr_saved <= s_awaddr;
                aw_len_saved  <= s_awlen;
                m_awaddr      <= s_awaddr;
                // AWLEN conversion: N → 2N+1 (e.g., 63 → 127)
                // +1 because: 63*2+1 = 127, correctly representing 128 beats-1
                m_awlen       <= {s_awlen[6:0], 1'b0} + 8'd1;
                m_awsize      <= 3'b101;          // 32 bytes/beat (256-bit)
                m_awburst     <= s_awburst;
                m_awprot      <= s_awprot;
                m_awid        <= s_awid;
                m_awlock      <= s_awlock;
                m_awcache     <= s_awcache;
                m_awqos       <= s_awqos;
                m_awregion    <= s_awregion;
                m_awvalid     <= 1'b1;
                aw_pending    <= 1'b1;
            end

            // Send AW to master (Interconnect) side
            if (m_awvalid && m_awready) begin
                m_awvalid  <= 1'b0;
                aw_pending <= 1'b0;
            end
        end
    end

    // ========================================================================
    // W Channel: 512→256 conversion
    //
    // FSM splits each 512-bit W beat into 2 × 256-bit W beats.
    // States: IDLE → SEND_LOW → SEND_HIGH → IDLE
    //
    // s_wready is asserted only in IDLE (when ready to accept next 512-bit beat).
    // m_wvalid follows the current FSM state.
    // m_wlast is asserted on the upper half of the LAST 512-bit beat.
    // ========================================================================
    localparam W_IDLE = 0, W_SEND_LOW = 1, W_SEND_HIGH = 2;
    reg [1:0] w_state;
    reg [511:0] w_data_saved;
    reg [63:0]  w_strb_saved;
    reg         w_last_saved;  // s_wlast of current 512-bit beat

    // s_wready: accept new 512-bit beat only when FSM is idle AND
    // the AW has been sent to the master side (prevents AW/W ordering
    // issues through the Interconnect).
    assign s_wready = (w_state == W_IDLE) && !aw_pending;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_state       <= W_IDLE;
            m_wvalid      <= 1'b0;
            m_wdata       <= 256'd0;
            m_wstrb       <= 32'd0;
            m_wlast       <= 1'b0;
            w_data_saved  <= 512'd0;
            w_strb_saved  <= 64'd0;
            w_last_saved  <= 1'b0;
        end else begin
            case (w_state)
                W_IDLE: begin
                    m_wvalid <= 1'b0;
                    m_wlast  <= 1'b0;
                    if (s_wvalid && s_wready) begin
                        // Accept 512-bit beat from DUT
                        w_data_saved   <= s_wdata;
                        w_strb_saved   <= s_wstrb;
                        w_last_saved   <= s_wlast;
                        // Output lower 256 bits
                        m_wdata        <= s_wdata[255:0];
                        m_wstrb        <= s_wstrb[31:0];
                        m_wvalid       <= 1'b1;
                        m_wlast        <= 1'b0;  // not last unless single-beat burst
                        w_state        <= W_SEND_LOW;
                    end
                end

                W_SEND_LOW: begin
                    if (m_wvalid && m_wready) begin
                        // Lower half sent; now send upper half
                        m_wdata   <= w_data_saved[511:256];
                        m_wstrb   <= w_strb_saved[63:32];
                        m_wvalid  <= 1'b1;
                        // m_wlast: asserted if this was the last 512-bit beat
                        // AND this is the upper 256-bit half
                        m_wlast   <= w_last_saved;
                        w_state   <= W_SEND_HIGH;
                    end
                end

                W_SEND_HIGH: begin
                    if (m_wvalid && m_wready) begin
                        m_wvalid       <= 1'b0;
                        m_wlast        <= 1'b0;
                        w_state        <= W_IDLE;
                    end
                end

                default: w_state <= W_IDLE;
            endcase
        end
    end

    // ========================================================================
    // B Channel: pass-through
    // The transaction ID and ordering are preserved.
    // ========================================================================
    assign s_bid   = m_bid;
    assign s_bresp = m_bresp;
    assign s_bvalid = m_bvalid;
    assign m_bready = s_bready;

    // ========================================================================
    // AR Channel: 512→256 conversion (mirrors AW)
    //
    // ARSIZE: 3'b110 (64B/beat) → 3'b101 (32B/beat)
    // ARLEN:  N → 2N+1
    // ========================================================================
    reg ar_pending;

    assign s_arready = !ar_pending;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ar_pending   <= 1'b0;
            m_arvalid    <= 1'b0;
            m_araddr     <= 32'd0;
            m_arlen      <= 8'd0;
            m_arsize     <= 3'd5;
            m_arburst    <= 2'd1;
            m_arprot     <= 3'd0;
            m_arid       <= 4'd0;
            m_arlock     <= 1'b0;
            m_arcache    <= 4'd0;
            m_arqos      <= 4'd0;
            m_arregion   <= 4'd0;
        end else begin
            if (s_arvalid && s_arready && !ar_pending) begin
                m_araddr   <= s_araddr;
                m_arlen    <= {s_arlen[6:0], 1'b0} + 8'd1;
                m_arsize   <= 3'b101;
                m_arburst  <= s_arburst;
                m_arprot   <= s_arprot;
                m_arid     <= s_arid;
                m_arlock   <= s_arlock;
                m_arcache  <= s_arcache;
                m_arqos    <= s_arqos;
                m_arregion <= s_arregion;
                m_arvalid  <= 1'b1;
                ar_pending <= 1'b1;
            end

            if (m_arvalid && m_arready) begin
                m_arvalid  <= 1'b0;
                ar_pending <= 1'b0;
            end
        end
    end

    // ========================================================================
    // R Channel: 256→512 conversion
    //
    // Merges 2 × 256-bit R beats → 1 × 512-bit R beat.
    // FSM: IDLE → COLLECT_LOW → COLLECT_HIGH → IDLE
    //
    // Both halves are latched so s_rvalid/s_rdata are stable even if
    // m_rvalid deasserts between 256-bit beats.
    // ========================================================================
    localparam R_IDLE = 0, R_COLLECT_LOW = 1, R_COLLECT_HIGH = 2;
    reg [1:0] r_state;
    reg [255:0] r_low_data;
    reg [255:0] r_high_data;
    reg [1:0]   r_low_resp;
    reg         r_high_last;

    // m_rready: accept 256-bit beats in IDLE and COLLECT_LOW states
    assign m_rready = (r_state == R_IDLE) || (r_state == R_COLLECT_LOW);

    // s_rdata/s_rvalid: presented in COLLECT_HIGH state
    assign s_rdata  = {r_high_data, r_low_data};
    assign s_rresp  = r_low_resp;        // response from lower half (typical AXI usage)
    assign s_rid    = m_rid;             // ID passes through
    assign s_rlast  = r_high_last;       // RLAST from upper 256-bit half
    assign s_rvalid = (r_state == R_COLLECT_HIGH);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_state     <= R_IDLE;
            r_low_data  <= 256'd0;
            r_high_data <= 256'd0;
            r_low_resp  <= 2'd0;
            r_high_last <= 1'b0;
        end else begin
            case (r_state)
                R_IDLE: begin
                    if (m_rvalid && m_rready) begin
                        r_low_data  <= m_rdata;
                        r_low_resp  <= m_rresp;
                        r_state     <= R_COLLECT_LOW;
                    end
                end

                R_COLLECT_LOW: begin
                    if (m_rvalid && m_rready) begin
                        r_high_data <= m_rdata;
                        r_high_last <= m_rlast;
                        r_state     <= R_COLLECT_HIGH;
                    end
                end

                R_COLLECT_HIGH: begin
                    // Present assembled 512-bit beat to DUT
                    if (s_rvalid && s_rready) begin
                        r_state <= R_IDLE;
                    end
                end

                default: r_state <= R_IDLE;
            endcase
        end
    end

endmodule
