//--------------------------------------------------------------------------------
// Copyright is reserved by Genvict
// Author     : ouzh

// ------------------------------------------------------------------------------

// 
module fpga_top 
(

    input                   clk_50M_in        ,

    input                   clk_125M_p        ,
    input                   clk_125M_n        ,

    // input                   c0_sys_clk_p        ,
    // input                   c0_sys_clk_n        ,


// --------------   AD9083  ----------------------------
`ifdef AD9083_JESD 
        
    output                  o_9083_rstn         ,    

    input                   i_jesd_clk_p        ,   //250M
    input                   i_jesd_clk_n        ,

    input                   i_glblclk_p         ,
    input                   i_glblclk_n         ,

    input                   i_jesd_rx_sysref_p  ,
    input                   i_jesd_rx_sysref_n  ,

    output                  o_jesd_rx_sync_p    ,
    output                  o_jesd_rx_sync_n    ,

    input[3:0]              i_jesd_rxp          ,
    input[3:0]              i_jesd_rxn          ,

    output                  o_jesd_rx_trig_p    ,
    output                  o_jesd_rx_trig_n    ,

`endif

//---------------   DDR  --------------------------------
`ifdef DDR4      
    input                   c0_sys_clk_p        ,
    input                   c0_sys_clk_n        ,
    output                  c0_ddr4_act_n       ,
    output [16:0]           c0_ddr4_adr         ,
    output [1:0]            c0_ddr4_ba          ,
    output [0:0]            c0_ddr4_bg          ,
    output [0:0]            c0_ddr4_cke         ,
    output [0:0]            c0_ddr4_odt         ,
    output [0:0]            c0_ddr4_cs_n        ,
    output [0:0]            c0_ddr4_ck_t        ,
    output [0:0]            c0_ddr4_ck_c        ,
    output                  c0_ddr4_reset_n     ,
    inout  [7:0]            c0_ddr4_dm_dbi_n    ,
    inout  [63:0]           c0_ddr4_dq          ,
    inout  [7:0]            c0_ddr4_dqs_t       ,
    inout  [7:0]            c0_ddr4_dqs_c       ,

`endif

//------------------ CLK PLL ------------------------
    output                  o_CLK_RST           ,
    inout                   o_CLK_DATA          ,
    output                  o_CLK_LE            ,
    output                  o_CLK_Clk           ,

    output                  o_TP389             ,
    output                  o_TP388             ,
//---------------- pcie -------------------------
    input                   pcie_rstn           ,
    input                   pcie_clk_n          ,
    input                   pcie_clk_p          ,
    output [3:0]            pcie_txn            ,
    output [3:0]            pcie_txp            ,
    input  [3:0]            pcie_rxn            ,
    input  [3:0]            pcie_rxp
);





// clk
wire            s_clk_50M_freerun       ; 
wire            s_clk_100M_freerun      ;  
wire            s_clk_35M_freerun       ;
wire            s_clk_15M_freerun       ;

wire            s_clk_250M              ;
wire            s_sys_rst               ;


wire            s_rx_clk            ;
// jesd
`ifdef AD9083_JESD

wire            s_rx_clk            ;
wire[15:0]      s_rx_vld            ;
wire            s_rx_2SPS_align     ;
wire[11:0]      s_rx_data_m0        ;
wire[11:0]      s_rx_data_m1        ;
wire[11:0]      s_rx_data_m2        ;
wire[11:0]      s_rx_data_m3        ;
wire[11:0]      s_rx_data_m4        ;
wire[11:0]      s_rx_data_m5        ;
wire[11:0]      s_rx_data_m6        ;
wire[11:0]      s_rx_data_m7        ;
wire[11:0]      s_rx_data_m8        ;
wire[11:0]      s_rx_data_m9        ;
wire[11:0]      s_rx_data_m10       ;
wire[11:0]      s_rx_data_m11       ;
wire[11:0]      s_rx_data_m12       ;
wire[11:0]      s_rx_data_m13       ;
wire[11:0]      s_rx_data_m14       ;
wire[11:0]      s_rx_data_m15       ;

`endif


wire    clk_ddr_rst     ;

`ifdef DDR4
wire                            s_clk_ddr           ;   //300M
wire                            c0_ddr4_rst         ;   
wire                            dbg_clk             ;

reg                             c0_ddr4_aresetn;

// Slave Interface Write Address Ports
wire [3:0]                      c0_ddr4_s_axi_awid;
wire [31:0]                     c0_ddr4_s_axi_awaddr;
wire [7:0]                      c0_ddr4_s_axi_awlen;
wire [2:0]                      c0_ddr4_s_axi_awsize;
wire [1:0]                      c0_ddr4_s_axi_awburst;
wire [3:0]                      c0_ddr4_s_axi_awcache;
wire [2:0]                      c0_ddr4_s_axi_awprot;
wire                            c0_ddr4_s_axi_awvalid;
wire                            c0_ddr4_s_axi_awready;
 // Slave Interface Write Data Ports
wire [511:0]                    c0_ddr4_s_axi_wdata;
wire [63:0]                     c0_ddr4_s_axi_wstrb;
wire                            c0_ddr4_s_axi_wlast;
wire                            c0_ddr4_s_axi_wvalid;
wire                            c0_ddr4_s_axi_wready;
 // Slave Interface Write Response Ports
wire                            c0_ddr4_s_axi_bready;
wire [3:0]                      c0_ddr4_s_axi_bid;
wire [1:0]                      c0_ddr4_s_axi_bresp;
wire                            c0_ddr4_s_axi_bvalid;
 // Slave Interface Read Address Ports
wire [3:0]                      c0_ddr4_s_axi_arid;
wire [31:0]                     c0_ddr4_s_axi_araddr;
wire [7:0]                      c0_ddr4_s_axi_arlen;
wire [2:0]                      c0_ddr4_s_axi_arsize;
wire [1:0]                      c0_ddr4_s_axi_arburst;
wire [3:0]                      c0_ddr4_s_axi_arcache;
wire [2:0]                      c0_ddr4_s_axi_arprot;
wire                            c0_ddr4_s_axi_arvalid;
wire                            c0_ddr4_s_axi_arready;
 // Slave Interface Read Data Ports
wire                            c0_ddr4_s_axi_rready;
wire [3:0]                      c0_ddr4_s_axi_rid;
wire [511:0]                    c0_ddr4_s_axi_rdata;
wire [1:0]                      c0_ddr4_s_axi_rresp;
wire                            c0_ddr4_s_axi_rlast;
wire                            c0_ddr4_s_axi_rvalid;


wire    c0_ddr4_reset_n_int ;

`endif
// ====================================================================
// PCIe XDMA Error Export Wires
// ====================================================================
wire            pcie_user_lnk_up;
wire            pcie_axi_aclk;
wire            pcie_axi_aresetn;

// Error data from test_top → PCIe wrapper
wire            pcie_err_test_done;
wire            pcie_err_first_valid;
wire [15:0]     pcie_err_first_burst;
wire [5:0]      pcie_err_first_beat;
wire [3:0]      pcie_err_first_lane;
wire [31:0]     pcie_err_first_expected;
wire [31:0]     pcie_err_first_actual;
wire [15:0]     pcie_err_cnt;
wire [3:0]      pcie_err_phase;

// ====================================================================
// XDMA M_AXI → SmartConnect S01 (256-bit, 64-bit addr, pcie_axi_aclk)
// ====================================================================
wire [3:0]   xdma_m_axi_awid;
wire [63:0]  xdma_m_axi_awaddr;
wire [7:0]   xdma_m_axi_awlen;
wire [2:0]   xdma_m_axi_awsize;
wire [1:0]   xdma_m_axi_awburst;
wire [2:0]   xdma_m_axi_awprot;
wire         xdma_m_axi_awvalid;
wire         xdma_m_axi_awlock;
wire [3:0]   xdma_m_axi_awcache;
wire         xdma_m_axi_awready;
wire [255:0] xdma_m_axi_wdata;
wire [31:0]  xdma_m_axi_wstrb;
wire         xdma_m_axi_wlast;
wire         xdma_m_axi_wvalid;
wire         xdma_m_axi_wready;
wire [3:0]   xdma_m_axi_bid;
wire [1:0]   xdma_m_axi_bresp;
wire         xdma_m_axi_bvalid;
wire         xdma_m_axi_bready;
wire [3:0]   xdma_m_axi_arid;
wire [63:0]  xdma_m_axi_araddr;
wire [7:0]   xdma_m_axi_arlen;
wire [2:0]   xdma_m_axi_arsize;
wire [1:0]   xdma_m_axi_arburst;
wire [2:0]   xdma_m_axi_arprot;
wire         xdma_m_axi_arvalid;
wire         xdma_m_axi_arlock;
wire [3:0]   xdma_m_axi_arcache;
wire         xdma_m_axi_arready;
wire [3:0]   xdma_m_axi_rid;
wire [255:0] xdma_m_axi_rdata;
wire [1:0]   xdma_m_axi_rresp;
wire         xdma_m_axi_rlast;
wire         xdma_m_axi_rvalid;
wire         xdma_m_axi_rready;

