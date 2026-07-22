//--------------------------------------------------------------------------------
// Copyright is reserved by Genvict
// Author     : ouzh

// ------------------------------------------------------------------------------
`timescale 1ps / 1ps

module clocking_top
(
    input               i_clk_50M_in            ,
    input               i_clk_125M_p            ,
    input               i_clk_125M_n            ,

    output              o_clk_375M_freerun       ,
    output              o_clk_50M_freerun       ,
    output              o_clk_100M_freerun      ,       // 100M  
    output              o_clk_35M_freerun       ,
    output              o_clk_15M_freerun       ,

    output              o_clk_250M              ,
    output              o_sys_rst

            //250M for FFT
);


reg[10:0]           pll_50M_rst_cnt     ;
reg                 pll_50M_rst         ;
wire                clk_100M_lock       ;

wire                clk_250M_lock   ;
reg[19:0]           sys_rst_cnt     ;
reg                 sys_rst         ;



always @(posedge i_clk_50M_in)
begin 
    if(&pll_50M_rst_cnt)
        pll_50M_rst_cnt <= pll_50M_rst_cnt;
    else 
        pll_50M_rst_cnt <= pll_50M_rst_cnt + 11'd1;    
end 

always @(posedge i_clk_50M_in)
begin 
    pll_50M_rst <= ~(&pll_50M_rst_cnt) ;
end 


clk_wiz_50M_in u_clk_wiz_50M_in 
(
    .reset          (pll_50M_rst            ),
    .clk_in1        (i_clk_50M_in           ),
    .clk_out1       (o_clk_100M_freerun     ),
    .clk_out2       (o_clk_50M_freerun      ),
    .clk_out3       (o_clk_375M_freerun     ),
    .clk_out4       (o_clk_35M_freerun      ),
    .clk_out5       (o_clk_15M_freerun      ),
    .locked         (clk_100M_lock          )
);




IBUFDS i_clk_125M_ibufds (
  .I  (i_clk_125M_p     ),
  .IB (i_clk_125M_n     ),
  .O  (s_clk_125M       )
);


clk_wiz_125M_in u_clk_wiz_125M_in 
(
    .reset          (pll_50M_rst            ),
    .clk_in1        (s_clk_125M             ),
    .clk_out1       (o_clk_250M             ),
    .locked         (clk_250M_lock          )
);


// ila_clk_250 u_ila_clk_250
// (
//     .clk                    (o_clk_250M              ),
//     .probe0                 (pll_50M_rst             ),
//     .probe1                 (clk_250M_lock           )   
// );



// always @(posedge o_clk_250M)
// begin 
//     if(&sys_rst_cnt)
//         sys_rst_cnt <= sys_rst_cnt;
//     else if(clk_250M_lock)
//         sys_rst_cnt <= sys_rst_cnt + 1'd1;
//     else 
//         sys_rst_cnt <= 20'd0;
// end 

// always @(posedge o_clk_250M)
// begin 
//     sys_rst <= ~(&sys_rst_cnt);
// end 


always @(posedge o_clk_100M_freerun)
begin 
    if(&sys_rst_cnt)
        sys_rst_cnt <= sys_rst_cnt;
    else if(clk_100M_lock)
        sys_rst_cnt <= sys_rst_cnt + 1'd1;
    else 
        sys_rst_cnt <= 20'd0;
end 

always @(posedge o_clk_100M_freerun)
begin 
    sys_rst <= ~(&sys_rst_cnt);
end 

assign  o_sys_rst   = sys_rst   ;

endmodule 	
