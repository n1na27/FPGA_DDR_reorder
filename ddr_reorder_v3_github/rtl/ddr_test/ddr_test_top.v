`timescale 1ps / 1ps

module ddr_test_top
(
    input               i_clk                       , //300M
    input               i_rst                       ,

    input               i_timer_en                  ,

    output              o_test_err                  ,


//--------------------------- axi master----------------------------------------//
    input               i_axi4_m_awready       , // write address channel
    output              o_axi4_m_awvalid       , // write address channel
    output  [3:0]       o_axi4_m_awid          , // write address channel
    output  [31:0]      o_axi4_m_awaddr        , // write address channel
    output  [7:0]       o_axi4_m_awlen         , // write address channel
    output  [2:0]       o_axi4_m_awsize        , // write address channel
    output  [1:0]       o_axi4_m_awburst       , // write address channel
    output              o_axi4_m_awlock        , // write address channel
    output  [3:0]       o_axi4_m_awcache       , // write address channel
    output  [2:0]       o_axi4_m_awport        , // write address channel

    input               i_axi4_m_wready        , // write data channel
    output              o_axi4_m_wvalid        , // write data channel
    output  [511:0]     o_axi4_m_wdata         , // write data channel    
    output  [63:0]      o_axi4_m_wstrb         , // write data channel
    output              o_axi4_m_wlast         , // write data channel

    output              o_axi4_m_bready        , // response channel
    input               i_axi4_m_bvalid        , // response channel
    input  [3:0]        i_axi4_m_bid           , // response channel    
    input  [1:0]        i_axi4_m_bresp         , // response channel

    input               i_axi4_m_arready       , // read addrss channel
    output              o_axi4_m_arvalid       , // read addrss channel
    output [3:0]        o_axi4_m_arid          , // read addrss channel
    output [31:0]       o_axi4_m_araddr        , // read addrss channel
    output [7:0]        o_axi4_m_arlen         , // read addrss channel
    output [2:0]        o_axi4_m_arsize        , // read addrss channel
    output [1:0]        o_axi4_m_arburst       , // read addrss channel
    output              o_axi4_m_arlock        , // read addrss channel
    output [3:0]        o_axi4_m_arcache       , // read addrss channel
    output [2:0]        o_axi4_m_arport        , // read addrss channel  

    output              o_axi4_m_rready        , // read data channel
    input               i_axi4_m_rvalid        , // read data channel
    input  [3:0]        i_axi4_m_rid           , // read data channel   
    input  [511:0]      i_axi4_m_rdata         , // read data channel    
    input  [1:0]        i_axi4_m_rresp         , // read data channel
    input               i_axi4_m_rlast           // read data channel   
);






//20FPS   wr & rd  512Mbit   64*1024*512*16

//wr AXI
//burst len = 256
//burst num of 1 chirp =48*1024*16/512/256=6

`ifdef DDR_SIM
localparam 	DATA_DEPTH  =       32'h2000_0000 - 32'h1   ;
localparam  TIMER_CNT   =       25'd45000-25'd1 ;//25'd2040000-25'd1  ;//25'd45000-25'd1      ; 
localparam  BURST_LEN   =       9'd256                  ;
localparam  BURST_NUM   =       6                       ; //1 chirp
localparam  CHIRP_NUM   =       10'd10 ;//10'd512                 ;

`else 
localparam  DATA_DEPTH  =       32'h2000_0000 - 32'h1   ;
localparam  TIMER_CNT   =       25'd15000000-25'd1      ; //20FPS @300MHz
localparam  BURST_LEN   =       9'd256                  ;
localparam  BURST_NUM   =       6                       ; //1 chirp
localparam  CHIRP_NUM   =       10'd512                 ;

`endif

wire[15:0]  vio_chirp_num       ;

wire                ram_rd_en           ;
wire[511:0]         ram_rd_data         ;
wire                chirp_ddr_wr_done   ;


wire                buf_in_vld          ;
wire[511:0]         buf_in_data         ;
wire                buf_in_req          ;
wire[31:0]          buf_in_start_addr   ;
wire                axi_wr_ready        ;

wire                buf_out_vld         ;
wire[511:0]         buf_out_data        ;
wire                buf_out_req         ;
wire[31:0]          buf_out_start_addr  ;

wire                chirp_rd_done       ;