// ====================================================================
// axi_clk_conv_xdma output → axi_dwidth_conv_xdma input (256-bit, 64-bit addr, s_clk_ddr)
// ====================================================================
wire [3:0]   cc_m_axi_awid;
wire [63:0]  cc_m_axi_awaddr;
wire [7:0]   cc_m_axi_awlen;
wire [2:0]   cc_m_axi_awsize;
wire [1:0]   cc_m_axi_awburst;
wire         cc_m_axi_awlock;
wire [3:0]   cc_m_axi_awcache;
wire [2:0]   cc_m_axi_awprot;
wire         cc_m_axi_awvalid;
wire         cc_m_axi_awready;
wire [255:0] cc_m_axi_wdata;
wire [31:0]  cc_m_axi_wstrb;
wire         cc_m_axi_wlast;
wire         cc_m_axi_wvalid;
wire         cc_m_axi_wready;
wire [3:0]   cc_m_axi_bid;
wire [1:0]   cc_m_axi_bresp;
wire         cc_m_axi_bvalid;
wire         cc_m_axi_bready;
wire [3:0]   cc_m_axi_arid;
wire [63:0]  cc_m_axi_araddr;
wire [7:0]   cc_m_axi_arlen;
wire [2:0]   cc_m_axi_arsize;
wire [1:0]   cc_m_axi_arburst;
wire         cc_m_axi_arlock;
wire [3:0]   cc_m_axi_arcache;
wire [2:0]   cc_m_axi_arprot;
wire         cc_m_axi_arvalid;
wire         cc_m_axi_arready;
wire [3:0]   cc_m_axi_rid;
wire [255:0] cc_m_axi_rdata;
wire [1:0]   cc_m_axi_rresp;
wire         cc_m_axi_rlast;
wire         cc_m_axi_rvalid;
wire         cc_m_axi_rready;

// ====================================================================
// axi_dwidth_conv_xdma output → AXI MUX (512-bit, 64-bit addr, s_clk_ddr)
//   NOTE: No awid/arid/bid/rid — upsize drops ID (256→512, 2:1 merging)
// ====================================================================
wire [63:0]  dw_m_axi_awaddr;
wire [7:0]   dw_m_axi_awlen;
wire [2:0]   dw_m_axi_awsize;
wire [1:0]   dw_m_axi_awburst;
wire         dw_m_axi_awlock;
wire [3:0]   dw_m_axi_awcache;
wire [2:0]   dw_m_axi_awprot;
wire         dw_m_axi_awvalid;
wire         dw_m_axi_awready;
wire [511:0] dw_m_axi_wdata;
wire [63:0]  dw_m_axi_wstrb;
wire         dw_m_axi_wlast;
wire         dw_m_axi_wvalid;
wire         dw_m_axi_wready;
wire [1:0]   dw_m_axi_bresp;
wire         dw_m_axi_bvalid;
wire         dw_m_axi_bready;
wire [63:0]  dw_m_axi_araddr;
wire [7:0]   dw_m_axi_arlen;
wire [2:0]   dw_m_axi_arsize;
wire [1:0]   dw_m_axi_arburst;
wire         dw_m_axi_arlock;
wire [3:0]   dw_m_axi_arcache;
wire [2:0]   dw_m_axi_arprot;
wire         dw_m_axi_arvalid;
wire         dw_m_axi_arready;
wire [511:0] dw_m_axi_rdata;
wire [1:0]   dw_m_axi_rresp;
wire         dw_m_axi_rlast;
wire         dw_m_axi_rvalid;
wire         dw_m_axi_rready;

// ====================================================================
// SmartConnect M00 → MIG C0_S_AXI (512-bit, 32-bit addr, s_clk_ddr)
// ====================================================================
wire [3:0]   smc_m_axi_awid;
wire [31:0]  smc_m_axi_awaddr;
wire [7:0]   smc_m_axi_awlen;
wire [2:0]   smc_m_axi_awsize;
wire [1:0]   smc_m_axi_awburst;
wire [2:0]   smc_m_axi_awprot;
wire         smc_m_axi_awvalid;
wire         smc_m_axi_awlock;
wire [3:0]   smc_m_axi_awcache;
wire [3:0]   smc_m_axi_awqos;
wire         smc_m_axi_awready;
wire [511:0] smc_m_axi_wdata;
wire [63:0]  smc_m_axi_wstrb;
wire         smc_m_axi_wlast;
wire         smc_m_axi_wvalid;
wire         smc_m_axi_wready;
wire [3:0]   smc_m_axi_bid;
wire [1:0]   smc_m_axi_bresp;
wire         smc_m_axi_bvalid;
wire         smc_m_axi_bready;
wire [3:0]   smc_m_axi_arid;
wire [31:0]  smc_m_axi_araddr;
wire [7:0]   smc_m_axi_arlen;
wire [2:0]   smc_m_axi_arsize;
wire [1:0]   smc_m_axi_arburst;
wire [2:0]   smc_m_axi_arprot;
wire         smc_m_axi_arvalid;
wire         smc_m_axi_arlock;
wire [3:0]   smc_m_axi_arcache;
wire [3:0]   smc_m_axi_arqos;
wire         smc_m_axi_arready;
wire [3:0]   smc_m_axi_rid;
wire [511:0] smc_m_axi_rdata;
wire [1:0]   smc_m_axi_rresp;
wire         smc_m_axi_rlast;
wire         smc_m_axi_rvalid;
wire         smc_m_axi_rready;

// ====================================================================
// MUX output → AXI Register Slice S port (512-bit, 32-bit addr, s_clk_ddr)
//   Same layout as smc_m_axi_*; the register slice bridges
//   mux_m_axi_* (slave side) → smc_m_axi_* (master side → MIG).
// ====================================================================
wire [3:0]   mux_m_axi_awid;
wire [31:0]  mux_m_axi_awaddr;
wire [7:0]   mux_m_axi_awlen;
wire [2:0]   mux_m_axi_awsize;
wire [1:0]   mux_m_axi_awburst;
wire [2:0]   mux_m_axi_awprot;
wire         mux_m_axi_awvalid;
wire         mux_m_axi_awlock;
wire [3:0]   mux_m_axi_awcache;
wire [3:0]   mux_m_axi_awqos;
wire         mux_m_axi_awready;
wire [511:0] mux_m_axi_wdata;
wire [63:0]  mux_m_axi_wstrb;
wire         mux_m_axi_wlast;
wire         mux_m_axi_wvalid;
wire         mux_m_axi_wready;
wire [3:0]   mux_m_axi_bid;
wire [1:0]   mux_m_axi_bresp;
wire         mux_m_axi_bvalid;
wire         mux_m_axi_bready;
wire [3:0]   mux_m_axi_arid;
wire [31:0]  mux_m_axi_araddr;
wire [7:0]   mux_m_axi_arlen;
wire [2:0]   mux_m_axi_arsize;
wire [1:0]   mux_m_axi_arburst;
wire [2:0]   mux_m_axi_arprot;
wire         mux_m_axi_arvalid;
wire         mux_m_axi_arlock;
wire [3:0]   mux_m_axi_arcache;
wire [3:0]   mux_m_axi_arqos;
wire         mux_m_axi_arready;
wire [3:0]   mux_m_axi_rid;
wire [511:0] mux_m_axi_rdata;
wire [1:0]   mux_m_axi_rresp;
wire         mux_m_axi_rlast;
wire         mux_m_axi_rvalid;
wire         mux_m_axi_rready;




