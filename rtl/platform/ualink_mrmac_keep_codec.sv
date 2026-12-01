`timescale 1ns/1ps
// Pure port mapping for the selected 384b NON-SEGMENTED debug profile.
module ualink_mrmac_keep_codec(
    input wire [47:0] tx_keep,
    output wire [65:0] tx_keep_user,
    input wire [65:0] rx_keep_user,
    input wire rx_last,
    output wire [47:0] rx_keep,
    output wire rx_error
);
    wire [5:0] errors;
    for(genvar j=0;j<6;j=j+1)begin:word_map
        assign tx_keep_user[j*11+:11]={3'b000,tx_keep[j*8+:8]};
        assign rx_keep[j*8+:8]=rx_keep_user[j*11+:8];
        assign errors[j]=(|rx_keep_user[j*11+9+:2]) || (rx_last && rx_keep_user[j*11+8]);
    end
    assign rx_error=|errors;
endmodule