wire[10:0]          wr_burst_cnt_rd     ;
wire[11:0]          wr_ram_rd_cnt       ;
wire[1:0]           wr_shift_cnt        ;


reg[24:0]       timer_r         ;
wire            new_frame       ;
reg[1:0]        timer_trig_r    ;
wire            new_chirp       ;

reg[15:0]       chirp_cnt       ;

wire            rst_s           ;

rst_ctrl u_rst(
    .i_clk                  (i_clk          ),   
    .i_rst_async            (i_rst          ), 
    .o_rst_sync             (rst_s          )   
);



always @(posedge i_clk) begin 
    if(rst_s) begin
        timer_r     <= TIMER_CNT-25'd150    ;
    end 
    else if (timer_r >= TIMER_CNT) begin
        timer_r     <= 25'h0    ;
    end
    else if(i_timer_en)begin
        timer_r     <= timer_r + 25'd1    ;
    end
    else begin
    end
end

always @(posedge i_clk) begin 
    if(rst_s) begin
        timer_trig_r    <= 0 ;
    end 
    else begin
        timer_trig_r    <=  {timer_trig_r[0],timer_r >= TIMER_CNT};
    end
end

assign  new_frame = timer_trig_r == 2'b01 ;

reg[15:0]   chirp_wr_done_r       ;
always @(posedge i_clk) begin  
    if(rst_s) begin
        chirp_wr_done_r     <= 16'hffff ;
    end 
    else begin
        chirp_wr_done_r     <= {chirp_wr_done_r[14:0] , chirp_ddr_wr_done} ;
    end
end

reg[15:0]   chirp_rd_done_r     ;
always @(posedge i_clk) begin  
    if(rst_s) begin
        chirp_rd_done_r     <= 16'hffff ;
    end 
    else begin
        chirp_rd_done_r     <= {chirp_rd_done_r[14:0] , chirp_rd_done} ;
    end
end