clocking_top u_clocking_top
(
    .i_clk_50M_in               (clk_50M_in         ),
    .i_clk_125M_p               (clk_125M_p         ),
    .i_clk_125M_n               (clk_125M_n         ),

    .o_clk_375M_freerun         (s_rx_clk ),
    .o_clk_50M_freerun          (s_clk_50M_freerun  ),
    .o_clk_100M_freerun         (s_clk_100M_freerun ), 
    .o_clk_35M_freerun          (s_clk_35M_freerun  ),   
    .o_clk_15M_freerun          (s_clk_15M_freerun  ),        

    .o_clk_250M                 (s_clk_250M         ),   
    .o_sys_rst                  (s_sys_rst          )

);



`ifdef AD9083_JESD
ad9083_top u_ad9083_top
(

    .i_jesd_clk_p           (i_jesd_clk_p           ),
    .i_jesd_clk_n           (i_jesd_clk_n           ),

    .i_glblclk_p            (i_glblclk_p            ),
    .i_glblclk_n            (i_glblclk_n            ),

    .i_drpclk               (s_clk_100M_freerun     ),

    .i_sys_rst              (s_sys_rst              ),


    .i_jesd_rx_sysref_p     (i_jesd_rx_sysref_p   ),
    .i_jesd_rx_sysref_n     (i_jesd_rx_sysref_n   ),
    .o_jesd_rx_sync_p       (o_jesd_rx_sync_p     ),
    .o_jesd_rx_sync_n       (o_jesd_rx_sync_n     ),

    .i_jesd_rxp             (i_jesd_rxp           ),
    .i_jesd_rxn             (i_jesd_rxn           ),

    .o_jesd_rx_trig_p       (o_jesd_rx_trig_p     ),
    .o_jesd_rx_trig_n       (o_jesd_rx_trig_n     ),

    .o_rx_clk               (s_rx_clk             ), //375M
    .o_rx_vld               (s_rx_vld             ),
    .o_rx_2SPS_align        (s_rx_2SPS_align      ),
    .o_rx_data_m0           (s_rx_data_m0         ),   
    .o_rx_data_m1           (s_rx_data_m1         ),   
    .o_rx_data_m2           (s_rx_data_m2         ),   
    .o_rx_data_m3           (s_rx_data_m3         ),   
    .o_rx_data_m4           (s_rx_data_m4         ),   
    .o_rx_data_m5           (s_rx_data_m5         ),   
    .o_rx_data_m6           (s_rx_data_m6         ),   
    .o_rx_data_m7           (s_rx_data_m7         ),   
    .o_rx_data_m8           (s_rx_data_m8         ),   
    .o_rx_data_m9           (s_rx_data_m9         ),   
    .o_rx_data_m10          (s_rx_data_m10        ),   
    .o_rx_data_m11          (s_rx_data_m11        ),   
    .o_rx_data_m12          (s_rx_data_m12        ),   
    .o_rx_data_m13          (s_rx_data_m13        ),   
    .o_rx_data_m14          (s_rx_data_m14        ),   
    .o_rx_data_m15          (s_rx_data_m15        ) 

);

ila_jesd u_ila_jesd 
(
    .clk                    (s_rx_clk             ),
    .probe0                 (s_rx_vld             ),
    .probe1                 (s_rx_2SPS_align      ),
    .probe2                 (s_rx_data_m0         ),
    .probe3                 (s_rx_data_m1         ),
    .probe4                 (s_rx_data_m2         ),
    .probe5                 (s_rx_data_m3         ),
    .probe6                 (s_rx_data_m4         ),
    .probe7                 (s_rx_data_m5         ),
    .probe8                 (s_rx_data_m6         ),
    .probe9                 (s_rx_data_m7         ),
    .probe10                (s_rx_data_m8         ),
    .probe11                (s_rx_data_m9         ),
    .probe12                (s_rx_data_m10        ),
    .probe13                (s_rx_data_m11        ),
    .probe14                (s_rx_data_m12        ),
    .probe15                (s_rx_data_m13        ),
    .probe16                (s_rx_data_m14        ),
    .probe17                (s_rx_data_m15        )


);


assign      o_9083_rstn         =       ~i_gps_1pps ; //1'b1        ;

`endif



