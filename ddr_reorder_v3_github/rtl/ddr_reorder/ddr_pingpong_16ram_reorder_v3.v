`timescale 1ns / 1ps
module ddr_pingpong_16ram_reorder_v3 #(
    parameter AXI_DATA_WIDTH = 512,
    parameter AXI_ADDR_WIDTH = 32,
    parameter BURST_LEN      = 64,
    parameter NUM_RAM        = 16,
    parameter RAM_DATA_WIDTH = 32,
    parameter T_NUM          = 8,
    parameter D_PER_BURST    = 64,
    parameter D_GROUP_NUM    = 8,
    parameter S_MAX          = 1024,
    parameter RAM_DEPTH      = 1024,
    parameter RAM_ADDR_WIDTH = 10,
    parameter BEAT_BYTES     = 64,
    parameter BURST_BYTES    = 4096,
    parameter AWLEN_VAL      = 63
)(
    input  wire                      clk, rst_n,
    input  wire                      i_start,
    input  wire [AXI_ADDR_WIDTH-1:0] i_ddr_src_addr, i_ddr_dst_addr,
    input  wire [16:0]               i_burst_num,
    input  wire [2:0]                i_t_start,
    input  wire [15:0]               i_s_start, i_s_num,
    output wire                      o_done, o_busy,
    // AXI4 AW
    output wire [AXI_ADDR_WIDTH-1:0] m_axi_awaddr,
    output wire [7:0]                m_axi_awlen,
    output wire [2:0]                m_axi_awsize,
    output wire [1:0]                m_axi_awburst,
    output wire [2:0]                m_axi_awprot,
    output wire [3:0]                m_axi_awid,
    output wire                      m_axi_awlock,
    output wire [3:0]                m_axi_awcache,
    output wire [3:0]                m_axi_awqos,
    output wire [3:0]                m_axi_awregion,
    output wire                      m_axi_awvalid,
    input  wire                      m_axi_awready,
    // AXI4 W
    output wire [AXI_DATA_WIDTH-1:0] m_axi_wdata,
    output wire [BEAT_BYTES-1:0]     m_axi_wstrb,
    output wire                      m_axi_wlast, m_axi_wvalid,
    input  wire                      m_axi_wready,
    // AXI4 B
    input  wire [1:0]                m_axi_bresp,
    input  wire                      m_axi_bvalid,
    input  wire [3:0]                m_axi_bid,
    output wire                      m_axi_bready,
    // AXI4 AR
    output wire [AXI_ADDR_WIDTH-1:0] m_axi_araddr,
    output wire [7:0]                m_axi_arlen,
    output wire [2:0]                m_axi_arsize,
    output wire [1:0]                m_axi_arburst,
    output wire [2:0]                m_axi_arprot,
    output wire [3:0]                m_axi_arid,
    output wire                      m_axi_arlock,
    output wire [3:0]                m_axi_arcache,
    output wire [3:0]                m_axi_arqos,
    output wire [3:0]                m_axi_arregion,
    output wire                      m_axi_arvalid,
    input  wire                      m_axi_arready,
    // AXI4 R
    input  wire [AXI_DATA_WIDTH-1:0] m_axi_rdata,
    input  wire [1:0]                m_axi_rresp,
    input  wire                      m_axi_rlast, m_axi_rvalid,
    input  wire [3:0]                m_axi_rid,
    output wire                      m_axi_rready,
    // Debug (internal signal observation for ILA)
    output wire                      dbg_ram_wr_en,
    output wire [RAM_ADDR_WIDTH-1:0] dbg_ram_wr_addr,
    output wire [RAM_DATA_WIDTH-1:0] dbg_ram_rd_data_0,
    output wire                      dbg_ram_rd_en,
    output wire [RAM_ADDR_WIDTH-1:0] dbg_ram_rd_addr,
    output wire                      dbg_state_wr_data,
    output wire [3:0]                dbg_state,
    output wire [15:0]               dbg_burst_cnt,
    output wire [5:0]                dbg_beat_cnt,
    output wire [2:0]                dbg_t_cnt,
    output wire [15:0]               dbg_s_cnt,
    output wire [2:0]                dbg_d_group_cnt,
    output wire [2:0]                dbg_wr_sub_burst,
    output wire [15:0]               dbg_wr_burst_cnt,
    output wire                      dbg_pp_wr_sel, dbg_pp_rd_sel,
    output wire [15:0]               dbg_bram_overlap_cnt
);

    assign m_axi_awlen   = AWLEN_VAL;
    assign m_axi_awsize  = 3'b110;
    assign m_axi_awburst = 2'b01;
    assign m_axi_awprot  = 3'b000;
    assign m_axi_arlen   = AWLEN_VAL;
    assign m_axi_arsize  = 3'b110;
    assign m_axi_arburst = 2'b01;
    assign m_axi_arprot  = 3'b000;
    assign m_axi_awid    = 4'hA;
    assign m_axi_arid    = 4'hB;
    assign m_axi_awlock  = 1'b0;
    assign m_axi_arlock  = 1'b0;
    assign m_axi_awcache = 4'h0;
    assign m_axi_arcache = 4'h0;
    assign m_axi_awqos   = 4'h0;
    assign m_axi_arqos   = 4'h0;
    assign m_axi_awregion = 4'h0;
    assign m_axi_arregion = 4'h0;
    assign m_axi_wstrb   = {BEAT_BYTES{1'b1}};
    assign m_axi_bready  = 1'b1;
    assign m_axi_rready  = 1'b1;

    wire ar_req_sent    = m_axi_arvalid && m_axi_arready;
    wire rlast_received = m_axi_rvalid && m_axi_rready && m_axi_rlast;
    wire aw_req_sent    = m_axi_awvalid && m_axi_awready;
    wire wlast_sent     = m_axi_wvalid && m_axi_wready && m_axi_wlast;
    wire bresp_received = m_axi_bvalid && m_axi_bready;

    wire [3:0] state;
    wire state_idle, state_rd_req, state_rd_data, state_wr_req, state_wr_data, state_wr_resp, state_done;
    wire ctrl_rd_burst_done, cnt_en_t, cnt_en_d_group, cnt_en_s, cnt_en_wr_sub, cnt_en_wr_burst;
    wire cnt_clr_beat, cnt_clr_t, cnt_clr_wr_sub;
    wire t_last, d_group_last, s_last, wr_sub_last;

    wire cnt_en_beat = (state_rd_data && m_axi_rvalid && m_axi_rready) ||
                       (state_wr_data && m_axi_wvalid && m_axi_wready);

    wire [15:0] burst_cnt;
    wire [5:0] beat_cnt;
    wire [2:0] t_cnt;
    wire [15:0] s_cnt;
    wire [2:0] d_group_cnt;
    wire [2:0] wr_sub_burst;
    wire [15:0] wr_burst_cnt;

    ddr_reorder_ctrl u_ctrl (
        .clk(clk), .rst_n(rst_n), .i_start(i_start), .i_t_start(i_t_start), .i_s_start(i_s_start),
        .i_s_num(i_s_num), .i_burst_num(i_burst_num), .burst_cnt(burst_cnt),
        .ar_req_sent(ar_req_sent), .rlast_received(rlast_received), .aw_req_sent(aw_req_sent),
        .wlast_sent(wlast_sent), .bresp_received(bresp_received),
        .t_last(t_last), .d_group_last(d_group_last), .s_last(s_last), .wr_sub_last(wr_sub_last),
        .o_state(state), .o_state_idle(state_idle), .o_state_rd_req(state_rd_req), .o_state_rd_data(state_rd_data),
        .o_state_wr_req(state_wr_req), .o_state_wr_data(state_wr_data), .o_state_wr_resp(state_wr_resp),
        .o_state_done(state_done),
        .o_ctrl_rd_burst_done(ctrl_rd_burst_done),
        .o_cnt_en_t(cnt_en_t), .o_cnt_en_d_group(cnt_en_d_group), .o_cnt_en_s(cnt_en_s),
        .o_cnt_en_wr_sub(cnt_en_wr_sub), .o_cnt_en_wr_burst(cnt_en_wr_burst),
        .o_cnt_clr_beat(cnt_clr_beat), .o_cnt_clr_t(cnt_clr_t), .o_cnt_clr_wr_sub(cnt_clr_wr_sub)
    );

    ddr_reorder_counters u_counters (
        .clk(clk), .rst_n(rst_n), .i_start(i_start), .i_t_start(i_t_start), .i_s_start(i_s_start), .i_s_num(i_s_num), .i_burst_num(i_burst_num),
        .cnt_en_beat(cnt_en_beat), .cnt_en_t(cnt_en_t), .cnt_en_d_group(cnt_en_d_group),
        .cnt_en_s(cnt_en_s), .cnt_en_wr_sub(cnt_en_wr_sub), .cnt_en_wr_burst(cnt_en_wr_burst),
        .cnt_en_burst(ctrl_rd_burst_done),
        .cnt_clr_beat(cnt_clr_beat), .cnt_clr_t(cnt_clr_t), .cnt_clr_wr_sub(cnt_clr_wr_sub),
        .pp_switch_en(1'b0),
        .o_burst_cnt(burst_cnt), .o_beat_cnt(beat_cnt), .o_t_cnt(t_cnt), .o_s_cnt(s_cnt),
        .o_d_group_cnt(d_group_cnt), .o_wr_sub_burst(wr_sub_burst), .o_wr_burst_cnt(wr_burst_cnt),
        .o_t_last(t_last), .o_d_group_last(d_group_last), .o_s_last(s_last), .o_wr_sub_last(wr_sub_last)
    );

    // Ping-pong bank select registers, toggle simultaneously on group boundary
    reg pp_wr_sel, pp_rd_sel;
    wire all_bursts_done = (burst_cnt >= i_burst_num - 17'd1);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pp_wr_sel <= 1'b0;
            pp_rd_sel <= 1'b0;
        end else if (i_start) begin
            pp_wr_sel <= 1'b0;
            pp_rd_sel <= 1'b0;
        end else if (state_wr_resp && bresp_received && !(all_bursts_done || (d_group_last && s_last))) begin
            pp_wr_sel <= ~pp_wr_sel;
            pp_rd_sel <= ~pp_rd_sel;
        end
    end

    wire addr_locked;

    ddr_reorder_axi_addr #(.AXI_ADDR_WIDTH(AXI_ADDR_WIDTH), .BURST_BYTES(BURST_BYTES), .D_GROUP_NUM(D_GROUP_NUM)) u_axi_addr (
        .clk(clk), .rst_n(rst_n), .i_start(i_start), .i_ddr_src_addr(i_ddr_src_addr), .i_ddr_dst_addr(i_ddr_dst_addr),
        .state_rd_req(state_rd_req), .state_wr_req(state_wr_req),
        .i_s_num(i_s_num), .s_cnt(s_cnt), .t_cnt(t_cnt), .d_group_cnt(d_group_cnt),
        .wr_burst_cnt(wr_burst_cnt),
        .m_axi_arvalid(m_axi_arvalid), .m_axi_arready(m_axi_arready), .m_axi_awvalid(m_axi_awvalid), .m_axi_awready(m_axi_awready),
        .o_m_axi_araddr(m_axi_araddr), .o_m_axi_awaddr(m_axi_awaddr),
        .o_addr_locked(addr_locked)
    );

    ddr_reorder_axi_valid u_axi_valid (
        .clk(clk), .rst_n(rst_n), .state_rd_req(state_rd_req), .state_wr_req(state_wr_req), .state_wr_data(state_wr_data),
        .beat_cnt(beat_cnt), .m_axi_arready(m_axi_arready), .m_axi_awready(m_axi_awready), .m_axi_wready(m_axi_wready),
        .i_addr_locked(addr_locked),
        .o_m_axi_arvalid(m_axi_arvalid), .o_m_axi_awvalid(m_axi_awvalid), .o_m_axi_wvalid(m_axi_wvalid), .o_m_axi_wlast(m_axi_wlast)
    );

    wire [RAM_ADDR_WIDTH-1:0] ram_wr_addr, ram_rd_addr;
    // W-channel beat handshake: on this cycle the BRAM read targets the NEXT
    // beat (i_next_beat) so doutb is valid by the next wvalid=1 offer even
    // with the IP's 2-cycle Port-B read latency (DOB_REG=1).  With a 1-cycle
    // latency model (simulation) the data simply arrives one cycle earlier.
    wire wr_beat_hs = state_wr_data && m_axi_wvalid && m_axi_wready;
    ddr_reorder_bram_addr #(.RAM_ADDR_WIDTH(RAM_ADDR_WIDTH)) u_bram_addr (
        .pp_wr_sel(pp_wr_sel), .pp_rd_sel(pp_rd_sel), .t_cnt(t_cnt), .beat_cnt(beat_cnt),
        .wr_sub_burst(wr_sub_burst), .i_prefetch(state_wr_req), .i_next_beat(wr_beat_hs),
        .o_ram_wr_addr(ram_wr_addr), .o_ram_rd_addr(ram_rd_addr)
    );

    wire [31:0] ram_wr_data [0:15];
    wire [31:0] ram_rd_data [0:15];

    // ── BRAM write pipeline: insert one register stage between MIG rdata ──
    // ── and BRAM dina to break the 512-bit fanout timing path.        ──
    // ── ALL related signals (data, address, write-enable) are delayed  ──
    // ── together to keep beat-level alignment.  This is the key        ──
    // ── difference from the earlier (reverted) pipeline: beat_cnt and  ──
    // ── t_cnt are captured inside ram_wr_addr_r rather than separately.──
    reg [511:0]                rdata_r;
    reg                        ram_wr_pending;
    reg [RAM_ADDR_WIDTH-1:0]   ram_wr_addr_r;

    wire ram_wr_en_comb = state_rd_data && m_axi_rvalid && m_axi_rready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rdata_r        <= 512'd0;
            ram_wr_pending <= 1'b0;
            ram_wr_addr_r  <= {RAM_ADDR_WIDTH{1'b0}};
        end else if (i_start) begin
            rdata_r        <= 512'd0;
            ram_wr_pending <= 1'b0;
            ram_wr_addr_r  <= {RAM_ADDR_WIDTH{1'b0}};
        end else begin
            rdata_r        <= m_axi_rdata;
            ram_wr_pending <= ram_wr_en_comb;
            ram_wr_addr_r  <= ram_wr_addr;   // latches {pp, beat_cnt, t_cnt}
        end
    end

    // Delayed write-enable: asserted one cycle after the combinational
    // handshake, so rdata_r and ram_wr_addr_r are stable.
    wire ram_wr_en_pipe = ram_wr_pending;

    // BRAM write data from delayed register (not live m_axi_rdata)
    assign ram_wr_data[0]  = rdata_r[31:0];
    assign ram_wr_data[1]  = rdata_r[63:32];
    assign ram_wr_data[2]  = rdata_r[95:64];
    assign ram_wr_data[3]  = rdata_r[127:96];
    assign ram_wr_data[4]  = rdata_r[159:128];
    assign ram_wr_data[5]  = rdata_r[191:160];
    assign ram_wr_data[6]  = rdata_r[223:192];
    assign ram_wr_data[7]  = rdata_r[255:224];
    assign ram_wr_data[8]  = rdata_r[287:256];
    assign ram_wr_data[9]  = rdata_r[319:288];
    assign ram_wr_data[10] = rdata_r[351:320];
    assign ram_wr_data[11] = rdata_r[383:352];
    assign ram_wr_data[12] = rdata_r[415:384];
    assign ram_wr_data[13] = rdata_r[447:416];
    assign ram_wr_data[14] = rdata_r[479:448];
    assign ram_wr_data[15] = rdata_r[511:480];

    assign m_axi_wdata = { ram_rd_data[15], ram_rd_data[14], ram_rd_data[13], ram_rd_data[12],
                           ram_rd_data[11], ram_rd_data[10], ram_rd_data[9],  ram_rd_data[8],
                           ram_rd_data[7],  ram_rd_data[6],  ram_rd_data[5],  ram_rd_data[4],
                           ram_rd_data[3],  ram_rd_data[2],  ram_rd_data[1],  ram_rd_data[0] };

    // Port-B read enable:
    //  - WR_REQ:              prefetch beat 0 (covers 2-cycle latency for the
    //                         first wvalid=1 offer of the burst)
    //  - WR_DATA & !wvalid:   idle-cycle re-read of the current beat (required
    //                         for 1-cycle latency models; harmless same-address
    //                         re-read under 2-cycle latency)
    //  - WR_DATA & handshake: read the NEXT beat (required for 2-cycle latency;
    //                         with 1-cycle latency it just arrives earlier)
    wire ram_rd_en = state_wr_req || (state_wr_data && !m_axi_wvalid) || wr_beat_hs;

    // ── BRAM port overlap debug counter ──
    // Counts cycles where BOTH Port A (write pipeline) and Port B (read)
    // are active simultaneously.  Only counts during normal operation
    // (not during idle).  Used to diagnose read/write hazards.
    reg [15:0] bram_overlap_cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            bram_overlap_cnt <= 16'd0;
        else if (i_start)
            bram_overlap_cnt <= 16'd0;
        else if (ram_wr_en_pipe && ram_rd_en && !state_idle)
            bram_overlap_cnt <= bram_overlap_cnt + 16'd1;
    end

    wire ram_en    = ram_wr_en_pipe || ram_rd_en;
    // Port A (write) uses delayed address when a pipelined write is pending,
    // otherwise the live address (idle / write phase — Port A is unused then).
    wire [RAM_ADDR_WIDTH-1:0] ram_addra = ram_wr_en_pipe ? ram_wr_addr_r : ram_wr_addr;
    // Port B (read) always uses the live read address.
    wire [RAM_ADDR_WIDTH-1:0] ram_addrb = ram_rd_addr;

    // 16 BRAM instances (Block Memory Generator IP, Simple Dual Port)
    wire ram_wea = ram_en && ram_wr_en_pipe;
    ram_32x1024_ip u_ram_0  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[0]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[0]));
    ram_32x1024_ip u_ram_1  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[1]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[1]));
    ram_32x1024_ip u_ram_2  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[2]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[2]));
    ram_32x1024_ip u_ram_3  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[3]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[3]));
    ram_32x1024_ip u_ram_4  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[4]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[4]));
    ram_32x1024_ip u_ram_5  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[5]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[5]));
    ram_32x1024_ip u_ram_6  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[6]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[6]));
    ram_32x1024_ip u_ram_7  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[7]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[7]));
    ram_32x1024_ip u_ram_8  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[8]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[8]));
    ram_32x1024_ip u_ram_9  (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[9]),  .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[9]));
    ram_32x1024_ip u_ram_10 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[10]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[10]));
    ram_32x1024_ip u_ram_11 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[11]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[11]));
    ram_32x1024_ip u_ram_12 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[12]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[12]));
    ram_32x1024_ip u_ram_13 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[13]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[13]));
    ram_32x1024_ip u_ram_14 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[14]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[14]));
    ram_32x1024_ip u_ram_15 (.clka(clk), .wea(ram_wea), .addra(ram_addra), .dina(ram_wr_data[15]), .clkb(clk), .addrb(ram_addrb), .doutb(ram_rd_data[15]));

    assign o_done = state_done;
    assign o_busy = ~state_idle;

    // ---- Debug outputs ----
    assign dbg_ram_wr_en    = ram_wr_en_pipe;   // actual BRAM write strobe (delayed)
    assign dbg_ram_wr_addr  = ram_addra;        // effective Port A address
    assign dbg_ram_rd_data_0 = ram_rd_data[0];
    assign dbg_ram_rd_en    = ram_rd_en;
    assign dbg_ram_rd_addr  = ram_rd_addr;
    assign dbg_state_wr_data = state_wr_data;
    assign dbg_state        = state;
    assign dbg_burst_cnt    = burst_cnt;
    assign dbg_beat_cnt     = beat_cnt;
    assign dbg_t_cnt        = t_cnt;
    assign dbg_s_cnt        = s_cnt;
    assign dbg_d_group_cnt  = d_group_cnt;
    assign dbg_wr_sub_burst = wr_sub_burst;
    assign dbg_wr_burst_cnt = wr_burst_cnt;
    assign dbg_pp_wr_sel    = pp_wr_sel;
    assign dbg_pp_rd_sel    = pp_rd_sel;
    assign dbg_bram_overlap_cnt = bram_overlap_cnt;

    // ═══════════════════════════════════════════════════════════════════
    // SystemVerilog Assertions (simulation only, guarded for Verilog parser)
    // ═══════════════════════════════════════════════════════════════════
    // To enable SVA in simulation: add -d SVA_EN to Vivado xvlog options
    `ifdef SVA_EN
    property p_no_same_addr_collision;
        @(posedge clk) disable iff (!rst_n)
        (ram_wr_en_pipe && ram_rd_en) |-> (ram_addra != ram_addrb);
    endproperty
    a_no_same_addr_collision: assert property (p_no_same_addr_collision)
        else $error("[BRAM] SIMULTANEOUS R/W TO SAME ADDR: PortA=0x%03X PortB=0x%03X",
                    ram_addra, ram_addrb);

    property p_flush_no_read;
        @(posedge clk) disable iff (!rst_n)
        (state == 4'd8) |-> (ram_rd_en == 1'b0);
    endproperty
    a_flush_no_read: assert property (p_flush_no_read)
        else $error("[BRAM] FLUSH state with ram_rd_en=1!");

    property p_wr_req_clean_entry;
        @(posedge clk) disable iff (!rst_n)
        (state == 4'd3 && $past(state, 1) == 4'd8) |-> (ram_wr_pending == 1'b0);
    endproperty
    a_wr_req_clean_entry: assert property (p_wr_req_clean_entry)
        else $error("[BRAM] WR_DDR_REQ entered from FLUSH with ram_wr_pending=1! Pipeline not drained.");

    property p_beat_cnt_range;
        @(posedge clk) disable iff (!rst_n)
        (beat_cnt < BURST_LEN);
    endproperty
    a_beat_cnt_range: assert property (p_beat_cnt_range)
        else $error("[CNT] beat_cnt=%0d exceeds BURST_LEN-1=%0d", beat_cnt, BURST_LEN-1);

    property p_state_valid;
        @(posedge clk) disable iff (!rst_n)
        (state inside {4'd0, 4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8});
    endproperty
    a_state_valid: assert property (p_state_valid)
        else $error("[FSM] Invalid state=%0d", state);
    `endif
endmodule