assign  new_chirp = new_frame || (chirp_rd_done_r[15:14]==2'b01 && chirp_cnt<vio_chirp_num) ;


always @(posedge i_clk) begin 
    if(rst_s) begin
        chirp_cnt <= vio_chirp_num ;
    end 
    else if (new_frame) begin
        chirp_cnt <= 0 ;
    end
    else if (chirp_rd_done_r[10:9]==2'b01) begin
        chirp_cnt <= chirp_cnt < vio_chirp_num ? chirp_cnt+1'b1 : chirp_cnt  ;
    end
    else begin
    end
end


//test err detect
reg[29:0]   buf_out_cnt     ;
reg         buf_out_vld_r   ;
reg[511:0]  buf_out_data_r  ;
reg[15:0]   test_err_r      ;
wire        test_err        ;

always @(posedge i_clk) begin 
    if(rst_s) begin
        buf_out_cnt <= 0;
    end 
    else if (new_frame) begin
        buf_out_cnt <= 0;
    end
    else if (buf_out_vld) begin
        buf_out_cnt <= buf_out_cnt+1'b1;
    end
    else begin
    end
end

always @(posedge i_clk) begin 
    if(rst_s) begin
        buf_out_vld_r   <= 0;
        buf_out_data_r  <= 0;
    end 
    else if(buf_out_vld) begin
        buf_out_vld_r   <= 1'b1;
        buf_out_data_r  <= buf_out_data; 
    end
    else begin
        buf_out_vld_r   <= 0;
    end
end

always @(posedge i_clk) begin 
    if(rst_s) begin
        test_err_r <= 0;
    end 
    else if (new_frame) begin
        test_err_r <= 0;
    end
    else if (buf_out_vld && buf_out_cnt>0) begin
        // test_err_r <= (buf_out_data-buf_out_data_r)!=512'h00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010  ;
        
        test_err_r[ 0]   <=  buf_out_data[31+ 0*32:0+ 0*32] -  buf_out_data_r[31+ 0*32:0+ 0*32] != 32'h00000010 ;
        test_err_r[ 1]   <=  buf_out_data[31+ 1*32:0+ 1*32] -  buf_out_data_r[31+ 1*32:0+ 1*32] != 32'h00000010 ;
        test_err_r[ 2]   <=  buf_out_data[31+ 2*32:0+ 2*32] -  buf_out_data_r[31+ 2*32:0+ 2*32] != 32'h00000010 ;
        test_err_r[ 3]   <=  buf_out_data[31+ 3*32:0+ 3*32] -  buf_out_data_r[31+ 3*32:0+ 3*32] != 32'h00000010 ;
        test_err_r[ 4]   <=  buf_out_data[31+ 4*32:0+ 4*32] -  buf_out_data_r[31+ 4*32:0+ 4*32] != 32'h00000010 ;
        test_err_r[ 5]   <=  buf_out_data[31+ 5*32:0+ 5*32] -  buf_out_data_r[31+ 5*32:0+ 5*32] != 32'h00000010 ;
        test_err_r[ 6]   <=  buf_out_data[31+ 6*32:0+ 6*32] -  buf_out_data_r[31+ 6*32:0+ 6*32] != 32'h00000010 ;
        test_err_r[ 7]   <=  buf_out_data[31+ 7*32:0+ 7*32] -  buf_out_data_r[31+ 7*32:0+ 7*32] != 32'h00000010 ;
        test_err_r[ 8]   <=  buf_out_data[31+ 8*32:0+ 8*32] -  buf_out_data_r[31+ 8*32:0+ 8*32] != 32'h00000010 ;
        test_err_r[ 9]   <=  buf_out_data[31+ 9*32:0+ 9*32] -  buf_out_data_r[31+ 9*32:0+ 9*32] != 32'h00000010 ;
        test_err_r[10]   <=  buf_out_data[31+10*32:0+10*32] -  buf_out_data_r[31+10*32:0+10*32] != 32'h00000010 ;
        test_err_r[11]   <=  buf_out_data[31+11*32:0+11*32] -  buf_out_data_r[31+11*32:0+11*32] != 32'h00000010 ;
        test_err_r[12]   <=  buf_out_data[31+12*32:0+12*32] -  buf_out_data_r[31+12*32:0+12*32] != 32'h00000010 ;
        test_err_r[13]   <=  buf_out_data[31+13*32:0+13*32] -  buf_out_data_r[31+13*32:0+13*32] != 32'h00000010 ;
        test_err_r[14]   <=  buf_out_data[31+14*32:0+14*32] -  buf_out_data_r[31+14*32:0+14*32] != 32'h00000010 ;
        test_err_r[15]   <=  buf_out_data[31+15*32:0+15*32] -  buf_out_data_r[31+15*32:0+15*32] != 32'h00000010 ;

    end
    else begin

    end
end

assign  test_err = |test_err_r ;


reg[511:0]      test_data_wr    ;
reg[511:0]      test_data_wr_d0 ;
reg[511:0]      test_data_wr_d1 ;

always @(posedge i_clk) begin 
    if(rst_s) begin
        test_data_wr <= 0;
    end 
    else if (new_frame) begin
        // test_data_wr <= 512'h0000000f_0000000e_0000000d_0000000c_0000000b_0000000a_00000009_00000008_00000007_00000006_00000005_00000004_00000003_00000002_00000001_00000000;
    
        test_data_wr[31+ 0*32:0+ 0*32]    <=  32'h00000000    ;
        test_data_wr[31+ 1*32:0+ 1*32]    <=  32'h00000001    ;
        test_data_wr[31+ 2*32:0+ 2*32]    <=  32'h00000002    ;
        test_data_wr[31+ 3*32:0+ 3*32]    <=  32'h00000003    ;
        test_data_wr[31+ 4*32:0+ 4*32]    <=  32'h00000004    ;
        test_data_wr[31+ 5*32:0+ 5*32]    <=  32'h00000005    ;
        test_data_wr[31+ 6*32:0+ 6*32]    <=  32'h00000006    ;
        test_data_wr[31+ 7*32:0+ 7*32]    <=  32'h00000007    ;
        test_data_wr[31+ 8*32:0+ 8*32]    <=  32'h00000008    ;
        test_data_wr[31+ 9*32:0+ 9*32]    <=  32'h00000009    ;
        test_data_wr[31+10*32:0+10*32]    <=  32'h0000000A    ;
        test_data_wr[31+11*32:0+11*32]    <=  32'h0000000B    ;
        test_data_wr[31+12*32:0+12*32]    <=  32'h0000000C    ;
        test_data_wr[31+13*32:0+13*32]    <=  32'h0000000D    ;
        test_data_wr[31+14*32:0+14*32]    <=  32'h0000000E    ;
        test_data_wr[31+15*32:0+15*32]    <=  32'h0000000F    ;

    end
    else if (ram_rd_en) begin
        // test_data_wr <= test_data_wr + 512'h00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010_00000010 ;
        
        test_data_wr[31+ 0*32:0+ 0*32]    <=  test_data_wr[31+ 0*32:0+ 0*32] + 32'h00000010    ;
        test_data_wr[31+ 1*32:0+ 1*32]    <=  test_data_wr[31+ 1*32:0+ 1*32] + 32'h00000010    ;
        test_data_wr[31+ 2*32:0+ 2*32]    <=  test_data_wr[31+ 2*32:0+ 2*32] + 32'h00000010    ;
        test_data_wr[31+ 3*32:0+ 3*32]    <=  test_data_wr[31+ 3*32:0+ 3*32] + 32'h00000010    ;
        test_data_wr[31+ 4*32:0+ 4*32]    <=  test_data_wr[31+ 4*32:0+ 4*32] + 32'h00000010    ;
        test_data_wr[31+ 5*32:0+ 5*32]    <=  test_data_wr[31+ 5*32:0+ 5*32] + 32'h00000010    ;
        test_data_wr[31+ 6*32:0+ 6*32]    <=  test_data_wr[31+ 6*32:0+ 6*32] + 32'h00000010    ;
        test_data_wr[31+ 7*32:0+ 7*32]    <=  test_data_wr[31+ 7*32:0+ 7*32] + 32'h00000010    ;
        test_data_wr[31+ 8*32:0+ 8*32]    <=  test_data_wr[31+ 8*32:0+ 8*32] + 32'h00000010    ;
        test_data_wr[31+ 9*32:0+ 9*32]    <=  test_data_wr[31+ 9*32:0+ 9*32] + 32'h00000010    ;
        test_data_wr[31+10*32:0+10*32]    <=  test_data_wr[31+10*32:0+10*32] + 32'h00000010    ;
        test_data_wr[31+11*32:0+11*32]    <=  test_data_wr[31+11*32:0+11*32] + 32'h00000010    ;
        test_data_wr[31+12*32:0+12*32]    <=  test_data_wr[31+12*32:0+12*32] + 32'h00000010    ;
        test_data_wr[31+13*32:0+13*32]    <=  test_data_wr[31+13*32:0+13*32] + 32'h00000010    ;
        test_data_wr[31+14*32:0+14*32]    <=  test_data_wr[31+14*32:0+14*32] + 32'h00000010    ;
        test_data_wr[31+15*32:0+15*32]    <=  test_data_wr[31+15*32:0+15*32] + 32'h00000010    ;
    end
    else begin

    end
end

always @(posedge i_clk) begin 
    if(rst_s) begin
        test_data_wr_d0     <= 0 ;
        test_data_wr_d1     <= 0 ;
    end else begin
        test_data_wr_d0     <= test_data_wr     ;
        test_data_wr_d1     <= test_data_wr_d0  ;
    end
end

assign  ram_rd_data = test_data_wr_d1 ;



ddr_axi_wr#(
    .BURST_LEN                  (BURST_LEN  ),
    .BURST_NUM                  (BURST_NUM  )
)u_ddr_axi_wr(

    .i_axi_clk                  (i_clk       ),
    .i_axi_rst                  (rst_s       ),     

    .i_new_frame                (new_frame   ),  
    .i_new_chirp                (new_chirp   ),

    .i_frame_addr               (32'h0        ),

    .o_ram_rd_en                (ram_rd_en      ),
    .i_ram_rd_data              (ram_rd_data    ), //delay o_ram_rd_en 2clk

    .o_chirp_ddr_wr_done        (chirp_ddr_wr_done   ),
    


    .i_axi4_m_wready            (axi_wr_ready       ),

    .o_buf_in_vld               (buf_in_vld         ),
    .o_buf_in_data              (buf_in_data        ),
    .o_buf_in_req               (buf_in_req         ),
    .o_buf_in_start_addr        (buf_in_start_addr  ),


    .o_burst_cnt_rd             (wr_burst_cnt_rd    ),
    .o_ram_rd_cnt               (wr_ram_rd_cnt      ),
    .o_shift_cnt                (wr_shift_cnt       )

);



//debug
wire        vio_ddr_newframe    ;
wire        vio_ddr_rd          ;
reg[4:0]    vio_ddr_rd_dly      ;



always @(posedge i_clk) begin 
    if(rst_s) begin
        vio_ddr_rd_dly <= 5'h0;
    end else begin
        vio_ddr_rd_dly <= {vio_ddr_rd_dly[3:0],vio_ddr_rd} ;
    end
end

vio_ddr_test u_ddr_rd(

    .clk                (i_clk              ),
    .probe_out0         (vio_ddr_newframe   ),
    .probe_out1         (vio_ddr_rd         ),
    .probe_out2         (vio_chirp_num      )

);



ddr_axi_rd#(
    .BURST_LEN                  (BURST_LEN    ) ,
    .BURST_NUM                  (BURST_NUM    ) 
)u_ddr_axi_rd(

    .i_axi_clk                  (i_clk   ),
    .i_axi_rst                  (rst_s   ),     
 
    .i_new_frame                ((vio_ddr_newframe &&vio_ddr_rd_dly[3:0]==4'b0011)  || new_frame          ),  
    .i_new_chirp                (vio_ddr_rd_dly[4:1]==4'b0011  || chirp_wr_done_r[15:14]==2'b01  ),

    .i_frame_addr               (32'h0 ),

    .o_rd_done                  (chirp_rd_done  ),

    .i_buf_out_vld              (buf_out_vld         ),
    .i_buf_out_data             (buf_out_data        ),
    .o_buf_out_req              (buf_out_req         ),
    .o_buf_out_start_addr       (buf_out_start_addr  )   

);






ddr_axi_master#(
    .BURST_LEN              (BURST_LEN )
)u_ddr_axi_master(
    .i_axi_clk               (i_clk     ),
    .i_axi_rst               (rst_s     ),

//------ axi rd------//
    .o_buf_out_vld           (buf_out_vld       ),
    .o_buf_out_data          (buf_out_data      ),
    .i_buf_out_req           (buf_out_req       ),
    .i_buf_out_start_addr    (buf_out_start_addr), 

//------ axi wr------//
    .i_buf_in_vld            (buf_in_vld        ),
    .i_buf_in_data           (buf_in_data       ),
    .i_buf_in_req            (buf_in_req        ),
    .i_buf_in_start_addr     (buf_in_start_addr ),

    .o_axi_wr_ready          (axi_wr_ready      ),

//================ AXI4 master ==================
    .i_axi4_m_awready        (i_axi4_m_awready  ), 
    .o_axi4_m_awvalid        (o_axi4_m_awvalid  ), 
    .o_axi4_m_awid           (o_axi4_m_awid     ), 
    .o_axi4_m_awaddr         (o_axi4_m_awaddr   ), 
    .o_axi4_m_awlen          (o_axi4_m_awlen    ), 
    .o_axi4_m_awsize         (o_axi4_m_awsize   ), 
    .o_axi4_m_awburst        (o_axi4_m_awburst  ), 
    .o_axi4_m_awlock         (o_axi4_m_awlock   ), 
    .o_axi4_m_awcache        (o_axi4_m_awcache  ), 
    .o_axi4_m_awport         (o_axi4_m_awport   ), 

    .i_axi4_m_wready         (i_axi4_m_wready   ), 
    .o_axi4_m_wvalid         (o_axi4_m_wvalid   ), 
    .o_axi4_m_wdata          (o_axi4_m_wdata    ),  
    .o_axi4_m_wstrb          (o_axi4_m_wstrb    ), 
    .o_axi4_m_wlast          (o_axi4_m_wlast    ), 

    .o_axi4_m_bready         (o_axi4_m_bready   ), 
    .i_axi4_m_bvalid         (i_axi4_m_bvalid   ), 
    .i_axi4_m_bid            (i_axi4_m_bid      ), 
    .i_axi4_m_bresp          (i_axi4_m_bresp    ), 

    .i_axi4_m_arready        (i_axi4_m_arready  ), 
    .o_axi4_m_arvalid        (o_axi4_m_arvalid  ), 
    .o_axi4_m_arid           (o_axi4_m_arid     ), 
    .o_axi4_m_araddr         (o_axi4_m_araddr   ), 
    .o_axi4_m_arlen          (o_axi4_m_arlen    ), 
    .o_axi4_m_arsize         (o_axi4_m_arsize   ), 
    .o_axi4_m_arburst        (o_axi4_m_arburst  ), 
    .o_axi4_m_arlock         (o_axi4_m_arlock   ), 
    .o_axi4_m_arcache        (o_axi4_m_arcache  ), 
    .o_axi4_m_arport         (o_axi4_m_arport   ), 

    .o_axi4_m_rready         (o_axi4_m_rready   ), 
    .i_axi4_m_rvalid         (i_axi4_m_rvalid   ), 
    .i_axi4_m_rid            (i_axi4_m_rid      ), 
    .i_axi4_m_rdata          (i_axi4_m_rdata    ), 
    .i_axi4_m_rresp          (i_axi4_m_rresp    ), 
    .i_axi4_m_rlast          (i_axi4_m_rlast    ),  

    .o_write_error           ( )      
);

`ifdef DDR_SIM

`else 


reg                     r_new_frame                   ;
reg                     r_new_chirp                   ;
reg[15:0]                r_chirp_cnt                   ;
reg                     r_chirp_ddr_wr_done           ;
reg                     r_chirp_rd_done               ;
reg[29:0]               r_buf_out_cnt                 ;
reg                     r_buf_out_vld                 ;
reg[31:0]               r_buf_out_data_31_0           ;
reg[31:0]               r_buf_out_data_511_480        ;
reg                     r_test_err                    ;
reg                     r_ram_rd_en                   ;
reg[31:0]               r_ram_rd_data_31_0            ;
reg                     r_axi_wr_ready                ;
reg                     r_buf_in_vld                  ;
reg[31:0]               r_buf_in_data_31_0            ;
reg                     r_buf_in_req                  ;
reg[10:0]               r_wr_burst_cnt_rd             ;
reg[11:0]               r_wr_ram_rd_cnt               ;
reg[1:0]                r_wr_shift_cnt                ;
reg                     r_chirp_rd_done               ;
reg                     r_buf_out_req                 ;
reg                     r_i_axi4_m_awready            ;
reg                     r_o_axi4_m_awvalid            ;
reg[31:0]               r_o_axi4_m_awaddr             ;
reg[7:0]                r_o_axi4_m_awlen              ;
reg                     r_i_axi4_m_wready             ;
reg                     r_o_axi4_m_wvalid             ;
reg[31:0]               r_o_axi4_m_wdata_31_0         ;
reg[31:0]               r_o_axi4_m_wdata_511_480      ;
reg                     r_o_axi4_m_wstrb_0            ;
reg                     r_o_axi4_m_wlast              ;
reg                     r_i_axi4_m_arready            ;
reg                     r_o_axi4_m_arvalid            ;
reg[31:0]               r_o_axi4_m_araddr             ;
reg[7:0]                r_o_axi4_m_arlen              ;
reg                     r_o_axi4_m_rready             ;
reg                     r_i_axi4_m_rvalid             ;
reg[31:0]               r_i_axi4_m_rdata_31_0         ;
reg[31:0]               r_i_axi4_m_rdata_511_480      ;
reg                     r_i_axi4_m_rlast              ;

always @(posedge i_clk) begin 
    if(rst_s) begin

    end 
    else begin
            r_new_frame                   <=  new_frame                   ;
            r_new_chirp                   <=  new_chirp                   ;
            r_chirp_cnt                   <=  chirp_cnt                   ;
            r_chirp_ddr_wr_done           <=  chirp_ddr_wr_done           ;
            r_chirp_rd_done               <=  chirp_rd_done               ;
            r_buf_out_cnt                 <=  buf_out_cnt                 ;
            r_buf_out_vld                 <=  buf_out_vld                 ;
            r_buf_out_data_31_0           <=  buf_out_data[31:0]          ;
            r_buf_out_data_511_480        <=  buf_out_data[511:480]       ;
            r_test_err                    <=  test_err                    ;
            r_ram_rd_en                   <=  ram_rd_en                   ;
            r_ram_rd_data_31_0            <=  ram_rd_data[31:0]           ;
            r_axi_wr_ready                <=  axi_wr_ready                ;
            r_buf_in_vld                  <=  buf_in_vld                  ;
            r_buf_in_data_31_0            <=  buf_in_data[31:0]           ;
            r_buf_in_req                  <=  buf_in_req                  ;
            r_wr_burst_cnt_rd             <=  wr_burst_cnt_rd             ;
            r_wr_ram_rd_cnt               <=  wr_ram_rd_cnt               ;
            r_wr_shift_cnt                <=  wr_shift_cnt                ;
            r_chirp_rd_done               <=  chirp_rd_done               ;
            r_buf_out_req                 <=  buf_out_req                 ;
            r_i_axi4_m_awready            <=  i_axi4_m_awready            ;
            r_o_axi4_m_awvalid            <=  o_axi4_m_awvalid            ;
            r_o_axi4_m_awaddr             <=  o_axi4_m_awaddr             ;
            r_o_axi4_m_awlen              <=  o_axi4_m_awlen              ;
            r_i_axi4_m_wready             <=  i_axi4_m_wready             ;
            r_o_axi4_m_wvalid             <=  o_axi4_m_wvalid             ;
            r_o_axi4_m_wdata_31_0         <=  o_axi4_m_wdata[31:0]        ;
            r_o_axi4_m_wdata_511_480      <=  o_axi4_m_wdata[511:480]     ;
            r_o_axi4_m_wstrb_0            <=  o_axi4_m_wstrb[0]           ;
            r_o_axi4_m_wlast              <=  o_axi4_m_wlast              ;
            r_i_axi4_m_arready            <=  i_axi4_m_arready            ;
            r_o_axi4_m_arvalid            <=  o_axi4_m_arvalid            ;
            r_o_axi4_m_araddr             <=  o_axi4_m_araddr             ;
            r_o_axi4_m_arlen              <=  o_axi4_m_arlen              ;
            r_o_axi4_m_rready             <=  o_axi4_m_rready             ;
            r_i_axi4_m_rvalid             <=  i_axi4_m_rvalid             ;
            r_i_axi4_m_rdata_31_0         <=  i_axi4_m_rdata[31:0]        ;
            r_i_axi4_m_rdata_511_480      <=  i_axi4_m_rdata[511:480]     ;
            r_i_axi4_m_rlast              <=  i_axi4_m_rlast              ;
    end
end

ila_ddr_test u_ila_ddr_test 
(

    .clk                    (i_clk                  ),
    .probe0                 (r_new_frame                 ),
    .probe1                 (r_new_chirp                 ),
    .probe2                 (r_chirp_cnt                 ),
    .probe3                 (r_chirp_ddr_wr_done         ),
    .probe4                 (r_chirp_rd_done             ),
    .probe5                 (r_buf_out_cnt               ),
    .probe6                 (r_buf_out_vld               ),
    .probe7                 (r_buf_out_data_31_0         ),
    .probe8                 (r_buf_out_data_511_480      ),
    .probe9                 (r_test_err                  ),
    .probe10                (r_ram_rd_en                 ),
    .probe11                (r_ram_rd_data_31_0          ),
    .probe12                (r_axi_wr_ready              ),
    .probe13                (r_buf_in_vld                ),
    .probe14                (r_buf_in_data_31_0          ),
    .probe15                (r_buf_in_req                ),
    .probe16                (r_wr_burst_cnt_rd           ),
    .probe17                (r_wr_ram_rd_cnt             ),
    .probe18                (r_wr_shift_cnt              ),
    .probe19                (r_chirp_rd_done             ),
    .probe20                (r_buf_out_req               ),
    .probe21                (r_i_axi4_m_awready          ),
    .probe22                (r_o_axi4_m_awvalid          ),
    .probe23                (r_o_axi4_m_awaddr           ),
    .probe24                (r_o_axi4_m_awlen            ),
    .probe25                (r_i_axi4_m_wready           ),
    .probe26                (r_o_axi4_m_wvalid           ),
    .probe27                (r_o_axi4_m_wdata_31_0           ),
    .probe28                (r_o_axi4_m_wdata_511_480        ),
    .probe29                (r_o_axi4_m_wstrb_0             ),
    .probe30                (r_o_axi4_m_wlast            ),
    .probe31                (r_i_axi4_m_arready          ),
    .probe32                (r_o_axi4_m_arvalid          ),
    .probe33                (r_o_axi4_m_araddr           ),
    .probe34                (r_o_axi4_m_arlen            ),
    .probe35                (r_o_axi4_m_rready           ),
    .probe36                (r_i_axi4_m_rvalid           ),
    .probe37                (r_i_axi4_m_rdata_31_0       ),
    .probe38                (r_i_axi4_m_rdata_511_480       ),
    .probe39                (r_i_axi4_m_rlast            )

);


assign  o_test_err = r_test_err     ;


`endif




endmodule 
