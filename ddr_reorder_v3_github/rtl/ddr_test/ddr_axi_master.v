`timescale 1ps / 1ps
//--------------------------------------------------------------------------------
// Copyright is reserved by 
// Author     : ouzh
// Date       : 
// Description: 
//             1)  
//             2)  
//             3)  



//---------------------------------------------------------------------------------
module ddr_axi_master#(
    parameter BURST_LEN = 256
)(
    input            			i_axi_clk         		,
    input            			i_axi_rst         		,

//===============================

//------ axi rd------//
	output                   	o_buf_out_vld           ,
    output [511:0]            	o_buf_out_data          ,
    input                   	i_buf_out_req           ,
    input[31:0]             	i_buf_out_start_addr    , 

//------ axi wr------//
    input                   	i_buf_in_vld            ,
    input[511:0]             	i_buf_in_data           ,
    input                   	i_buf_in_req            ,
    input[31:0]             	i_buf_in_start_addr     , 

    // output[8:0]                 o_axi_wr_cnt            ,
    output                      o_axi_wr_ready          ,

//================ AXI4 master ==================
    input           i_axi4_m_awready       , // write address channel
    output          o_axi4_m_awvalid       , // write address channel
    output  [3:0]   o_axi4_m_awid          , // write address channel
    output  [31:0]  o_axi4_m_awaddr        , // write address channel
    output  [7:0]   o_axi4_m_awlen         , // write address channel
    output  [2:0]   o_axi4_m_awsize        , // write address channel
    output  [1:0]   o_axi4_m_awburst       , // write address channel
    output          o_axi4_m_awlock        , // write address channel
    output  [3:0]   o_axi4_m_awcache       , // write address channel
    output  [2:0]   o_axi4_m_awport        , // write address channel

    input           i_axi4_m_wready        , // write data channel
    output          o_axi4_m_wvalid        , // write data channel
    output  [511:0] o_axi4_m_wdata         , // write data channel    
    output  [63:0]  o_axi4_m_wstrb         , // write data channel
    output          o_axi4_m_wlast         , // write data channel

    output          o_axi4_m_bready        , // response channel
    input           i_axi4_m_bvalid        , // response channel
    input  [3:0]    i_axi4_m_bid           , // response channel    
    input  [1:0]    i_axi4_m_bresp         , // response channel

    input           i_axi4_m_arready       , // read addrss channel
    output          o_axi4_m_arvalid       , // read addrss channel
    output [3:0]    o_axi4_m_arid          , // read addrss channel
    output [31:0]   o_axi4_m_araddr        , // read addrss channel
    output [7:0]    o_axi4_m_arlen         , // read addrss channel
    output [2:0]    o_axi4_m_arsize        , // read addrss channel
    output [1:0]    o_axi4_m_arburst       , // read addrss channel
    output          o_axi4_m_arlock        , // read addrss channel
    output [3:0]    o_axi4_m_arcache       , // read addrss channel
    output [2:0]    o_axi4_m_arport        , // read addrss channel  

    output          o_axi4_m_rready        , // read data channel
    input           i_axi4_m_rvalid        , // read data channel
    input  [3:0]    i_axi4_m_rid           , // read data channel   
    input  [511:0]  i_axi4_m_rdata         , // read data channel    
    input  [1:0]    i_axi4_m_rresp         , // read data channel
    input           i_axi4_m_rlast         , // read data channel    

    output          o_write_error
);


reg             buf_out_req     ;
reg             axi4_m_arvalid  ;

reg             axi4_m_awvalid  ;
reg             axi4_burst_vld  ;
reg             buf_in_req      ;
reg[8:0]        axi_wr_cnt      ; 



//------ axi rd ---------//


always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        buf_out_req  <=  1'b0    ;
    end 
    else begin
        buf_out_req  <=  i_buf_out_req    ;
    end
end

always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        axi4_m_arvalid  <=  1'b0    ;
    end 
    else if(axi4_m_arvalid & i_axi4_m_arready)begin
        axi4_m_arvalid  <=  1'b0    ;
    end
    else if (~buf_out_req & i_buf_out_req & ~axi4_m_arvalid) begin
        axi4_m_arvalid  <=  1'b1    ;
    end    
    else begin
    end
end


assign o_axi4_m_arvalid     = axi4_m_arvalid        ;  
assign o_axi4_m_arid        = 4'h0                  ;
assign o_axi4_m_araddr      = i_buf_out_start_addr  ;
assign o_axi4_m_arlen       = BURST_LEN-1           ;
assign o_axi4_m_arsize      = 3'b011                ;
assign o_axi4_m_arburst     = 2'b01                 ;
assign o_axi4_m_arlock      = 1'b0                  ;
assign o_axi4_m_arcache     = 4'b0                  ;
assign o_axi4_m_arport      = 3'b010                ;
assign o_axi4_m_rready      = 1'b1                  ;

assign o_buf_out_vld        = i_axi4_m_rvalid       ;
assign o_buf_out_data       = i_axi4_m_rdata        ;



//------ axi wr ---------//


always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        buf_in_req  <=  1'b0    ;
    end 
    else begin
        buf_in_req  <=  i_buf_in_req    ;
    end
end

always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        axi4_m_awvalid  <=  1'b0    ;
    end 
    else if(axi4_m_awvalid & i_axi4_m_awready)begin
        axi4_m_awvalid  <=  1'b0    ;
    end
    else if (axi4_burst_vld & ~axi4_m_awvalid )begin//& i_axi4_m_awready) begin
        axi4_m_awvalid  <=  1'b1    ;
    end    
    else begin
    end
end

always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        axi4_burst_vld  <=  1'b0    ;
    end 
    else if(axi4_m_awvalid & i_axi4_m_awready)begin
        axi4_burst_vld  <=  1'b0    ;
    end
    else if (~buf_in_req & i_buf_in_req & ~axi4_burst_vld ) begin
        axi4_burst_vld  <=  1'b1    ;
    end    
    else begin
    end
end


always @(posedge i_axi_clk or posedge i_axi_rst) begin 
    if(i_axi_rst) begin
        axi_wr_cnt  <=  BURST_LEN;
    end 
    else if (axi4_m_awvalid & i_axi4_m_awready) begin
        axi_wr_cnt  <=  9'h0    ;
    end    
    else if (i_buf_in_vld && i_axi4_m_wready && axi_wr_cnt < BURST_LEN) begin
        axi_wr_cnt  <=  axi_wr_cnt +1'b1    ;
    end
    else begin
    end
end

assign o_axi_wr_ready  = i_axi4_m_wready && (axi_wr_cnt < BURST_LEN) ;
// assign o_axi_wr_cnt = axi_wr_cnt ;

assign o_axi4_m_awvalid     = axi4_m_awvalid             ;
assign o_axi4_m_awid        = 4'h1                       ; 
assign o_axi4_m_awaddr      = i_buf_in_start_addr        ; 
assign o_axi4_m_awlen       = BURST_LEN -1                ;  
assign o_axi4_m_awsize      = 3'b011                     ; 
assign o_axi4_m_awburst     = 2'b01                      ;
assign o_axi4_m_awlock      = 1'b0                       ;
assign o_axi4_m_awcache     = 4'b0                       ;
assign o_axi4_m_awport      = 3'b010                     ;

assign o_axi4_m_wvalid      = i_buf_in_vld && (axi_wr_cnt < BURST_LEN)             ;
assign o_axi4_m_wdata       = i_buf_in_data              ;
assign o_axi4_m_wstrb       = 64'hffff_ffff_ffff_ffff    ;
assign o_axi4_m_wlast       = axi_wr_cnt ==  BURST_LEN-1 ;


//=============  bresp channel =====================
assign   o_axi4_m_bready    = 1'b1   ;

reg     r_write_error  ;

always @(posedge i_axi_clk or posedge i_axi_rst)begin
    if(i_axi_rst)begin
        r_write_error <= 1'b0  ;
    end
    else if(i_axi4_m_bvalid)begin
        if((~i_axi4_m_bresp[1])&(i_axi4_m_bid==4'h1))begin
            r_write_error <= 1'b0  ;    
        end
        else begin
            r_write_error <= 1'b1  ;  
        end
    end
    else begin
        r_write_error <= 1'b0  ;
    end
end


assign   o_write_error = r_write_error  ;

 
endmodule 

