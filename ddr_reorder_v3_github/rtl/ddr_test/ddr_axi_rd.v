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
module ddr_axi_rd#(
    parameter BURST_LEN = 256,
    parameter BURST_NUM = 6
)(


    input                   i_axi_clk               ,
    input                   i_axi_rst               ,     
 
    input                   i_new_frame             ,  
    input                   i_new_chirp             ,

    input[31:0]             i_frame_addr            ,

    output                  o_rd_done               ,
//----------- to axi master --------------------------------//

    input                   i_buf_out_vld           ,
    input [511:0]           i_buf_out_data          ,
    output                  o_buf_out_req           ,
    output[31:0]            o_buf_out_start_addr    

);



reg[10:0]   burst_cnt_wr   ;  

reg         chirp_wr_done     ;

reg         cb_rd_flag     ;
reg[3:0]    chirp_wr_done_dly ;
reg         chirp_wr_done_4clk;
reg[1:0]    chirp_wr_done_sysclk ;


reg[11:0]   ram_wr_cnt     ;   


reg[31:0]   axi_addr        ;   //axi addr
reg         burst_req   ; // req for a new burst of buf out , >1clk


reg[1:0]    ram_rd_en_dly   ;
reg[1:0]    rd_pingpong_dly ;

wire        rd_ready        ;




always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        ram_wr_cnt     <=  12'd1536   ;
    end 
    else if(i_new_chirp) begin
        ram_wr_cnt     <=  12'h0   ;
    end
    else if(i_buf_out_vld)begin
        ram_wr_cnt     <=  ram_wr_cnt +1'b1    ;
    end
    else begin
    end
end
        



always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        chirp_wr_done <= 1'b1;
    end 
    else if (i_new_chirp) begin
        chirp_wr_done <= 1'b0;
    end
    else if (burst_cnt_wr >= BURST_NUM) begin
        chirp_wr_done <= 1'b1;
    end
    else begin
    end
end

assign o_rd_done = chirp_wr_done ;



always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        burst_cnt_wr    <= BURST_NUM ;
    end 
    else if(i_new_chirp)begin
        burst_cnt_wr    <= 0 ;
    end
    else if(i_buf_out_vld && ram_wr_cnt[7:0]==(BURST_LEN-1)) begin //end of burst //BURST LEN
        burst_cnt_wr    <= burst_cnt_wr +1'b1    ;
    end
    else begin
    end
end



always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        burst_req <= 1'b0 ;
    end 
    else if (i_new_chirp) begin
        burst_req <= 1'b0 ; 
    end
    else if(i_buf_out_vld && ram_wr_cnt[7:0]==(BURST_LEN-1))begin
        burst_req <= 1'b0 ; 
    end
    else if(burst_cnt_wr < BURST_NUM && ram_wr_cnt[7:0]==0 ) begin //BURST LEN
    //else if(~harq_NDI && burst_cnt_wr < i_burst_num && ram_wr_cnt[5:0]==0 ) begin //BURST LEN
        burst_req <= 1'b1 ;
    end
    else begin
    end
end



always @(posedge i_axi_clk) begin 
    if(i_axi_rst) begin
        axi_addr <= 32'h0;
    end 
    else if(i_new_frame ) begin
        axi_addr <= i_frame_addr ;
    end
    else if(i_buf_out_vld && ram_wr_cnt[7:0]==(BURST_LEN-1)) begin

        axi_addr <= axi_addr + 64*BURST_LEN; //byte
    end
    else begin        
    end
end



assign o_buf_out_req        =  burst_req    ;
assign o_buf_out_start_addr =  axi_addr     ;

 





endmodule 
