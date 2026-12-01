`timescale 1ns/1ps
// C12: opaque 384b debug frames, not a UALink bearer or board wrapper.
module ualink_mrmac_debug_datapath #(
    parameter integer SLOT_COUNT=16
)(
    input wire arst,app_clk,mac_tx_clk,mac_rx_clk,
    input wire app_tx_valid,app_tx_last,
    output wire app_tx_ready,
    input wire [383:0] app_tx_data,
    input wire [47:0] app_tx_keep,
    output wire app_rx_valid,app_rx_last,
    input wire app_rx_ready,
    output wire [383:0] app_rx_data,
    output wire [47:0] app_rx_keep,
    output wire mac_tx_valid,mac_tx_last,
    input wire mac_tx_ready,
    output wire [383:0] mac_tx_data,
    output wire [65:0] mac_tx_keep_user,
    input wire mac_rx_valid,mac_rx_last,
    input wire [383:0] mac_rx_data,
    input wire [65:0] mac_rx_keep_user,
    // All statuses are LOCAL to the indicated domain, not a coherent snapshot.
    output wire tx_app_active,tx_mac_active,rx_mac_active,rx_app_active,
    output wire tx_app_fault,tx_mac_fault,rx_mac_fault,rx_app_fault,
    output wire [31:0] tx_published,tx_dropped,tx_bad,tx_delivered,
    output wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_delivered
);
    wire [47:0] tx_keep,rx_keep;
    wire rx_error,rx_stage_rst;
    reg rx_valid_r,rx_last_r;
    reg [383:0] rx_data_r;
    reg [65:0] rx_user_r;
    xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1))
        rx_boundary_reset(.src_arst(arst),.dest_clk(mac_rx_clk),.dest_arst(rx_stage_rst));
    // MRMAC RX has no ready. Capture every beat; only validity needs resetting.
    always @(posedge mac_rx_clk or posedge rx_stage_rst)
        if(rx_stage_rst)rx_valid_r<=0;else rx_valid_r<=mac_rx_valid;
    always @(posedge mac_rx_clk)begin
        rx_data_r<=mac_rx_data;rx_user_r<=mac_rx_keep_user;rx_last_r<=mac_rx_last;
    end
    ualink_mrmac_keep_codec metadata(.tx_keep(tx_keep),.tx_keep_user(mac_tx_keep_user),
        .rx_keep_user(rx_user_r),.rx_last(rx_last_r),.rx_keep(rx_keep),.rx_error(rx_error));
    ualink_frame_cdc #(.SLOT_COUNT(SLOT_COUNT),.DROP_WHEN_FULL(0)) tx_frames(
        .arst(arst),.wr_clk(app_clk),.rd_clk(mac_tx_clk),
        .s_valid(app_tx_valid),.s_ready(app_tx_ready),.s_data(app_tx_data),
        .s_keep(app_tx_keep),.s_last(app_tx_last),.s_error(1'b0),
        .m_valid(mac_tx_valid),.m_ready(mac_tx_ready),.m_data(mac_tx_data),
        .m_keep(tx_keep),.m_last(mac_tx_last),
        .wr_active(tx_app_active),.rd_active(tx_mac_active),.wr_fault(tx_app_fault),.rd_fault(tx_mac_fault),
        .wr_published(tx_published),.wr_dropped(tx_dropped),.wr_drop_bad(tx_bad),
        .wr_drop_no_slot(),.wr_drop_resync(),.rd_delivered(tx_delivered),.wr_busy_slots());
    ualink_frame_cdc #(.SLOT_COUNT(SLOT_COUNT),.DROP_WHEN_FULL(1)) rx_frames(
        .arst(arst),.wr_clk(mac_rx_clk),.rd_clk(app_clk),
        .s_valid(rx_valid_r),.s_ready(),.s_data(rx_data_r),
        .s_keep(rx_keep),.s_last(rx_last_r),.s_error(rx_error),
        .m_valid(app_rx_valid),.m_ready(app_rx_ready),.m_data(app_rx_data),
        .m_keep(app_rx_keep),.m_last(app_rx_last),
        .wr_active(rx_mac_active),.rd_active(rx_app_active),.wr_fault(rx_mac_fault),.rd_fault(rx_app_fault),
        .wr_published(rx_published),.wr_dropped(rx_dropped),.wr_drop_bad(rx_bad),
        .wr_drop_no_slot(rx_no_slot),.wr_drop_resync(rx_resync),.rd_delivered(rx_delivered),.wr_busy_slots());
endmodule