//ddr 
`ifdef DDR4

assign  c0_ddr4_reset_n     = c0_ddr4_reset_n_int;


always @(posedge s_clk_ddr) begin
   c0_ddr4_aresetn <= ~c0_ddr4_rst;
 end

reg [16:0] cnt_ddr_rst;

// CDC fix: synchronize cnt_ddr_rst (15MHz domain) into s_clk_ddr (300MHz) domain
reg cnt_ddr_rst_sync0, cnt_ddr_rst_sync1;
always @(posedge s_clk_ddr) begin
    cnt_ddr_rst_sync0 <= (cnt_ddr_rst < 17'h1FFFF);
    cnt_ddr_rst_sync1 <= cnt_ddr_rst_sync0;
end
wire ddr_held_in_reset = cnt_ddr_rst_sync1;

// CDC fix: per-domain reset synchronizers (async assert, sync deassert)
wire s_sys_rst_ddr, s_sys_rst_250, s_sys_rst_15M;
rst_ctrl u_rst_sync_ddr (.i_clk(s_clk_ddr),           .i_rst_async(s_sys_rst), .o_rst_sync(s_sys_rst_ddr));
rst_ctrl u_rst_sync_250 (.i_clk(s_clk_250M),          .i_rst_async(s_sys_rst), .o_rst_sync(s_sys_rst_250));
rst_ctrl u_rst_sync_15M (.i_clk(s_clk_15M_freerun),   .i_rst_async(s_sys_rst), .o_rst_sync(s_sys_rst_15M));

wire [15:0] vio_ddr_ip_rst      ; // [0]=DDR IP rst, [1]=reorder test start
wire        vio_ddr_test_rst    ;
wire        vio_timer_en        ;

vio_ddr_test u_ddr_test(

    .clk                (s_clk_ddr              ),
    .probe_out0         (vio_ddr_test_rst       ),
    .probe_out1         (vio_timer_en           ),
    .probe_out2         (vio_ddr_ip_rst         )
);



wire  c0_init_calib_complete  ;

reg   r_vio_ddr_ip_rst          ;
reg   r_c0_init_calib_complete  ;
reg   r_c0_ddr4_rst     ;

reg[31:0]   calib_timer   ;
always @(posedge s_rx_clk) begin 
  if(r_vio_ddr_ip_rst) begin
    calib_timer <= 0;
  end else if(~r_c0_init_calib_complete)begin
    calib_timer <= calib_timer+32'd1;
  end
end

always @(posedge s_rx_clk) begin 
  r_vio_ddr_ip_rst          <=  vio_ddr_ip_rst[0]       ;
  r_c0_init_calib_complete  <=  c0_init_calib_complete  ;
  r_c0_ddr4_rst             <=  c0_ddr4_rst     ;
end

ila_ddr_rst u_ila_ddr_rst
(

    .clk                    (s_rx_clk                ),
    .probe0                 (r_vio_ddr_ip_rst           ),
    .probe1                 (r_c0_init_calib_complete   ),
    .probe2                 (r_c0_ddr4_reset_n_int      ),
    .probe3                 (calib_timer         ),
    .probe4                 (1'b0),
    .probe5                 (1'b0),
    .probe6                 (1'b0),
    .probe7                 (1'b0)

);

always @(posedge s_clk_15M_freerun) begin
    if(s_sys_rst_15M) begin
        cnt_ddr_rst <= 17'd0;
    end else if(cnt_ddr_rst<17'h1FFFF)begin
        cnt_ddr_rst <= cnt_ddr_rst +17'd1;
    end
end

ddr4_axi4_ip_GD u_ddr4_axi4_ip
//ddr4_axi4_ip u_ddr4_axi4_ip
  (
   .sys_rst                             (ddr_held_in_reset       ),//s_sys_rst              ),

   .c0_sys_clk_p                        (c0_sys_clk_p           ),
   .c0_sys_clk_n                        (c0_sys_clk_n           ),
   .c0_init_calib_complete              (c0_init_calib_complete ),
   .c0_ddr4_act_n                       (c0_ddr4_act_n          ),
   .c0_ddr4_adr                         (c0_ddr4_adr            ),
   .c0_ddr4_ba                          (c0_ddr4_ba             ),
   .c0_ddr4_bg                          (c0_ddr4_bg             ),
   .c0_ddr4_cke                         (c0_ddr4_cke            ),
   .c0_ddr4_odt                         (c0_ddr4_odt            ),
   .c0_ddr4_cs_n                        (c0_ddr4_cs_n           ),
   .c0_ddr4_ck_t                        (c0_ddr4_ck_t           ),
   .c0_ddr4_ck_c                        (c0_ddr4_ck_c           ),
   .c0_ddr4_reset_n                     (c0_ddr4_reset_n_int    ),  //output

   .c0_ddr4_dm_dbi_n                    (c0_ddr4_dm_dbi_n       ),
   .c0_ddr4_dq                          (c0_ddr4_dq             ),
   .c0_ddr4_dqs_c                       (c0_ddr4_dqs_c          ),
   .c0_ddr4_dqs_t                       (c0_ddr4_dqs_t          ),

   .c0_ddr4_ui_clk                      (s_clk_ddr              ),      //output
   .c0_ddr4_ui_clk_sync_rst             (c0_ddr4_rst            ),      //output
   .dbg_clk                             (dbg_clk                ),      //output

  // Slave Interface Write Address Ports
  .c0_ddr4_aresetn                     (c0_ddr4_aresetn         ),
  .c0_ddr4_s_axi_awid                  (smc_m_axi_awid      ),
  .c0_ddr4_s_axi_awaddr                (smc_m_axi_awaddr    ),
  .c0_ddr4_s_axi_awlen                 (smc_m_axi_awlen     ),
  .c0_ddr4_s_axi_awsize                (smc_m_axi_awsize    ),
  .c0_ddr4_s_axi_awburst               (smc_m_axi_awburst   ),
  .c0_ddr4_s_axi_awlock                (smc_m_axi_awlock),
  .c0_ddr4_s_axi_awcache               (smc_m_axi_awcache   ),
  .c0_ddr4_s_axi_awprot                (smc_m_axi_awprot    ),
  .c0_ddr4_s_axi_awqos                 (smc_m_axi_awqos),
  .c0_ddr4_s_axi_awvalid               (smc_m_axi_awvalid   ),
  .c0_ddr4_s_axi_awready               (smc_m_axi_awready   ),
  // Slave Interface Write Data Ports
  .c0_ddr4_s_axi_wdata                 (smc_m_axi_wdata     ),
  .c0_ddr4_s_axi_wstrb                 (smc_m_axi_wstrb     ),
  .c0_ddr4_s_axi_wlast                 (smc_m_axi_wlast     ),
  .c0_ddr4_s_axi_wvalid                (smc_m_axi_wvalid    ),
  .c0_ddr4_s_axi_wready                (smc_m_axi_wready    ),
  // Slave Interface Write Response Ports
  .c0_ddr4_s_axi_bid                   (smc_m_axi_bid       ),
  .c0_ddr4_s_axi_bresp                 (smc_m_axi_bresp     ),
  .c0_ddr4_s_axi_bvalid                (smc_m_axi_bvalid    ),
  .c0_ddr4_s_axi_bready                (smc_m_axi_bready    ),
  // Slave Interface Read Address Ports
  .c0_ddr4_s_axi_arid                  (smc_m_axi_arid      ),
  .c0_ddr4_s_axi_araddr                (smc_m_axi_araddr    ),
  .c0_ddr4_s_axi_arlen                 (smc_m_axi_arlen     ),
  .c0_ddr4_s_axi_arsize                (smc_m_axi_arsize    ),
  .c0_ddr4_s_axi_arburst               (smc_m_axi_arburst   ),
  .c0_ddr4_s_axi_arlock                (smc_m_axi_arlock),
  .c0_ddr4_s_axi_arcache               (smc_m_axi_arcache   ),
  .c0_ddr4_s_axi_arprot                (smc_m_axi_arprot),
  .c0_ddr4_s_axi_arqos                 (smc_m_axi_arqos),
  .c0_ddr4_s_axi_arvalid               (smc_m_axi_arvalid   ),
  .c0_ddr4_s_axi_arready               (smc_m_axi_arready   ),
  // Slave Interface Read Data Ports
  .c0_ddr4_s_axi_rid                   (smc_m_axi_rid       ),
  .c0_ddr4_s_axi_rdata                 (smc_m_axi_rdata     ),
  .c0_ddr4_s_axi_rresp                 (smc_m_axi_rresp     ),
  .c0_ddr4_s_axi_rlast                 (smc_m_axi_rlast     ),
  .c0_ddr4_s_axi_rvalid                (smc_m_axi_rvalid    ),
  .c0_ddr4_s_axi_rready                (smc_m_axi_rready    ),
  
  // Debug Port
  .dbg_bus                             ()                                             

  );

// ====================================================================
// AXI Clock Converter: XDMA M_AXI (256b, 125MHz) → s_clk_ddr (300MHz)
//   Async CDC with independent resets per clock domain
//   ACLK_ASYNC=1, DATA_WIDTH=256, ADDR_WIDTH=64, ID_WIDTH=4
// ====================================================================
axi_clk_conv_xdma u_axi_clk_conv (
    .s_axi_aclk         (pcie_axi_aclk),
    .s_axi_aresetn      (pcie_axi_aresetn),
    .m_axi_aclk         (s_clk_ddr),
    .m_axi_aresetn      (c0_ddr4_aresetn),

    // Slave: XDMA M_AXI (256-bit, 64-bit addr, pcie_axi_aclk)
    .s_axi_awid         (xdma_m_axi_awid),
    .s_axi_awaddr       (xdma_m_axi_awaddr),
    .s_axi_awlen        (xdma_m_axi_awlen),
    .s_axi_awsize       (xdma_m_axi_awsize),
    .s_axi_awburst      (xdma_m_axi_awburst),
    .s_axi_awlock       (xdma_m_axi_awlock),
    .s_axi_awcache      (xdma_m_axi_awcache),
    .s_axi_awprot       (xdma_m_axi_awprot),
    .s_axi_awregion     (4'd0),
    .s_axi_awqos        (4'd0),
    .s_axi_awvalid      (xdma_m_axi_awvalid),
    .s_axi_awready      (xdma_m_axi_awready),
    .s_axi_wdata        (xdma_m_axi_wdata),
    .s_axi_wstrb        (xdma_m_axi_wstrb),
    .s_axi_wlast        (xdma_m_axi_wlast),
    .s_axi_wvalid       (xdma_m_axi_wvalid),
    .s_axi_wready       (xdma_m_axi_wready),
    .s_axi_bid          (xdma_m_axi_bid),
    .s_axi_bresp        (xdma_m_axi_bresp),
    .s_axi_bvalid       (xdma_m_axi_bvalid),
    .s_axi_bready       (xdma_m_axi_bready),
    .s_axi_arid         (xdma_m_axi_arid),
    .s_axi_araddr       (xdma_m_axi_araddr),
    .s_axi_arlen        (xdma_m_axi_arlen),
    .s_axi_arsize       (xdma_m_axi_arsize),
    .s_axi_arburst      (xdma_m_axi_arburst),
    .s_axi_arlock       (xdma_m_axi_arlock),
    .s_axi_arcache      (xdma_m_axi_arcache),
    .s_axi_arprot       (xdma_m_axi_arprot),
    .s_axi_arregion     (4'd0),
    .s_axi_arqos        (4'd0),
    .s_axi_arvalid      (xdma_m_axi_arvalid),
    .s_axi_arready      (xdma_m_axi_arready),
    .s_axi_rid          (xdma_m_axi_rid),
    .s_axi_rdata        (xdma_m_axi_rdata),
    .s_axi_rresp        (xdma_m_axi_rresp),
    .s_axi_rlast        (xdma_m_axi_rlast),
    .s_axi_rvalid       (xdma_m_axi_rvalid),
    .s_axi_rready       (xdma_m_axi_rready),

    // Master: to width converter (256-bit, 64-bit addr, s_clk_ddr)
    .m_axi_awid         (cc_m_axi_awid),
    .m_axi_awaddr       (cc_m_axi_awaddr),
    .m_axi_awlen        (cc_m_axi_awlen),
    .m_axi_awsize       (cc_m_axi_awsize),
    .m_axi_awburst      (cc_m_axi_awburst),
    .m_axi_awlock       (cc_m_axi_awlock),
    .m_axi_awcache      (cc_m_axi_awcache),
    .m_axi_awprot       (cc_m_axi_awprot),
    .m_axi_awregion     (),
    .m_axi_awqos        (),
    .m_axi_awvalid      (cc_m_axi_awvalid),
    .m_axi_awready      (cc_m_axi_awready),
    .m_axi_wdata        (cc_m_axi_wdata),
    .m_axi_wstrb        (cc_m_axi_wstrb),
    .m_axi_wlast        (cc_m_axi_wlast),
    .m_axi_wvalid       (cc_m_axi_wvalid),
    .m_axi_wready       (cc_m_axi_wready),
    .m_axi_bid          (cc_m_axi_bid),
    .m_axi_bresp        (cc_m_axi_bresp),
    .m_axi_bvalid       (cc_m_axi_bvalid),
    .m_axi_bready       (cc_m_axi_bready),
    .m_axi_arid         (cc_m_axi_arid),
    .m_axi_araddr       (cc_m_axi_araddr),
    .m_axi_arlen        (cc_m_axi_arlen),
    .m_axi_arsize       (cc_m_axi_arsize),
    .m_axi_arburst      (cc_m_axi_arburst),
    .m_axi_arlock       (cc_m_axi_arlock),
    .m_axi_arcache      (cc_m_axi_arcache),
    .m_axi_arprot       (cc_m_axi_arprot),
    .m_axi_arregion     (),
    .m_axi_arqos        (),
    .m_axi_arvalid      (cc_m_axi_arvalid),
    .m_axi_arready      (cc_m_axi_arready),
    .m_axi_rid          (cc_m_axi_rid),
    .m_axi_rdata        (cc_m_axi_rdata),
    .m_axi_rresp        (cc_m_axi_rresp),
    .m_axi_rlast        (cc_m_axi_rlast),
    .m_axi_rvalid       (cc_m_axi_rvalid),
    .m_axi_rready       (cc_m_axi_rready)
);

// ====================================================================
// AXI Data Width Converter: 256b → 512b (XDMA path, s_clk_ddr)
//   Upsize 2:1, drops awid/arid on master side (internal response tracking)
//   ACLK_ASYNC=0, SI_DATA_WIDTH=256, MI_DATA_WIDTH=512, ADDR_WIDTH=64
// ====================================================================
axi_dwidth_conv_xdma u_axi_dwidth_conv (
    .s_axi_aclk         (s_clk_ddr),
    .s_axi_aresetn      (c0_ddr4_aresetn),

    // Slave: from clock converter (256-bit, 64-bit addr)
    .s_axi_awid         (cc_m_axi_awid),
    .s_axi_awaddr       (cc_m_axi_awaddr),
    .s_axi_awlen        (cc_m_axi_awlen),
    .s_axi_awsize       (cc_m_axi_awsize),
    .s_axi_awburst      (cc_m_axi_awburst),
    .s_axi_awlock       (cc_m_axi_awlock),
    .s_axi_awcache      (cc_m_axi_awcache),
    .s_axi_awprot       (cc_m_axi_awprot),
    .s_axi_awregion     (4'd0),
    .s_axi_awqos        (4'd0),
    .s_axi_awvalid      (cc_m_axi_awvalid),
    .s_axi_awready      (cc_m_axi_awready),
    .s_axi_wdata        (cc_m_axi_wdata),
    .s_axi_wstrb        (cc_m_axi_wstrb),
    .s_axi_wlast        (cc_m_axi_wlast),
    .s_axi_wvalid       (cc_m_axi_wvalid),
    .s_axi_wready       (cc_m_axi_wready),
    .s_axi_bid          (cc_m_axi_bid),
    .s_axi_bresp        (cc_m_axi_bresp),
    .s_axi_bvalid       (cc_m_axi_bvalid),
    .s_axi_bready       (cc_m_axi_bready),
    .s_axi_arid         (cc_m_axi_arid),
    .s_axi_araddr       (cc_m_axi_araddr),
    .s_axi_arlen        (cc_m_axi_arlen),
    .s_axi_arsize       (cc_m_axi_arsize),
    .s_axi_arburst      (cc_m_axi_arburst),
    .s_axi_arlock       (cc_m_axi_arlock),
    .s_axi_arcache      (cc_m_axi_arcache),
    .s_axi_arprot       (cc_m_axi_arprot),
    .s_axi_arregion     (4'd0),
    .s_axi_arqos        (4'd0),
    .s_axi_arvalid      (cc_m_axi_arvalid),
    .s_axi_arready      (cc_m_axi_arready),
    .s_axi_rid          (cc_m_axi_rid),
    .s_axi_rdata        (cc_m_axi_rdata),
    .s_axi_rresp        (cc_m_axi_rresp),
    .s_axi_rlast        (cc_m_axi_rlast),
    .s_axi_rvalid       (cc_m_axi_rvalid),
    .s_axi_rready       (cc_m_axi_rready),

    // Master: to AXI MUX (512-bit, 64-bit addr) — NO m_axi_awid/arid/bid/rid
    .m_axi_awaddr       (dw_m_axi_awaddr),
    .m_axi_awlen        (dw_m_axi_awlen),
    .m_axi_awsize       (dw_m_axi_awsize),
    .m_axi_awburst      (dw_m_axi_awburst),
    .m_axi_awlock       (dw_m_axi_awlock),
    .m_axi_awcache      (dw_m_axi_awcache),
    .m_axi_awprot       (dw_m_axi_awprot),
    .m_axi_awregion     (),
    .m_axi_awqos        (),
    .m_axi_awvalid      (dw_m_axi_awvalid),
    .m_axi_awready      (dw_m_axi_awready),
    .m_axi_wdata        (dw_m_axi_wdata),
    .m_axi_wstrb        (dw_m_axi_wstrb),
    .m_axi_wlast        (dw_m_axi_wlast),
    .m_axi_wvalid       (dw_m_axi_wvalid),
    .m_axi_wready       (dw_m_axi_wready),
    .m_axi_bresp        (dw_m_axi_bresp),
    .m_axi_bvalid       (dw_m_axi_bvalid),
    .m_axi_bready       (dw_m_axi_bready),
    .m_axi_araddr       (dw_m_axi_araddr),
    .m_axi_arlen        (dw_m_axi_arlen),
    .m_axi_arsize       (dw_m_axi_arsize),
    .m_axi_arburst      (dw_m_axi_arburst),
    .m_axi_arlock       (dw_m_axi_arlock),
    .m_axi_arcache      (dw_m_axi_arcache),
    .m_axi_arprot       (dw_m_axi_arprot),
    .m_axi_arregion     (),
    .m_axi_arqos        (),
    .m_axi_arvalid      (dw_m_axi_arvalid),
    .m_axi_arready      (dw_m_axi_arready),
    .m_axi_rdata        (dw_m_axi_rdata),
    .m_axi_rresp        (dw_m_axi_rresp),
    .m_axi_rlast        (dw_m_axi_rlast),
    .m_axi_rvalid       (dw_m_axi_rvalid),
    .m_axi_rready       (dw_m_axi_rready)
);

// ====================================================================
// RTL AXI MUX: test_top (sel=0) or XDMA path (sel=1) → Register Slice
//   Mutually exclusive: test_top runs during test, XDMA reads after test_done
//   MIG has 512-bit data, 32-bit addr, 4-bit ID — single read/write thread
//   NOTE: mux drives/reads mux_m_axi_*; an axi_register_slice between the
//   mux and the MIG breaks the dwidth_conv → MUX → MIG combinational path
//   (300MHz setup violations, WNS -0.576ns in impl_1 @2026-07-20).
// ====================================================================
wire axi_mux_sel;
assign axi_mux_sel = ddr_reorder_test_done;

// ── Write Address Channel ──
assign mux_m_axi_awid      = axi_mux_sel ? 4'd0                 : c0_ddr4_s_axi_awid;
assign mux_m_axi_awaddr    = axi_mux_sel ? dw_m_axi_awaddr[31:0] : c0_ddr4_s_axi_awaddr;
assign mux_m_axi_awlen     = axi_mux_sel ? dw_m_axi_awlen       : c0_ddr4_s_axi_awlen;
assign mux_m_axi_awsize    = axi_mux_sel ? dw_m_axi_awsize      : c0_ddr4_s_axi_awsize;
assign mux_m_axi_awburst   = axi_mux_sel ? dw_m_axi_awburst     : c0_ddr4_s_axi_awburst;
assign mux_m_axi_awlock    = axi_mux_sel ? dw_m_axi_awlock      : 1'b0;
assign mux_m_axi_awcache   = axi_mux_sel ? dw_m_axi_awcache     : c0_ddr4_s_axi_awcache;
assign mux_m_axi_awprot    = axi_mux_sel ? dw_m_axi_awprot      : c0_ddr4_s_axi_awprot;
assign mux_m_axi_awqos     = 4'd0;
assign mux_m_axi_awvalid   = axi_mux_sel ? dw_m_axi_awvalid     : c0_ddr4_s_axi_awvalid;
assign c0_ddr4_s_axi_awready = (~axi_mux_sel) & mux_m_axi_awready;
assign dw_m_axi_awready    = axi_mux_sel  & mux_m_axi_awready;

// ── Write Data Channel ──
assign mux_m_axi_wdata     = axi_mux_sel ? dw_m_axi_wdata  : c0_ddr4_s_axi_wdata;
assign mux_m_axi_wstrb     = axi_mux_sel ? dw_m_axi_wstrb  : c0_ddr4_s_axi_wstrb;
assign mux_m_axi_wlast     = axi_mux_sel ? dw_m_axi_wlast  : c0_ddr4_s_axi_wlast;
assign mux_m_axi_wvalid    = axi_mux_sel ? dw_m_axi_wvalid : c0_ddr4_s_axi_wvalid;
assign c0_ddr4_s_axi_wready = (~axi_mux_sel) & mux_m_axi_wready;
assign dw_m_axi_wready     = axi_mux_sel  & mux_m_axi_wready;

// ── Write Response Channel ──
assign c0_ddr4_s_axi_bid   = mux_m_axi_bid;
assign c0_ddr4_s_axi_bresp = (~axi_mux_sel) ? mux_m_axi_bresp : 2'd0;
assign dw_m_axi_bresp      = axi_mux_sel  ? mux_m_axi_bresp : 2'd0;
assign c0_ddr4_s_axi_bvalid = (~axi_mux_sel) & mux_m_axi_bvalid;
assign dw_m_axi_bvalid     = axi_mux_sel  & mux_m_axi_bvalid;
assign mux_m_axi_bready    = axi_mux_sel ? dw_m_axi_bready : c0_ddr4_s_axi_bready;

// ── Read Address Channel ──
assign mux_m_axi_arid      = axi_mux_sel ? 4'd0                 : c0_ddr4_s_axi_arid;
assign mux_m_axi_araddr    = axi_mux_sel ? dw_m_axi_araddr[31:0] : c0_ddr4_s_axi_araddr;
assign mux_m_axi_arlen     = axi_mux_sel ? dw_m_axi_arlen       : c0_ddr4_s_axi_arlen;
assign mux_m_axi_arsize    = axi_mux_sel ? dw_m_axi_arsize      : c0_ddr4_s_axi_arsize;
assign mux_m_axi_arburst   = axi_mux_sel ? dw_m_axi_arburst     : c0_ddr4_s_axi_arburst;
assign mux_m_axi_arlock    = axi_mux_sel ? dw_m_axi_arlock      : 1'b0;
assign mux_m_axi_arcache   = axi_mux_sel ? dw_m_axi_arcache     : c0_ddr4_s_axi_arcache;
assign mux_m_axi_arprot    = axi_mux_sel ? dw_m_axi_arprot      : c0_ddr4_s_axi_arprot;
assign mux_m_axi_arqos     = 4'd0;
assign mux_m_axi_arvalid   = axi_mux_sel ? dw_m_axi_arvalid     : c0_ddr4_s_axi_arvalid;
assign c0_ddr4_s_axi_arready = (~axi_mux_sel) & mux_m_axi_arready;
assign dw_m_axi_arready    = axi_mux_sel  & mux_m_axi_arready;

// ── Read Data Channel ──
assign c0_ddr4_s_axi_rid   = mux_m_axi_rid;
assign c0_ddr4_s_axi_rdata = ({512{~axi_mux_sel}} & mux_m_axi_rdata);
assign dw_m_axi_rdata      = ({512{axi_mux_sel}}  & mux_m_axi_rdata);
assign c0_ddr4_s_axi_rresp = (~axi_mux_sel) ? mux_m_axi_rresp : 2'd0;
assign dw_m_axi_rresp      = axi_mux_sel  ? mux_m_axi_rresp : 2'd0;
assign c0_ddr4_s_axi_rlast = (~axi_mux_sel) & mux_m_axi_rlast;
assign dw_m_axi_rlast      = axi_mux_sel  & mux_m_axi_rlast;
assign c0_ddr4_s_axi_rvalid = (~axi_mux_sel) & mux_m_axi_rvalid;
assign dw_m_axi_rvalid     = axi_mux_sel  & mux_m_axi_rvalid;
assign mux_m_axi_rready    = axi_mux_sel ? dw_m_axi_rready : c0_ddr4_s_axi_rready;

// ====================================================================
// AXI Register Slice: MUX → MIG (fully registered on all 5 channels)
//   Breaks the combinational MUX + long routes into the MIG AXI slave
//   frontend.  Fully-registered mode adds 2 cycles of latency per channel,
//   which is irrelevant for both the reorder test and the XDMA debug path.
//   IP: axi_regslice_mig (create with prj/create_regslice_ip.tcl)
// ====================================================================
axi_regslice_mig u_axi_regslice_mig (
    .aclk               (s_clk_ddr),
    .aresetn            (c0_ddr4_aresetn),
    // Slave: from RTL MUX
    .s_axi_awid         (mux_m_axi_awid),
    .s_axi_awaddr       (mux_m_axi_awaddr),
    .s_axi_awlen        (mux_m_axi_awlen),
    .s_axi_awsize       (mux_m_axi_awsize),
    .s_axi_awburst      (mux_m_axi_awburst),
    .s_axi_awlock       (mux_m_axi_awlock),
    .s_axi_awcache      (mux_m_axi_awcache),
    .s_axi_awprot       (mux_m_axi_awprot),
    .s_axi_awregion     (4'd0),
    .s_axi_awqos        (mux_m_axi_awqos),
    .s_axi_awvalid      (mux_m_axi_awvalid),
    .s_axi_awready      (mux_m_axi_awready),
    .s_axi_wdata        (mux_m_axi_wdata),
    .s_axi_wstrb        (mux_m_axi_wstrb),
    .s_axi_wlast        (mux_m_axi_wlast),
    .s_axi_wvalid       (mux_m_axi_wvalid),
    .s_axi_wready       (mux_m_axi_wready),
    .s_axi_bid          (mux_m_axi_bid),
    .s_axi_bresp        (mux_m_axi_bresp),
    .s_axi_bvalid       (mux_m_axi_bvalid),
    .s_axi_bready       (mux_m_axi_bready),
    .s_axi_arid         (mux_m_axi_arid),
    .s_axi_araddr       (mux_m_axi_araddr),
    .s_axi_arlen        (mux_m_axi_arlen),
    .s_axi_arsize       (mux_m_axi_arsize),
    .s_axi_arburst      (mux_m_axi_arburst),
    .s_axi_arlock       (mux_m_axi_arlock),
    .s_axi_arcache      (mux_m_axi_arcache),
    .s_axi_arprot       (mux_m_axi_arprot),
    .s_axi_arregion     (4'd0),
    .s_axi_arqos        (mux_m_axi_arqos),
    .s_axi_arvalid      (mux_m_axi_arvalid),
    .s_axi_arready      (mux_m_axi_arready),
    .s_axi_rid          (mux_m_axi_rid),
    .s_axi_rdata        (mux_m_axi_rdata),
    .s_axi_rresp        (mux_m_axi_rresp),
    .s_axi_rlast        (mux_m_axi_rlast),
    .s_axi_rvalid       (mux_m_axi_rvalid),
    .s_axi_rready       (mux_m_axi_rready),
    // Master: to MIG C0_S_AXI
    .m_axi_awid         (smc_m_axi_awid),
    .m_axi_awaddr       (smc_m_axi_awaddr),
    .m_axi_awlen        (smc_m_axi_awlen),
    .m_axi_awsize       (smc_m_axi_awsize),
    .m_axi_awburst      (smc_m_axi_awburst),
    .m_axi_awlock       (smc_m_axi_awlock),
    .m_axi_awcache      (smc_m_axi_awcache),
    .m_axi_awprot       (smc_m_axi_awprot),
    .m_axi_awregion     (),
    .m_axi_awqos        (smc_m_axi_awqos),
    .m_axi_awvalid      (smc_m_axi_awvalid),
    .m_axi_awready      (smc_m_axi_awready),
    .m_axi_wdata        (smc_m_axi_wdata),
    .m_axi_wstrb        (smc_m_axi_wstrb),
    .m_axi_wlast        (smc_m_axi_wlast),
    .m_axi_wvalid       (smc_m_axi_wvalid),
    .m_axi_wready       (smc_m_axi_wready),
    .m_axi_bid          (smc_m_axi_bid),
    .m_axi_bresp        (smc_m_axi_bresp),
    .m_axi_bvalid       (smc_m_axi_bvalid),
    .m_axi_bready       (smc_m_axi_bready),
    .m_axi_arid         (smc_m_axi_arid),
    .m_axi_araddr       (smc_m_axi_araddr),
    .m_axi_arlen        (smc_m_axi_arlen),
    .m_axi_arsize       (smc_m_axi_arsize),
    .m_axi_arburst      (smc_m_axi_arburst),
    .m_axi_arlock       (smc_m_axi_arlock),
    .m_axi_arcache      (smc_m_axi_arcache),
    .m_axi_arprot       (smc_m_axi_arprot),
    .m_axi_arregion     (),
    .m_axi_arqos        (smc_m_axi_arqos),
    .m_axi_arvalid      (smc_m_axi_arvalid),
    .m_axi_arready      (smc_m_axi_arready),
    .m_axi_rid          (smc_m_axi_rid),
    .m_axi_rdata        (smc_m_axi_rdata),
    .m_axi_rresp        (smc_m_axi_rresp),
    .m_axi_rlast        (smc_m_axi_rlast),
    .m_axi_rvalid       (smc_m_axi_rvalid),
    .m_axi_rready       (smc_m_axi_rready)
);


// ====================================================================
// DDR Reorder Test — 3-phase: PRELOAD -> REORDER -> VERIFY
//   Phase 1: Write T-S-D-R test data to SRC_ADDR (0x0000_0000)
//   Phase 2: ddr_pingpong_16ram_reorder_v3 reads src, writes DST_ADDR (0x1000_0000)
//   Phase 3: Read back DST_ADDR, compare S-D-T-R expected values
//   VIO: vio_ddr_test_start triggers sequence, vio_ddr_test_rst aborts
//   o_status = {phase[1:0], err_cnt[15:0], busy, done}
// ====================================================================

wire               ddr_reorder_test_done;
wire [31:0]        ddr_reorder_test_status;
wire [3:0]         ila_reorder_phase;
wire [15:0]        ila_reorder_prel;
wire [15:0]        ila_reorder_veri;
wire [15:0]        ila_reorder_err;

wire [15:0] ila_axi_status = {13'd0, c0_ddr4_s_axi_arvalid, c0_ddr4_s_axi_rvalid, c0_ddr4_s_axi_bvalid};

// ILA debug: AXI R data path observation (Phase 3 verify)
wire [31:0] ila_rdata_l0  = c0_ddr4_s_axi_rdata[31:0];    // Lane 0: {T[3:0],S[11:0],R[3:0],D[11:0]}
wire [31:0] ila_rdata_l1  = c0_ddr4_s_axi_rdata[63:32];   // Lane 1: compare vs lane 0
wire        ila_rvalid    = c0_ddr4_s_axi_rvalid;
wire [31:0] ila_araddr    = c0_ddr4_s_axi_araddr;          // DST read address

// ILA debug: BRAM reorder observation (Phase 2)
wire [9:0]  ila_bram_rd_addr;
wire [31:0] ila_bram_rd_data_l0;
wire [5:0]  ila_bram_beat_cnt;
wire [2:0]  ila_bram_wr_sub_burst;
wire        ila_bram_state_wr_data;
wire [15:0] ila_bram_overlap_cnt;
wire [31:0] ila_first_err_actual;
wire [31:0] ila_first_err_expected;

// ILA probe8: {overlap_cnt[7:0], ram_rd_addr[9:0], beat_cnt[5:0], wr_sub_burst[2:0], state_wr_data}
// overlap_cnt tracks cycles where BRAM Port A (write) and Port B (read) are both active
wire [31:0] ila_probe8;
assign ila_probe8 = {ila_bram_overlap_cnt[7:0], ila_bram_rd_addr, ila_bram_beat_cnt, ila_bram_wr_sub_burst, ila_bram_state_wr_data};

// ILA probe9: BRAM lane 0 read data
wire [31:0] ila_probe9;
assign ila_probe9 = ila_bram_rd_data_l0;

// (ddr_test_top u_ddr_test_top — commented out, replaced by ddr_reorder_test_top)

ddr_reorder_test_top u_ddr_reorder_test (
    .i_clk              (s_clk_ddr),
    .i_rst              (~c0_ddr4_aresetn || ddr_held_in_reset || vio_ddr_test_rst),
    .i_start            (vio_ddr_ip_rst[1]),
    .o_done             (ddr_reorder_test_done),
    .o_status           (ddr_reorder_test_status),

    .i_axi_awready      (c0_ddr4_s_axi_awready),
    .o_axi_awvalid      (c0_ddr4_s_axi_awvalid),
    .o_axi_awid         (c0_ddr4_s_axi_awid),
    .o_axi_awaddr       (c0_ddr4_s_axi_awaddr),
    .o_axi_awlen        (c0_ddr4_s_axi_awlen),
    .o_axi_awsize       (c0_ddr4_s_axi_awsize),
    .o_axi_awburst      (c0_ddr4_s_axi_awburst),
    .o_axi_awcache      (c0_ddr4_s_axi_awcache),
    .o_axi_awprot       (c0_ddr4_s_axi_awprot),

    .i_axi_wready       (c0_ddr4_s_axi_wready),
    .o_axi_wvalid       (c0_ddr4_s_axi_wvalid),
    .o_axi_wdata        (c0_ddr4_s_axi_wdata),
    .o_axi_wstrb        (c0_ddr4_s_axi_wstrb),
    .o_axi_wlast        (c0_ddr4_s_axi_wlast),

    .o_axi_bready       (c0_ddr4_s_axi_bready),
    .i_axi_bid          (c0_ddr4_s_axi_bid),
    .i_axi_bresp        (c0_ddr4_s_axi_bresp),
    .i_axi_bvalid       (c0_ddr4_s_axi_bvalid),

    .i_axi_arready      (c0_ddr4_s_axi_arready),
    .o_axi_arvalid      (c0_ddr4_s_axi_arvalid),
    .o_axi_arid         (c0_ddr4_s_axi_arid),
    .o_axi_araddr       (c0_ddr4_s_axi_araddr),
    .o_axi_arlen        (c0_ddr4_s_axi_arlen),
    .o_axi_arsize       (c0_ddr4_s_axi_arsize),
    .o_axi_arburst      (c0_ddr4_s_axi_arburst),
    .o_axi_arcache      (c0_ddr4_s_axi_arcache),
    .o_axi_arprot       (c0_ddr4_s_axi_arprot),

    .o_axi_rready       (c0_ddr4_s_axi_rready),
    .i_axi_rid          (c0_ddr4_s_axi_rid),
    .i_axi_rdata        (c0_ddr4_s_axi_rdata),
    .i_axi_rresp        (c0_ddr4_s_axi_rresp),
    .i_axi_rlast        (c0_ddr4_s_axi_rlast),
    .i_axi_rvalid       (c0_ddr4_s_axi_rvalid),

    .dbg_phase          (ila_reorder_phase),
    .dbg_prel_burst     (ila_reorder_prel),
    .dbg_verify_cnt     (ila_reorder_veri),
    .dbg_err_cnt        (ila_reorder_err),
    .dbg_first_err_actual  (ila_first_err_actual),
    .dbg_first_err_expected(ila_first_err_expected),
    .dbg_ram_rd_addr    (ila_bram_rd_addr),
    .dbg_ram_rd_data_l0 (ila_bram_rd_data_l0),
    .dbg_beat_cnt       (ila_bram_beat_cnt),
    .dbg_wr_sub_burst   (ila_bram_wr_sub_burst),
    .dbg_state_wr_data  (ila_bram_state_wr_data),
    .dbg_bram_overlap_cnt(ila_bram_overlap_cnt),
    // Error data export (to PCIe wrapper)
    .o_first_err_valid      (pcie_err_first_valid),
    .o_first_err_burst      (pcie_err_first_burst),
    .o_first_err_beat       (pcie_err_first_beat),
    .o_first_err_lane       (pcie_err_first_lane),
    .o_first_err_expected   (pcie_err_first_expected),
    .o_first_err_actual     (pcie_err_first_actual),
    .o_err_cnt              (pcie_err_cnt),
    .o_phase                (pcie_err_phase)
);

// ILA probe remap: in Phase 4 show first_err details, otherwise normal signals
wire [31:0] ila_probe4_r;
wire [31:0] ila_probe9_r;
assign ila_probe4_r = (ila_reorder_phase == 4'd4) ? ila_first_err_expected : ila_rdata_l0;
assign ila_probe9_r = (ila_reorder_phase == 4'd4) ? ila_first_err_actual   : ila_bram_rd_data_l0;

// ILA for reorder test observation (s_clk_ddr domain)
// Phase 0-3: probe4=rdata_l0, probe9=bram_rd_data_l0
// Phase 4:    probe4=first_err_expected, probe9=first_err_actual
ila_reorder u_ila_reorder (
    .clk        (s_clk_ddr),
    .probe0     (ila_reorder_phase),
    .probe1     (ila_reorder_err),
    .probe2     (c0_ddr4_s_axi_arvalid),
    .probe3     (ila_reorder_veri),
    .probe4     (ila_probe4_r),
    .probe5     (ila_rdata_l1),
    .probe6     (ila_rvalid),
    .probe7     (ila_araddr),
    .probe8     (ila_probe8),
    .probe9     (ila_probe9_r)
);

    // PCIe test_done assignment (s_clk_ddr domain → error_log CDC)
    assign pcie_err_test_done = ddr_reorder_test_done;

    // ====================================================================
    // PCIe XDMA Wrapper — Error Data Export via PCIe Gen3 x4
    // ====================================================================
    ddr_pcie_wrapper u_pcie (
        .pcie_rstn              (pcie_rstn),
        .pcie_clk_p             (pcie_clk_p),
        .pcie_clk_n             (pcie_clk_n),
        .pcie_txp               (pcie_txp),
        .pcie_txn               (pcie_txn),
        .pcie_rxp               (pcie_rxp),
        .pcie_rxn               (pcie_rxn),

        .pcie_user_lnk_up       (pcie_user_lnk_up),
        .pcie_axi_aclk          (pcie_axi_aclk),
        .pcie_axi_aresetn       (pcie_axi_aresetn),

        .i_test_done            (pcie_err_test_done),
        .i_first_err_valid      (pcie_err_first_valid),
        .i_first_err_burst      (pcie_err_first_burst),
        .i_first_err_beat       (pcie_err_first_beat),
        .i_first_err_lane       (pcie_err_first_lane),
        .i_first_err_expected   (pcie_err_first_expected),
        .i_first_err_actual     (pcie_err_first_actual),
        .i_err_cnt              (pcie_err_cnt),
        .i_phase                (pcie_err_phase),

        // M_AXI — to SmartConnect S01 (256-bit, 64-bit addr)
        .m_axi_awid             (xdma_m_axi_awid),
        .m_axi_awaddr           (xdma_m_axi_awaddr),
        .m_axi_awlen            (xdma_m_axi_awlen),
        .m_axi_awsize           (xdma_m_axi_awsize),
        .m_axi_awburst          (xdma_m_axi_awburst),
        .m_axi_awprot           (xdma_m_axi_awprot),
        .m_axi_awvalid          (xdma_m_axi_awvalid),
        .m_axi_awlock           (xdma_m_axi_awlock),
        .m_axi_awcache          (xdma_m_axi_awcache),
        .m_axi_awready          (xdma_m_axi_awready),
        .m_axi_wdata            (xdma_m_axi_wdata),
        .m_axi_wstrb            (xdma_m_axi_wstrb),
        .m_axi_wlast            (xdma_m_axi_wlast),
        .m_axi_wvalid           (xdma_m_axi_wvalid),
        .m_axi_wready           (xdma_m_axi_wready),
        .m_axi_bid              (xdma_m_axi_bid),
        .m_axi_bresp            (xdma_m_axi_bresp),
        .m_axi_bvalid           (xdma_m_axi_bvalid),
        .m_axi_bready           (xdma_m_axi_bready),
        .m_axi_arid             (xdma_m_axi_arid),
        .m_axi_araddr           (xdma_m_axi_araddr),
        .m_axi_arlen            (xdma_m_axi_arlen),
        .m_axi_arsize           (xdma_m_axi_arsize),
        .m_axi_arburst          (xdma_m_axi_arburst),
        .m_axi_arprot           (xdma_m_axi_arprot),
        .m_axi_arvalid          (xdma_m_axi_arvalid),
        .m_axi_arlock           (xdma_m_axi_arlock),
        .m_axi_arcache          (xdma_m_axi_arcache),
        .m_axi_arready          (xdma_m_axi_arready),
        .m_axi_rid              (xdma_m_axi_rid),
        .m_axi_rdata            (xdma_m_axi_rdata),
        .m_axi_rresp            (xdma_m_axi_rresp),
        .m_axi_rlast            (xdma_m_axi_rlast),
        .m_axi_rvalid           (xdma_m_axi_rvalid),
        .m_axi_rready           (xdma_m_axi_rready)
    );

`endif





