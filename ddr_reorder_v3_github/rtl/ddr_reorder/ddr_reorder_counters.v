`timescale 1ns / 1ps
module ddr_reorder_counters (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        i_start,
    input  wire [2:0]  i_t_start,
    input  wire [15:0] i_s_start,
    input  wire [15:0] i_s_num,
    input  wire [16:0] i_burst_num,
    input  wire        cnt_en_beat,
    input  wire        cnt_en_t,
    input  wire        cnt_en_d_group,
    input  wire        cnt_en_s,
    input  wire        cnt_en_wr_sub,
    input  wire        cnt_en_wr_burst,
    input  wire        cnt_en_burst,
    input  wire        cnt_clr_beat,
    input  wire        cnt_clr_t,
    input  wire        cnt_clr_wr_sub,
    input  wire        pp_switch_en,
    output reg  [15:0] o_burst_cnt,
    output reg  [5:0]  o_beat_cnt,
    output reg  [2:0]  o_t_cnt,
    output reg  [15:0] o_s_cnt,
    output reg  [2:0]  o_d_group_cnt,
    output reg  [2:0]  o_wr_sub_burst,
    output reg  [15:0] o_wr_burst_cnt,
    output wire        o_t_last,
    output wire        o_d_group_last,
    output wire        o_s_last,
    output wire        o_wr_sub_last
);
    parameter T_NUM = 8, D_GROUP_NUM = 8, BURST_LEN = 64;

    assign o_t_last       = (o_t_cnt == T_NUM - 1);
    assign o_d_group_last = (o_d_group_cnt == D_GROUP_NUM - 1);
    assign o_wr_sub_last  = (o_wr_sub_burst == D_GROUP_NUM - 1);

    reg [15:0] s_target;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) s_target <= 0;
        else if (i_start) s_target <= i_s_start + i_s_num;
    assign o_s_last = (o_s_cnt == s_target - 1);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_beat_cnt <= 0;
        else if (i_start || cnt_clr_beat) o_beat_cnt <= 0;
        else if (cnt_en_beat) o_beat_cnt <= (o_beat_cnt < BURST_LEN-1) ? o_beat_cnt + 1 : 0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_t_cnt <= 0;
        else if (i_start) o_t_cnt <= i_t_start;
        else if (cnt_clr_t) o_t_cnt <= 0;
        else if (cnt_en_t) o_t_cnt <= (o_t_cnt < T_NUM-1) ? o_t_cnt + 1 : 0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_burst_cnt <= 0;
        else if (i_start) o_burst_cnt <= 0;
        else if (cnt_en_burst) o_burst_cnt <= o_burst_cnt + 1;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_d_group_cnt <= 0;
        else if (i_start) o_d_group_cnt <= 0;
        else if (cnt_en_d_group) o_d_group_cnt <= (o_d_group_cnt < D_GROUP_NUM-1) ? o_d_group_cnt + 1 : 0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_s_cnt <= 0;
        else if (i_start) o_s_cnt <= i_s_start;
        else if (cnt_en_s) o_s_cnt <= o_s_cnt + 1;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_wr_sub_burst <= 0;
        else if (i_start || cnt_clr_wr_sub) o_wr_sub_burst <= 0;
        else if (cnt_en_wr_sub) o_wr_sub_burst <= (o_wr_sub_burst < D_GROUP_NUM-1) ? o_wr_sub_burst + 1 : 0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_wr_burst_cnt <= 0;
        else if (i_start) o_wr_burst_cnt <= 0;
        else if (cnt_en_wr_burst) o_wr_burst_cnt <= o_wr_burst_cnt + 1;
endmodule