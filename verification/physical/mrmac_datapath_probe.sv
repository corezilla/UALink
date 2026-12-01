`timescale 1ns/1ps
// Timing fixture only. Input capture does not preserve stream handshakes.
module mrmac_datapath_probe(
    input wire arst,app_clk,mac_tx_clk,mac_rx_clk,
    input wire [383:0] tx_data,rx_data,
    input wire [47:0] tx_keep,
    input wire [65:0] rx_user,
    input wire tx_valid,tx_last,rx_valid,rx_last,tx_ready,rx_ready,
    output reg [383:0] observed_tx_data,observed_rx_data,
    output reg [65:0] observed_tx_user,
    output reg [47:0] observed_rx_keep,
    output reg [2:0] observed_tx_control,observed_rx_control,
    output reg [131:0] app_status,
    output reg [33:0] tx_status,
    output reg [161:0] rx_status
);
    reg [383:0] app_tx_data,mac_rx_data;
    reg [47:0] app_tx_keep;
    reg [65:0] mac_rx_keep_user;
    reg app_tx_valid,app_tx_last,app_rx_ready,mac_tx_ready,mac_rx_valid,mac_rx_last;
    wire app_tx_ready,app_rx_valid,app_rx_last,mac_tx_valid,mac_tx_last;
    wire [383:0] app_rx_data,mac_tx_data;
    wire [47:0] app_rx_keep;
    wire [65:0] mac_tx_keep_user;
    wire tx_app_active,tx_mac_active,rx_mac_active,rx_app_active;
    wire tx_app_fault,tx_mac_fault,rx_mac_fault,rx_app_fault;
    wire [31:0] tx_published,tx_dropped,tx_bad,tx_delivered;
    wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_delivered;
    ualink_mrmac_debug_datapath #(.SLOT_COUNT(16)) dut(.*);
    always @(posedge app_clk)begin
        app_tx_data<=tx_data;app_tx_keep<=tx_keep;app_tx_valid<=tx_valid;app_tx_last<=tx_last;app_rx_ready<=rx_ready;
        observed_rx_data<=app_rx_data;observed_rx_keep<=app_rx_keep;
        observed_rx_control<={app_tx_ready,app_rx_valid,app_rx_last};
        app_status<={tx_published,tx_dropped,tx_bad,rx_delivered,tx_app_active,tx_app_fault,rx_app_active,rx_app_fault};
    end
    always @(posedge mac_tx_clk)begin
        mac_tx_ready<=tx_ready;observed_tx_data<=mac_tx_data;observed_tx_user<=mac_tx_keep_user;
        observed_tx_control<={1'b0,mac_tx_valid,mac_tx_last};tx_status<={tx_delivered,tx_mac_active,tx_mac_fault};
    end
    always @(posedge mac_rx_clk)begin
        mac_rx_data<=rx_data;mac_rx_keep_user<=rx_user;mac_rx_valid<=rx_valid;mac_rx_last<=rx_last;
        rx_status<={rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_mac_active,rx_mac_fault};
    end
endmodule
