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
module ddr_axi_wr#(
    parameter BURST_LEN = 256 ,
    parameter BURST_NUM = 6
)(

    input                   i_axi_clk               ,
    input                   i_axi_rst               ,     

    input                   i_new_frame             ,  
    input                   i_new_chirp             ,

    input[31:0]             i_frame_addr            ,

    output                  o_ram_rd_en             ,
    input[511:0]            i_ram_rd_data           , //delay o_ram_rd_en 2clk

    output                  o_chirp_ddr_wr_done     ,

//----------- to axi master --------------------------------//

    input                   i_axi4_m_wready         ,

    output                  o_buf_in_vld            ,
    output[511:0]           o_buf_in_data           ,
    output                  o_buf_in_req            ,
    output[31:0]            o_buf_in_start_addr     ,


//--------debug

    output[10:0]            o_burst_cnt_rd          ,
    output[11:0]            o_ram_rd_cnt            ,
    output[1:0]             o_shift_cnt              


);



reg[10:0]     burst_cnt_wr   ;  
reg[10:0]     burst_cnt_wr_dly0   ;  
reg[10:0]     burst_cnt_wr_dly1   ;  
reg[10:0]     burst_cnt_rd   ;  

reg           chirp_rd_done     ;



reg[11:0]     ram_rd_cnt      ;   
reg[11:0]     ram_rd_cnt_dly0 ; 
reg[11:0]     ram_rd_cnt_dly1 ; 

reg[31:0]     axi_addr        ;   //axi addr
reg           burst_req       ; // req for a new burst of buf out , >1clk
reg           burst_req_dly   ;


wire          ram_rd_en       ;
reg[1:0]      ram_rd_en_dly   ;

reg[1:0]      chirp_ddr_wr_done    ;


wire              shift_reg_req ;
reg[512*3-1:0]    shift_reg     ;
reg[1:0]          shift_cnt     ;
wire              shift_out     ;
wire              shift_vld     ;



always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        chirp_rd_done <= 1'b1;
    end 
    else if (i_new_chirp) begin
        chirp_rd_done <= 1'b0;
    end
    else if (burst_cnt_rd >= BURST_NUM) begin
        chirp_rd_done <= 1'b1;
    end
    else begin
    end
end