//------------------------------ clk ------------------------//



wire            vio_clk_trig         ;
wire            vio_clk_rd_trig      ;
wire[12:0]      vio_clk_rd_addr      ;
wire[7:0]       vio_rd_data          ;

wire            vio_clk_rst     ;
reg             r_clk_rst       ;

vio_clk_spi u_vio_clk_spi(

    .clk                (s_clk_15M_freerun      ),
    .probe_out0         (vio_clk_trig           ),
    .probe_out1         (vio_clk_rd_trig           ),
    .probe_out2         (vio_clk_rd_addr           ),
    .probe_out3         (vio_clk_rst            ),

    .probe_in0          (vio_rd_data           ) 

);

reg[15:0]       cnt_250M    ;
always @(posedge s_clk_250M) begin
    if(s_sys_rst_250) begin
        cnt_250M <= 16'd0;
    end else begin
        cnt_250M <= cnt_250M +16'd1;
    end
end

reg[9:0]       cnt_15M    ;
always @(posedge s_clk_15M_freerun) begin
    if(s_sys_rst_15M) begin
        cnt_15M <= 16'd0;
    end else if(cnt_15M<10'd1023)begin
        cnt_15M <= cnt_15M +16'd1;
    end
end

clk_spi_top u_clk_spi_top(

    .i_clk                    (s_clk_15M_freerun        ),
    .i_rst                    (s_sys_rst_15M            ),

    .i_tirg                   (cnt_15M>10'd1000 && cnt_15M<10'd1023  ),//vio_clk_trig             ),

    .i_rd_trig                (vio_clk_rd_trig          ),
    .i_rd_addr                (vio_clk_rd_addr          ),
    .o_rd_data                (vio_rd_data              ),

    .o_CLK_DATA               (o_CLK_DATA   ),
    .o_CLK_LE                 (o_CLK_LE     ),
    .o_CLK_Clk                (o_CLK_Clk    ),

    .o_ddr_rst                (clk_ddr_rst  ),
    .i_cnt_250M               (cnt_250M     )     

);



always @(posedge s_clk_15M_freerun) begin
    if(s_sys_rst_15M) begin
        r_clk_rst <= 1;
    end else begin
        r_clk_rst <= vio_clk_rst; 
    end
end

assign o_CLK_RST = 1'b0 ;// r_clk_rst ;


// wire    s_clk_300M  ;

// IBUFDS i_clk_300M_ibufds (
//   .I  (c0_sys_clk_p     ),
//   .IB (c0_sys_clk_n     ),
//   .O  (s_clk_300M       )
// );


reg[13:0]   cnt_300M  ;
always @(posedge s_clk_ddr) begin
  if(s_sys_rst_ddr) begin
    cnt_300M <= 0;
  end else begin
    cnt_300M <= cnt_300M+1'b1;
  end
end

assign  o_TP389  = cnt_300M[13]   ;


reg   r_ddr_test_err  ;

always @(posedge s_clk_ddr) begin
  if(s_sys_rst_ddr) begin
    r_ddr_test_err <= 0;
  end
  else if (ddr_reorder_test_done && |ddr_reorder_test_status[15:0]) begin
    // reorder verify errors detected
    r_ddr_test_err <= 1;
  end else begin
  end
end

assign  o_TP388 = r_ddr_test_err ;

// ila_300M u_ila_300M
// (
//     .clk                    (s_clk_300M                  ),
//     .probe0                 (cnt_300M                 )
// );



//pcie





endmodule



