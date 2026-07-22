`timescale 1ns / 1ps
module ddr_reorder_ctrl (
    input  wire        clk, rst_n, i_start,
    input  wire [2:0]  i_t_start,
    input  wire [15:0] i_s_start, i_s_num, burst_cnt,
    input  wire [16:0] i_burst_num,
    input  wire        ar_req_sent, rlast_received, aw_req_sent, wlast_sent, bresp_received,
    input  wire        t_last, d_group_last, s_last, wr_sub_last,
    output reg  [3:0]  o_state,
    output wire        o_state_idle, o_state_rd_req, o_state_rd_data,
                       o_state_wr_req, o_state_wr_data, o_state_wr_resp, o_state_done,
    output reg         o_ctrl_rd_burst_done,
    output reg         o_cnt_en_t, o_cnt_en_d_group, o_cnt_en_s,
                       o_cnt_en_wr_sub, o_cnt_en_wr_burst,
                       o_cnt_clr_beat, o_cnt_clr_t, o_cnt_clr_wr_sub
);
    localparam IDLE=0, RD_DDR_REQ=1, RD_DDR_DATA=2, FLUSH=8, WR_DDR_REQ=3,
               WR_DDR_DATA=4, WR_DDR_RESP=5, DONE_S=6, WR_NEXT_REQ=7;

    wire all_bursts_done = (burst_cnt >= i_burst_num - 17'd1);  // 17'd1: i_burst_num is 17-bit (max 131071)

    always @(posedge clk or negedge rst_n)
        if (!rst_n) o_state <= IDLE;
        else case (o_state)
            IDLE: if (i_start) o_state <= RD_DDR_REQ;
            RD_DDR_REQ: if (ar_req_sent) o_state <= RD_DDR_DATA;
            RD_DDR_DATA: if (rlast_received) o_state <= t_last ? FLUSH : RD_DDR_REQ;
            FLUSH: o_state <= WR_DDR_REQ;
            WR_DDR_REQ: if (aw_req_sent) o_state <= WR_DDR_DATA;
            WR_DDR_DATA: if (wlast_sent) o_state <= wr_sub_last ? WR_DDR_RESP : WR_NEXT_REQ;
            WR_NEXT_REQ: o_state <= WR_DDR_REQ;
            WR_DDR_RESP: if (bresp_received) o_state <= (all_bursts_done || (d_group_last && s_last)) ? DONE_S : RD_DDR_REQ;
            DONE_S: o_state <= IDLE;
            default: o_state <= IDLE;
        endcase

    assign o_state_idle    = (o_state == IDLE);
    assign o_state_rd_req  = (o_state == RD_DDR_REQ);
    assign o_state_rd_data = (o_state == RD_DDR_DATA);
    assign o_state_wr_req  = (o_state == WR_DDR_REQ);
    assign o_state_wr_data = (o_state == WR_DDR_DATA);
    assign o_state_wr_resp = (o_state == WR_DDR_RESP);
    assign o_state_done    = (o_state == DONE_S);

    always @(*) begin
        o_ctrl_rd_burst_done = 0;
        o_cnt_en_t = 0; o_cnt_en_d_group = 0; o_cnt_en_s = 0;
        o_cnt_en_wr_sub = 0; o_cnt_en_wr_burst = 0;
        o_cnt_clr_beat = 0; o_cnt_clr_t = 0; o_cnt_clr_wr_sub = 0;
        case (o_state)
            RD_DDR_REQ: if (ar_req_sent) o_cnt_clr_beat = 1;
            RD_DDR_DATA: if (rlast_received) begin
                o_ctrl_rd_burst_done = 1;
                o_cnt_en_t = 1;
                if (t_last) o_cnt_clr_beat = 1;
            end
            WR_DDR_REQ: if (aw_req_sent) o_cnt_clr_beat = 1;
            WR_DDR_DATA: if (wlast_sent) begin
                o_cnt_en_wr_sub = 1;
                o_cnt_en_wr_burst = 1;
                if (!wr_sub_last) o_cnt_clr_beat = 1;
            end
            WR_DDR_RESP: if (bresp_received) begin
                if (!all_bursts_done) begin
                    if (d_group_last) begin
                        if (!s_last) begin
                            o_cnt_en_s = 1;
                            o_cnt_en_d_group = 1;
                            o_cnt_clr_t = 1;
                            o_cnt_clr_wr_sub = 1;
                        end
                    end else begin
                        o_cnt_en_d_group = 1;
                        o_cnt_clr_t = 1;
                        o_cnt_clr_wr_sub = 1;
                    end
                end
            end
            WR_NEXT_REQ: begin end
            DONE_S: begin end
        endcase
    end
endmodule