always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        burst_req <= 1'b0 ;
    end 
    else if(ram_rd_en && ram_rd_cnt[7:0]==(BURST_LEN-1))begin
        burst_req <= 1'b0 ; 
    end
    else if( ~chirp_rd_done && ram_rd_cnt_dly1[7:0]==0 && shift_cnt==2'h0) begin
        burst_req <= 1'b1 ;
    end
    else begin
    end
end

always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        burst_cnt_rd    <= 11'd12 ;
    end 
    else if(i_new_chirp)begin
        burst_cnt_rd    <= 0 ;
    end
    else if(ram_rd_en && ram_rd_cnt[7:0]==(BURST_LEN-1)) begin //end of burst
        burst_cnt_rd    <= burst_cnt_rd +1'b1    ;
    end
    else begin
    end
end


always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        ram_rd_cnt     <=  12'd1536   ;
    end 
    else if(i_new_chirp) begin
        ram_rd_cnt     <=  12'h0   ;
    end
    else if(ram_rd_en) begin
        ram_rd_cnt     <=  ram_rd_cnt +1'b1 ;
    end
    else begin
    end
end

always @(posedge i_axi_clk) begin 
  if(i_axi_rst) begin
      ram_rd_cnt_dly0  <=  12'h0   ;
      ram_rd_cnt_dly1  <=  12'h0   ;
  end else begin
      ram_rd_cnt_dly0  <=  ram_rd_cnt        ;
      ram_rd_cnt_dly1  <=  ram_rd_cnt_dly0   ;
  end
end


always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        axi_addr <= 32'h0;
    end 
    else if(i_new_frame ) begin
        axi_addr <= i_frame_addr ;
    end
    else if(ram_rd_en && ram_rd_cnt[7:0]==(BURST_LEN-1))begin
        axi_addr <= axi_addr + 64*BURST_LEN; //byte
    end
    else begin        
    end
end



always @(posedge i_axi_clk) begin 
  if(i_axi_rst) begin
    burst_req_dly <= 0 ;
  end else begin
    burst_req_dly <= burst_req ;
  end
end

assign ram_rd_en = shift_reg_req && ((~burst_req_dly&burst_req) || ram_rd_cnt[7:0]>0) ; 

always @(posedge i_axi_clk) begin 
  if(i_axi_rst) begin
    ram_rd_en_dly <= 2'h0;
  end else begin
    ram_rd_en_dly <= {ram_rd_en_dly[0],ram_rd_en};
  end
end


wire[1:0]   shift_wr_cnt ;
wire[1:0]   shift_rd_cnt ;

assign    shift_wr_cnt = {1'b0,ram_rd_en_dly[0]}+{1'b0,ram_rd_en_dly[1]} ;
assign    shift_rd_cnt = {1'b0,shift_out} ;

assign    shift_vld     = shift_cnt >0 ;
assign    shift_out     = i_axi4_m_wready & shift_cnt >0 ;
assign    shift_reg_req =  shift_wr_cnt< shift_rd_cnt       ? shift_cnt <= 2'd3 :
                           shift_wr_cnt==shift_rd_cnt       ? shift_cnt <= 2'd2 :
                          (shift_wr_cnt-shift_rd_cnt)==2'd1 ? shift_cnt <= 2'd1 :
                          (shift_wr_cnt-shift_rd_cnt)==2'd2 ? shift_cnt == 2'd0 : 1'b0 ;

always @(posedge i_axi_clk) begin 
  if(i_axi_rst) begin
      shift_reg <= 0 ;
      shift_cnt <= 0 ;
  end 
  else if (i_new_chirp) begin
      shift_reg <= 0 ;
      shift_cnt <= 0 ;
  end
  else if (ram_rd_en_dly[1] & (~shift_out)) begin
      shift_cnt <= shift_cnt +1'b1 ;
      case (shift_cnt)
          2'd0  :  shift_reg <= {1024'h0,i_ram_rd_data[511:0]} ;
          2'd1  :  shift_reg <= {512'h0 ,i_ram_rd_data[511:0],shift_reg[511:0]} ;
          2'd2  :  shift_reg <= {i_ram_rd_data[511:0],shift_reg[1023:0]} ;
        default :  ;
      endcase
  end
  else if (ram_rd_en_dly[1] & shift_out) begin
      shift_cnt <= shift_cnt  ;
      case (shift_cnt)
      //  2'd0  :  shift_reg <= 
          2'd1  :  shift_reg <= {1024'h0,i_ram_rd_data[511:0]} ;
          2'd2  :  shift_reg <= {512'h0 ,i_ram_rd_data[511:0],shift_reg[1023:512]} ; 
          2'd3  :  shift_reg <= {i_ram_rd_data[511:0],shift_reg[1535:512]} ; 
        default :  ;
      endcase
  end
  else if (~ram_rd_en_dly[1] & shift_out) begin
      shift_cnt <= shift_cnt>0 ? shift_cnt-1 : shift_cnt   ;
      case (shift_cnt)
      //  2'd0  :  shift_reg <= 
          2'd1  :  shift_reg <= 1536'h0 ;
          2'd2  :  shift_reg <= {1024'h0,shift_reg[1023:512]} ; 
          2'd3  :  shift_reg <= {512'h0,shift_reg[1535:512]} ; 
        default :  ;
      endcase
  end 
  else begin
  end
end

assign  o_ram_rd_en         = ram_rd_en         ;

assign  o_buf_in_vld        = shift_vld         ;
assign  o_buf_in_data       = shift_reg[511:0]  ;
assign  o_buf_in_req        = burst_req         ;
assign  o_buf_in_start_addr = axi_addr          ;

assign  o_chirp_ddr_wr_done = chirp_rd_done     ;



//ila debug
assign  o_burst_cnt_rd  =  burst_cnt_rd   ;
assign  o_ram_rd_cnt    =  ram_rd_cnt     ;
assign  o_shift_cnt     =  shift_cnt      ;


endmodule 
