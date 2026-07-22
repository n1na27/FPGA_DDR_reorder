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
module rst_ctrl(

    input                   i_clk                   ,   
    input                   i_rst_async             ,     

    output                  o_rst_sync

);


reg                 rst_sync_r0    ;
reg                 rst_sync_r1    ;

always @(posedge i_clk or posedge i_rst_async) begin 
    if(i_rst_async) begin
        rst_sync_r0     <=  1'b1 ;
        rst_sync_r1     <=  1'b1 ;
    end else begin
        rst_sync_r0     <=  1'b0 ;
        rst_sync_r1     <=  rst_sync_r0 ;
    end
end

assign  o_rst_sync = rst_sync_r1 ;


endmodule 

