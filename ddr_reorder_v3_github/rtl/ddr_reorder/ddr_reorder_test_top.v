`timescale 1ps / 1ps
// ============================================================================
// DDR Reorder Integration Test Top  (Verilog-2001 compatible)
//
// 3-Phase flow:
//   Phase 1 (PRELOAD): Write T-S-D-R test data  -> DDR src_addr (0x0000_0000)
//   Phase 2 (REORDER): ddr_pingpong_16ram_reorder_v3 reads src, writes dst
//   Phase 3 (VERIFY):  Read S-D-T-R data from dst_addr (0x1000_0000), compare
// ============================================================================

module ddr_reorder_test_top #(
    parameter AXI_DATA_WIDTH  = 512,
    parameter AXI_ADDR_WIDTH  = 32,
    parameter AXI_ID_WIDTH    = 4,
    parameter BURST_LEN       = 64,
    parameter D_GROUP_NUM     = 8,
    parameter T_NUM           = 8,
    parameter S_NUM           = 1024,
    parameter D_PER_BURST     = 64,
    parameter BURST_NUM       = 65536,
    parameter SRC_ADDR        = 32'h00000000,
    parameter DST_ADDR        = 32'h20000000
) (
    input  wire         i_clk,
    input  wire         i_rst,
    input  wire         i_start,
    output wire         o_done,
    output wire [31:0]  o_status,
    // AW
    input  wire                         i_axi_awready,
    output wire                         o_axi_awvalid,
    output wire [AXI_ID_WIDTH-1:0]      o_axi_awid,
    output wire [AXI_ADDR_WIDTH-1:0]    o_axi_awaddr,
    output wire [7:0]                   o_axi_awlen,
    output wire [2:0]                   o_axi_awsize,
    output wire [1:0]                   o_axi_awburst,
    output wire [3:0]                   o_axi_awcache,
    output wire [2:0]                   o_axi_awprot,
    // W
    input  wire                         i_axi_wready,
    output wire                         o_axi_wvalid,
    output wire [AXI_DATA_WIDTH-1:0]    o_axi_wdata,
    output wire [63:0]                  o_axi_wstrb,
    output wire                         o_axi_wlast,
    // B
    output wire                         o_axi_bready,
    input  wire [AXI_ID_WIDTH-1:0]      i_axi_bid,
    input  wire [1:0]                   i_axi_bresp,
    input  wire                         i_axi_bvalid,
    // AR
    input  wire                         i_axi_arready,
    output wire                         o_axi_arvalid,
    output wire [AXI_ID_WIDTH-1:0]      o_axi_arid,
    output wire [AXI_ADDR_WIDTH-1:0]    o_axi_araddr,
    output wire [7:0]                   o_axi_arlen,
    output wire [2:0]                   o_axi_arsize,
    output wire [1:0]                   o_axi_arburst,
    output wire [3:0]                   o_axi_arcache,
    output wire [2:0]                   o_axi_arprot,
    // R
    output wire                         o_axi_rready,
    input  wire [AXI_ID_WIDTH-1:0]      i_axi_rid,
    input  wire [AXI_DATA_WIDTH-1:0]    i_axi_rdata,
    input  wire [1:0]                   i_axi_rresp,
    input  wire                         i_axi_rlast,
    input  wire                         i_axi_rvalid,
    // Debug
    output wire [3:0]                   dbg_phase,
    output wire [15:0]                  dbg_prel_burst,
    output wire [15:0]                  dbg_verify_cnt,
    output wire [15:0]                  dbg_err_cnt,
    output wire [31:0]                  dbg_first_err_actual,
    output wire [31:0]                  dbg_first_err_expected,
    // BRAM debug (Phase 2 reorder observation)
    output wire [9:0]                   dbg_ram_rd_addr,
    output wire [31:0]                  dbg_ram_rd_data_l0,
    output wire [5:0]                   dbg_beat_cnt,
    output wire [2:0]                   dbg_wr_sub_burst,
    output wire                         dbg_state_wr_data,
    output wire [15:0]                  dbg_bram_overlap_cnt,
    // Error data export (for PCIe XDMA / MATLAB analysis)
    output wire                         o_first_err_valid,
    output wire [15:0]                  o_first_err_burst,
    output wire [5:0]                   o_first_err_beat,
    output wire [3:0]                   o_first_err_lane,
    output wire [31:0]                  o_first_err_expected,
    output wire [31:0]                  o_first_err_actual,
    output wire [15:0]                  o_err_cnt,
    output wire [3:0]                   o_phase
);

    // ========================================================================
    // State Machine
    // ========================================================================
    localparam PH_IDLE    = 4'd0;
    localparam PH_PRELOAD = 4'd1;
    localparam PH_REORDER = 4'd2;
    localparam PH_VERIFY  = 4'd3;
    localparam PH_DONE    = 4'd4;

    reg [3:0] phase, next_phase;
    reg       test_done;
    wire      reorder_done;
    wire      reorder_busy;

    // Forward declarations for signals used across always blocks
    reg        preload_done;
    reg        verify_done;
    reg [15:0] prel_burst_cnt;
    reg [5:0]  prel_beat_cnt;
    reg        prel_awvalid_r, prel_wvalid_r;
    reg [1:0]  prel_state;
    reg        veri_arvalid_r;

    // Preload FSM constants and handshake wires (used in counter logic before declared)
    localparam PS_IDLE = 2'd0;
    localparam PS_AW   = 2'd1;
    localparam PS_W    = 2'd2;
    localparam PS_B    = 2'd3;
    wire prel_aw_handshake = prel_awvalid_r && i_axi_awready;
    wire prel_w_handshake  = prel_wvalid_r  && i_axi_wready;

    always @(posedge i_clk) begin
        if (i_rst)                    phase <= PH_IDLE;
        else                          phase <= next_phase;
    end

    always @(*) begin
        next_phase = phase;
        case (phase)
            PH_IDLE:    if (i_start)              next_phase = PH_PRELOAD;
            PH_PRELOAD: if (preload_done)          next_phase = PH_REORDER;
            PH_REORDER: if (reorder_done)          next_phase = PH_VERIFY;
            PH_VERIFY:  if (verify_done)           next_phase = PH_DONE;
            PH_DONE:    ;
            default:    next_phase = PH_IDLE;
        endcase
    end

    always @(posedge i_clk) begin
        if (i_rst)            test_done <= 1'b0;
        else if (phase == PH_DONE) test_done <= 1'b1;
        else if (i_start)     test_done <= 1'b0;
    end

    assign o_done   = test_done;
    assign dbg_phase = phase;

    // ========================================================================
    // Preload data: sequential counter — element = (burst*64 + beat)*16 + lane
    // Pure bit concatenation, no multiplier: {burst[15:0], beat[5:0], 4'd0} + lane
    // Total: 65536*64*16 = 67,108,864 elements (0x0000_0000 .. 0x03FF_FFFF)
    // ========================================================================
    wire [31:0] prel_base_val;
    assign prel_base_val = {prel_burst_cnt[15:0], prel_beat_cnt[5:0], 4'd0};

    // ========================================================================
    // Forward declarations for preload/reorder/verify AXI signals
    // (used by arbiter below, defined in their respective phases later)
    // ========================================================================
    wire        prel_axi_awvalid;
    wire [31:0] prel_axi_awaddr;
    wire        prel_axi_wvalid;
    wire [511:0] prel_axi_wdata;
    wire        prel_axi_wlast;
    wire        reorder_axi_awvalid;
    wire [31:0] reorder_axi_awaddr;
    wire        reorder_axi_wvalid;
    wire [511:0] reorder_axi_wdata;
    wire        reorder_axi_wlast;
    wire        reorder_axi_arvalid;
    wire [31:0] reorder_axi_araddr;
    wire        veri_axi_arvalid;
    wire [31:0] veri_axi_araddr;

    // ========================================================================
    // AXI Arbiter
    // ========================================================================
    wire ph_preload_active = (phase == PH_PRELOAD);
    wire ph_reorder_active = (phase == PH_REORDER);
    wire ph_verify_active  = (phase == PH_VERIFY);

    assign o_axi_awvalid  = ph_preload_active ? prel_axi_awvalid  :
                            ph_reorder_active ? reorder_axi_awvalid :
                            ph_verify_active  ? 1'b0 : 1'b0;
    assign o_axi_awid     = ph_preload_active ? 4'hA : 4'hB;
    assign o_axi_awaddr   = ph_preload_active ? prel_axi_awaddr   :
                            ph_reorder_active ? reorder_axi_awaddr :
                            ph_verify_active  ? 32'd0 : 32'd0;
    assign o_axi_awlen    = ph_reorder_active ? 8'd63 : 8'd63;
    assign o_axi_awsize   = 3'd6;
    assign o_axi_awburst  = 2'd1;
    assign o_axi_awcache  = 4'd0;
    assign o_axi_awprot   = 3'd0;

    assign o_axi_wvalid   = ph_preload_active ? prel_axi_wvalid  :
                            ph_reorder_active ? reorder_axi_wvalid : 1'b0;
    assign o_axi_wdata    = ph_preload_active ? prel_axi_wdata   :
                            ph_reorder_active ? reorder_axi_wdata  : 512'd0;
    assign o_axi_wstrb    = {64{1'b1}};
    assign o_axi_wlast    = ph_preload_active ? prel_axi_wlast   :
                            ph_reorder_active ? reorder_axi_wlast  : 1'b0;

    assign o_axi_bready   = 1'b1;

    assign o_axi_arvalid  = ph_reorder_active ? reorder_axi_arvalid :
                            ph_verify_active  ? veri_axi_arvalid : 1'b0;
    assign o_axi_arid     = 4'hB;
    assign o_axi_araddr   = ph_reorder_active ? reorder_axi_araddr :
                            ph_verify_active  ? veri_axi_araddr  : 32'd0;
    assign o_axi_arlen    = 8'd63;
    assign o_axi_arsize   = 3'd6;
    assign o_axi_arburst  = 2'd1;
    assign o_axi_arcache  = 4'd0;
    assign o_axi_arprot   = 3'd0;

    assign o_axi_rready   = 1'b1;

    // ========================================================================
    // Phase 1: Preload T-S-D-R data to SRC_ADDR
    // ========================================================================
    reg [31:0] prel_awaddr_r;
    // NOTE (2026-07-21): wdata/wlast are COMBINATIONAL from prel_beat_cnt.
    // The previous registered version (prel_wdata_r/prel_wlast_r <= f(beat_cnt))
    // lagged the counter by one beat: after any accepted W beat the register
    // still held the PREVIOUS beat's data, so two consecutive handshakes
    // (wready=1 on back-to-back cycles) wrote duplicated/shifted data, and
    // wlast only aligned if a stall happened on the first beat_cnt==63 cycle.
    // MIG wready timing is non-deterministic → run-to-run drifting err_cnt.

    // Build 512-bit write data: 16 lanes, each = prel_base_val + lane_idx
    wire [511:0] prel_beat_data;
    genvar gi;
    generate
        for (gi = 0; gi < 16; gi = gi + 1) begin : gen_prel
            assign prel_beat_data[(gi*32+31):(gi*32)] = prel_base_val + gi[3:0];
        end
    endgenerate

    always @(posedge i_clk) begin
        if (i_rst) begin
            prel_state     <= PS_IDLE;
            prel_burst_cnt <= 16'd0;
            prel_beat_cnt  <= 6'd0;
            prel_awvalid_r <= 1'b0;
            prel_wvalid_r  <= 1'b0;
            preload_done   <= 1'b0;
        end else if (phase == PH_PRELOAD) begin
            preload_done <= 1'b0;
            case (prel_state)
                PS_IDLE: begin
                    prel_burst_cnt <= 16'd0;
                    prel_beat_cnt  <= 6'd0;
                    prel_state     <= PS_AW;
                end

                PS_AW: begin
                    prel_awaddr_r  <= SRC_ADDR + (prel_burst_cnt * 4096);
                    prel_awvalid_r <= 1'b1;
                    if (prel_aw_handshake) begin
                        prel_awvalid_r <= 1'b0;
                        prel_beat_cnt  <= 6'd0;
                        prel_state     <= PS_W;
                    end
                end

                PS_W: begin
                    prel_wvalid_r <= 1'b1;
                    if (prel_w_handshake) begin
                        if (prel_beat_cnt == 63) begin
                            prel_wvalid_r <= 1'b0;
                            if (prel_burst_cnt >= BURST_NUM - 1)
                                prel_state <= PS_B;
                            else
                                prel_state <= PS_AW;
                            prel_burst_cnt <= prel_burst_cnt + 16'd1;
                        end else begin
                            prel_beat_cnt <= prel_beat_cnt + 6'd1;
                        end
                    end
                end

                PS_B: begin
                    if (i_axi_bvalid) begin
                        preload_done <= 1'b1;
                        prel_state   <= PS_IDLE;
                    end
                end

                default: prel_state <= PS_IDLE;
            endcase
        end else begin
            prel_state     <= PS_IDLE;
            prel_awvalid_r <= 1'b0;
            prel_wvalid_r  <= 1'b0;
        end
    end

    assign prel_axi_awvalid = prel_awvalid_r;
    assign prel_axi_awaddr  = prel_awaddr_r;
    assign prel_axi_wvalid  = prel_wvalid_r;
    // Combinational wdata/wlast: always track the CURRENT beat_cnt, so the
    // data is correct on every handshake regardless of wready stall pattern.
    // prel_beat_data = {burst, beat, 4'd0} + lane → low 4 bits only, no real
    // adder in the path (synthesis reduces it to wiring through the arbiter MUX).
    assign prel_axi_wdata   = prel_beat_data;
    assign prel_axi_wlast   = (prel_beat_cnt == 6'd63) && (prel_state == PS_W);

    assign dbg_prel_burst = prel_burst_cnt;

    // ========================================================================
    // Phase 2: Reorder
    // ========================================================================
    wire reorder_rst_n = ~i_rst;

    reg  reorder_start_r;
    always @(posedge i_clk) begin
        if (i_rst)
            reorder_start_r <= 1'b0;
        else
            reorder_start_r <= (phase == PH_REORDER) && !reorder_busy && !reorder_done;
    end

    wire [3:0]  reorder_dbg_state;
    wire [15:0] reorder_dbg_burst_cnt;
    wire [15:0] reorder_dbg_s_cnt;
    wire [15:0] reorder_dbg_d_group_cnt;
    wire [15:0] reorder_dbg_wr_burst_cnt;
    // BRAM debug wires for ILA observation
    wire [9:0]  bram_rd_addr;
    wire [31:0] bram_rd_data_l0;
    wire [5:0]  bram_beat_cnt;
    wire [2:0]  bram_wr_sub_burst;
    wire        bram_state_wr_data;
    wire [15:0] bram_overlap_cnt;

    ddr_pingpong_16ram_reorder_v3 u_reorder (
        .clk             (i_clk),
        .rst_n           (reorder_rst_n),
        .i_start         (reorder_start_r),
        .i_ddr_src_addr  (SRC_ADDR),
        .i_ddr_dst_addr  (DST_ADDR),
        .i_burst_num     (BURST_NUM),
        .i_t_start       (3'd0),
        .i_s_start       (16'd0),
        .i_s_num         (S_NUM),
        .o_done          (reorder_done),
        .o_busy          (reorder_busy),
        .m_axi_awaddr    (reorder_axi_awaddr),
        .m_axi_awlen     (),
        .m_axi_awsize    (),
        .m_axi_awburst   (),
        .m_axi_awprot    (),
        .m_axi_awid      (),
        .m_axi_awlock    (),
        .m_axi_awcache   (),
        .m_axi_awqos     (),
        .m_axi_awregion  (),
        .m_axi_awvalid   (reorder_axi_awvalid),
        .m_axi_awready   (i_axi_awready),
        .m_axi_wdata     (reorder_axi_wdata),
        .m_axi_wstrb     (),
        .m_axi_wlast     (reorder_axi_wlast),
        .m_axi_wvalid    (reorder_axi_wvalid),
        .m_axi_wready    (i_axi_wready),
        .m_axi_bresp     (i_axi_bresp),
        .m_axi_bvalid    (i_axi_bvalid),
        .m_axi_bid       (i_axi_bid),
        .m_axi_bready    (),
        .m_axi_araddr    (reorder_axi_araddr),
        .m_axi_arlen     (),
        .m_axi_arsize    (),
        .m_axi_arburst   (),
        .m_axi_arprot    (),
        .m_axi_arid      (),
        .m_axi_arlock    (),
        .m_axi_arcache   (),
        .m_axi_arqos     (),
        .m_axi_arregion  (),
        .m_axi_arvalid   (reorder_axi_arvalid),
        .m_axi_arready   (i_axi_arready),
        .m_axi_rdata     (i_axi_rdata),
        .m_axi_rresp     (i_axi_rresp),
        .m_axi_rlast     (i_axi_rlast),
        .m_axi_rvalid    (i_axi_rvalid),
        .m_axi_rid       (i_axi_rid),
        .m_axi_rready    (),
        .dbg_ram_wr_en       (),
        .dbg_ram_wr_addr     (),
        .dbg_ram_rd_data_0   (bram_rd_data_l0),
        .dbg_ram_rd_en       (),
        .dbg_ram_rd_addr     (bram_rd_addr),
        .dbg_state_wr_data   (bram_state_wr_data),
        .dbg_state           (reorder_dbg_state),
        .dbg_burst_cnt       (reorder_dbg_burst_cnt),
        .dbg_beat_cnt        (bram_beat_cnt),
        .dbg_t_cnt           (),
        .dbg_s_cnt           (reorder_dbg_s_cnt),
        .dbg_d_group_cnt     (reorder_dbg_d_group_cnt),
        .dbg_wr_sub_burst    (bram_wr_sub_burst),
        .dbg_wr_burst_cnt    (reorder_dbg_wr_burst_cnt),
        .dbg_pp_wr_sel       (),
        .dbg_pp_rd_sel       (),
        .dbg_bram_overlap_cnt(bram_overlap_cnt)
    );

    // ========================================================================
    // Phase 3: Verify S-D-T-R output
    // ========================================================================
    reg [15:0] veri_burst_cnt;
    reg [5:0]  veri_beat_cnt;
    reg [1:0]  veri_state;
    reg [31:0] veri_araddr_r;
    reg [15:0] err_cnt;
    reg [15:0] verify_cnt;

    // First-error capture registers (latched on first mismatch in Phase 3)
    reg        first_err_valid;
    reg [15:0] first_err_burst;
    reg [5:0]  first_err_beat;
    reg [3:0]  first_err_lane;
    reg [31:0] first_err_expected;
    reg [31:0] first_err_actual;

    // ── 4-stage verify pipeline ──
    // Stage 0→1 (r_handshake): capture raw i_axi_rdata + context into s1 registers.
    //   This breaks the 7-LUT combinational path from MIG internal FIFO counters.
    // Stage 1→2 (next cycle):  PURE REGISTER COPY into s2 (comparators feed the
    //   D inputs).  No popcount/encoder/mux in this cycle.
    // Stage 2→3 (cycle after): popcount + one-hot priority encode + AND-OR mux
    //   from s2 registers into pipe registers (~3 LUT levels).
    // Stage 3→4 (cycle after): accumulate pipe into err_cnt / first_err.
    //
    // (2026-07-20: stage 1→2 split added — the old single-cycle
    //  compare→popcount→16-level nested-ternary-encode→indexed-mux chain was
    //  the last WNS violator: -0.074ns, 12 endpoints, impl_1 round 4.)
    //
    // Stage 2 pipe registers (driven by Stage 1→2 transition)
    reg        veri_pipe_valid;
    reg [4:0]  veri_pipe_err_inc;
    reg [31:0] veri_pipe_expected;
    reg [5:0]  veri_pipe_beat;
    reg [15:0] veri_pipe_burst;
    reg [3:0]  veri_pipe_lane;
    reg [31:0] veri_pipe_actual;

    // Stage 1 registers (captured on r_handshake)
    reg [511:0] veri_rdata_s1;
    reg [15:0]  veri_burst_cnt_s1;
    reg [5:0]   veri_beat_cnt_s1;
    reg         veri_s1_valid;

    // Stage 2 registers: comparison RESULTS captured from stage-1 wires.
    // Splits the old single-cycle compare -> popcount -> priority-encode ->
    // indexed-mux chain (6+ LUT levels; WNS -0.074ns, 12 endpoints,
    // impl_1 @2026-07-20) into two cycles of ~3 levels each.
    reg         veri_s2_valid;
    reg [15:0]  veri_lane_err_s2;
    reg [31:0]  veri_base_val_s2;
    reg [511:0] veri_rdata_s2;
    reg [15:0]  veri_burst_cnt_s2;
    reg [5:0]   veri_beat_cnt_s2;

    wire veri_ar_handshake = veri_arvalid_r && i_axi_arready;
    wire veri_r_handshake  = i_axi_rvalid   && o_axi_rready;

    // Combinational error detection computed FROM STAGE-1 REGISTERS.
    // This decouples the MIG-internal FIFO counter→rdata delay from the
    // comparator+popcount delay — the two are now in separate clock cycles.
    //
    // Reorder-aware expected value: maps DST (burst, beat) back to SRC position.
    // DST burst M structure: M = {S[9:0], dg[2:0], W[2:0]} where S=M[15:6], dg=M[5:3], W=M[2:0]
    // BRAM mapping: T_src = B[2:0], sb_src = W, di_src = B[5:3]
    //   SRC_beat = {sb_src, di_src} = {M[2:0], B[5:3]}
    //   SRC_burst = T_src*8192 + S*8 + dg = B[2:0]*8192 + M[15:6]*8 + M[5:3]
    // expected = (SRC_burst*64 + SRC_beat)*16 + lane = {SRC_burst, SRC_beat, 4'd0} + lane
    wire [15:0] veri_src_burst;
    wire [5:0]  veri_src_beat;
    assign veri_src_burst = {veri_beat_cnt_s1[2:0], 13'd0} + {veri_burst_cnt_s1[15:6], 3'd0} + {13'd0, veri_burst_cnt_s1[5:3]};
    assign veri_src_beat  = {veri_burst_cnt_s1[2:0], veri_beat_cnt_s1[5:3]};
    wire [31:0] veri_base_val;
    assign veri_base_val = {veri_src_burst[15:0], veri_src_beat[5:0], 4'd0};

    // Single set of 16 comparisons — computed from stage-1 registered data
    wire lane_err_0  = (veri_rdata_s1[31:0]    !== veri_base_val + 32'd0);
    wire lane_err_1  = (veri_rdata_s1[63:32]   !== veri_base_val + 32'd1);
    wire lane_err_2  = (veri_rdata_s1[95:64]   !== veri_base_val + 32'd2);
    wire lane_err_3  = (veri_rdata_s1[127:96]  !== veri_base_val + 32'd3);
    wire lane_err_4  = (veri_rdata_s1[159:128] !== veri_base_val + 32'd4);
    wire lane_err_5  = (veri_rdata_s1[191:160] !== veri_base_val + 32'd5);
    wire lane_err_6  = (veri_rdata_s1[223:192] !== veri_base_val + 32'd6);
    wire lane_err_7  = (veri_rdata_s1[255:224] !== veri_base_val + 32'd7);
    wire lane_err_8  = (veri_rdata_s1[287:256] !== veri_base_val + 32'd8);
    wire lane_err_9  = (veri_rdata_s1[319:288] !== veri_base_val + 32'd9);
    wire lane_err_10 = (veri_rdata_s1[351:320] !== veri_base_val + 32'd10);
    wire lane_err_11 = (veri_rdata_s1[383:352] !== veri_base_val + 32'd11);
    wire lane_err_12 = (veri_rdata_s1[415:384] !== veri_base_val + 32'd12);
    wire lane_err_13 = (veri_rdata_s1[447:416] !== veri_base_val + 32'd13);
    wire lane_err_14 = (veri_rdata_s1[479:448] !== veri_base_val + 32'd14);
    wire lane_err_15 = (veri_rdata_s1[511:480] !== veri_base_val + 32'd15);

    // ── Stage-2 combinational logic (all inputs are s2 REGISTERS) ──
    // Popcount of the 16-bit lane-error vector (A1 fix: per-lane accumulation)
    wire [4:0] veri_err_inc =
        {4'd0, veri_lane_err_s2[0]}  + {4'd0, veri_lane_err_s2[1]}  +
        {4'd0, veri_lane_err_s2[2]}  + {4'd0, veri_lane_err_s2[3]}  +
        {4'd0, veri_lane_err_s2[4]}  + {4'd0, veri_lane_err_s2[5]}  +
        {4'd0, veri_lane_err_s2[6]}  + {4'd0, veri_lane_err_s2[7]}  +
        {4'd0, veri_lane_err_s2[8]}  + {4'd0, veri_lane_err_s2[9]}  +
        {4'd0, veri_lane_err_s2[10]} + {4'd0, veri_lane_err_s2[11]} +
        {4'd0, veri_lane_err_s2[12]} + {4'd0, veri_lane_err_s2[13]} +
        {4'd0, veri_lane_err_s2[14]} + {4'd0, veri_lane_err_s2[15]};

    // First-error lane: one-hot isolate the lowest set bit (lane 0 = highest
    // priority), then binary-encode.  Replaces the 16-deep nested-ternary
    // priority chain that dominated the -0.074ns failing paths.
    wire [15:0] lane_err_onehot = veri_lane_err_s2 & (~veri_lane_err_s2 + 16'd1);
    wire [3:0] first_err_lane_enc = {
        |lane_err_onehot[15:8],                          // bit3
        |(lane_err_onehot & 16'hF0F0),                   // bit2
        |(lane_err_onehot & 16'hCCCC),                   // bit1
        |(lane_err_onehot & 16'hAAAA)                    // bit0
    };

    // AND-OR mux for actual data (select is the one-hot vector, not a
    // binary index — no decoder in front of the mux)
    wire [31:0] veri_actual_sel =
          ({32{lane_err_onehot[0]}}  & veri_rdata_s2[31:0])
        | ({32{lane_err_onehot[1]}}  & veri_rdata_s2[63:32])
        | ({32{lane_err_onehot[2]}}  & veri_rdata_s2[95:64])
        | ({32{lane_err_onehot[3]}}  & veri_rdata_s2[127:96])
        | ({32{lane_err_onehot[4]}}  & veri_rdata_s2[159:128])
        | ({32{lane_err_onehot[5]}}  & veri_rdata_s2[191:160])
        | ({32{lane_err_onehot[6]}}  & veri_rdata_s2[223:192])
        | ({32{lane_err_onehot[7]}}  & veri_rdata_s2[255:224])
        | ({32{lane_err_onehot[8]}}  & veri_rdata_s2[287:256])
        | ({32{lane_err_onehot[9]}}  & veri_rdata_s2[319:288])
        | ({32{lane_err_onehot[10]}} & veri_rdata_s2[351:320])
        | ({32{lane_err_onehot[11]}} & veri_rdata_s2[383:352])
        | ({32{lane_err_onehot[12]}} & veri_rdata_s2[415:384])
        | ({32{lane_err_onehot[13]}} & veri_rdata_s2[447:416])
        | ({32{lane_err_onehot[14]}} & veri_rdata_s2[479:448])
        | ({32{lane_err_onehot[15]}} & veri_rdata_s2[511:480]);

    always @(posedge i_clk) begin
        if (i_rst) begin
            veri_state      <= 2'd0;
            veri_burst_cnt  <= 16'd0;
            veri_beat_cnt   <= 6'd0;
            veri_arvalid_r  <= 1'b0;
            verify_done     <= 1'b0;
            err_cnt         <= 16'd0;
            verify_cnt      <= 16'd0;
            first_err_valid <= 1'b0;
            veri_pipe_valid  <= 1'b0;
            veri_s2_valid    <= 1'b0;
            veri_s1_valid    <= 1'b0;
        end else if (phase == PH_VERIFY) begin
            verify_done <= 1'b0;
            case (veri_state)
                2'd0: begin
                    veri_araddr_r  <= DST_ADDR + (veri_burst_cnt * 4096);
                    veri_arvalid_r <= 1'b1;
                    if (veri_ar_handshake) begin
                        veri_arvalid_r <= 1'b0;
                        veri_beat_cnt  <= 6'd0;
                        veri_state     <= 2'd1;
                    end
                end

                 2'd1: begin
                    // === Stage 3→4: accumulate pipe (result from 3 cycles ago) ===
                    if (veri_pipe_valid) begin
                        err_cnt <= err_cnt + {11'd0, veri_pipe_err_inc};
                        if (veri_pipe_err_inc > 0 && !first_err_valid) begin
                            first_err_valid    <= 1'b1;
                            first_err_burst    <= veri_pipe_burst;
                            first_err_beat     <= veri_pipe_beat;
                            first_err_expected <= veri_pipe_expected;
                            first_err_actual   <= veri_pipe_actual;
                            first_err_lane     <= veri_pipe_lane;
                        end
                        veri_pipe_valid <= 1'b0;  // consumed; S2→3 may overwrite with 1'b1
                    end

                    // === Stage 2→3: popcount/encode/mux from s2 registers → pipe ===
                    // (~3 LUT levels from registers: adder tree + one-hot AND-OR)
                    if (veri_s2_valid) begin
                        veri_pipe_valid    <= 1'b1;
                        veri_pipe_err_inc  <= veri_err_inc;
                        veri_pipe_expected <= veri_base_val_s2;
                        veri_pipe_beat     <= veri_beat_cnt_s2;
                        veri_pipe_burst    <= veri_burst_cnt_s2;
                        veri_pipe_lane     <= first_err_lane_enc;
                        veri_pipe_actual   <= veri_actual_sel;
                        veri_s2_valid      <= 1'b0;
                    end

                    // === Stage 1→2: PURE REGISTER COPY s1 → s2 ===
                    // Comparators (lane_err_*) feed the D inputs directly;
                    // no popcount/encoder/mux in this cycle.
                    if (veri_s1_valid) begin
                        veri_s2_valid     <= 1'b1;
                        veri_lane_err_s2  <= {lane_err_15, lane_err_14, lane_err_13, lane_err_12,
                                              lane_err_11, lane_err_10, lane_err_9,  lane_err_8,
                                              lane_err_7,  lane_err_6,  lane_err_5,  lane_err_4,
                                              lane_err_3,  lane_err_2,  lane_err_1,  lane_err_0};
                        veri_base_val_s2  <= veri_base_val;
                        veri_rdata_s2     <= veri_rdata_s1;
                        veri_burst_cnt_s2 <= veri_burst_cnt_s1;
                        veri_beat_cnt_s2  <= veri_beat_cnt_s1;
                        veri_s1_valid     <= 1'b0;
                    end

                    // === Stage 0→1: capture raw rdata on handshake ===
                    if (veri_r_handshake) begin
                        verify_cnt       <= verify_cnt + 16'd1;
                        veri_rdata_s1    <= i_axi_rdata;
                        veri_beat_cnt_s1 <= veri_beat_cnt;
                        veri_burst_cnt_s1<= veri_burst_cnt;
                        veri_s1_valid    <= 1'b1;

                        if (i_axi_rlast)
                            veri_state <= 2'd2;
                        else
                            veri_beat_cnt <= veri_beat_cnt + 6'd1;
                    end else if (!veri_s1_valid && !veri_s2_valid) begin
                        // No new data anywhere upstream: pipe drains.
                        // (!veri_s2_valid term is REQUIRED — otherwise this
                        //  branch would clobber the S2→3 transfer above when
                        //  s1 is empty but s2 holds a pending beat.)
                        veri_pipe_valid <= 1'b0;
                    end
                end

                2'd2: begin
                    // Drain the 4-stage pipeline (up to 3 residual entries on
                    // entry: one in pipe, one in s2, one in s1).  Each stage
                    // advances every cycle, so drain takes 3 cycles total.

                    // First: accumulate any pending pipe entry
                    if (veri_pipe_valid) begin
                        err_cnt <= err_cnt + {11'd0, veri_pipe_err_inc};
                        if (veri_pipe_err_inc > 0 && !first_err_valid) begin
                            first_err_valid    <= 1'b1;
                            first_err_burst    <= veri_pipe_burst;
                            first_err_beat     <= veri_pipe_beat;
                            first_err_expected <= veri_pipe_expected;
                            first_err_actual   <= veri_pipe_actual;
                            first_err_lane     <= veri_pipe_lane;
                        end
                        veri_pipe_valid <= 1'b0;
                    end

                    // Then: move s2→pipe if available (same logic as 2'd1)
                    if (veri_s2_valid) begin
                        veri_pipe_valid    <= 1'b1;
                        veri_pipe_err_inc  <= veri_err_inc;
                        veri_pipe_expected <= veri_base_val_s2;
                        veri_pipe_beat     <= veri_beat_cnt_s2;
                        veri_pipe_burst    <= veri_burst_cnt_s2;
                        veri_pipe_lane     <= first_err_lane_enc;
                        veri_pipe_actual   <= veri_actual_sel;
                        veri_s2_valid      <= 1'b0;
                    end

                    // Then: move s1→s2 if available (pure register copy)
                    if (veri_s1_valid) begin
                        veri_s2_valid     <= 1'b1;
                        veri_lane_err_s2  <= {lane_err_15, lane_err_14, lane_err_13, lane_err_12,
                                              lane_err_11, lane_err_10, lane_err_9,  lane_err_8,
                                              lane_err_7,  lane_err_6,  lane_err_5,  lane_err_4,
                                              lane_err_3,  lane_err_2,  lane_err_1,  lane_err_0};
                        veri_base_val_s2  <= veri_base_val;
                        veri_rdata_s2     <= veri_rdata_s1;
                        veri_burst_cnt_s2 <= veri_burst_cnt_s1;
                        veri_beat_cnt_s2  <= veri_beat_cnt_s1;
                        veri_s1_valid     <= 1'b0;
                    end

                    if (!veri_pipe_valid && !veri_s2_valid && !veri_s1_valid) begin
                        // Pipeline fully drained
                        veri_state <= 2'd0;
                        if (veri_burst_cnt >= BURST_NUM - 1)
                            verify_done <= 1'b1;
                        else
                            veri_burst_cnt <= veri_burst_cnt + 16'd1;
                    end
                end

                default: veri_state <= 2'd0;
            endcase
        end else if (i_start) begin
            first_err_valid <= 1'b0;
            veri_pipe_valid  <= 1'b0;
            veri_s2_valid    <= 1'b0;
            veri_s1_valid    <= 1'b0;
        end else begin
            veri_state     <= 2'd0;
            veri_arvalid_r <= 1'b0;
        end
    end

    assign veri_axi_arvalid = veri_arvalid_r;
    assign veri_axi_araddr  = veri_araddr_r;

    // During PHASE_DONE: show first-error info on debug ports
    // verify_cnt = {valid, lane[3:0], beat[5:0], expected[4:0]} — 16 bits
    // err_cnt    = first_err_expected[15:0] — lower 16 bits of expected value
    wire [15:0] first_err_display;
    assign first_err_display = {first_err_valid, first_err_lane[3:0], first_err_beat[5:0], first_err_expected[4:0]};

    assign dbg_verify_cnt = (phase == PH_DONE)    ? first_err_display :
                            (phase == PH_REORDER) ? reorder_dbg_burst_cnt : verify_cnt;
    assign dbg_err_cnt    = (phase == PH_DONE)    ? first_err_expected[15:0] :
                            (phase == PH_REORDER) ? {12'd0, reorder_dbg_state} : err_cnt;

    // BRAM debug outputs (valid during Phase 2 reorder)
    assign dbg_ram_rd_addr    = bram_rd_addr;
    assign dbg_ram_rd_data_l0 = bram_rd_data_l0;
    assign dbg_beat_cnt       = bram_beat_cnt;
    assign dbg_wr_sub_burst   = bram_wr_sub_burst;
    assign dbg_state_wr_data  = bram_state_wr_data;
    assign dbg_bram_overlap_cnt = bram_overlap_cnt;
    assign dbg_first_err_actual   = first_err_actual;
    assign dbg_first_err_expected = first_err_expected;

    // Error data export ports (for PCIe XDMA)
    assign o_first_err_valid    = first_err_valid;
    assign o_first_err_burst    = first_err_burst;
    assign o_first_err_beat     = first_err_beat;
    assign o_first_err_lane     = first_err_lane;
    assign o_first_err_expected = first_err_expected;
    assign o_first_err_actual   = first_err_actual;
    assign o_err_cnt            = err_cnt;
    assign o_phase              = phase;

    // ========================================================================
    // Status
    // ========================================================================
    assign o_status = {phase[1:0], err_cnt, 12'd0, reorder_busy, test_done};

endmodule
