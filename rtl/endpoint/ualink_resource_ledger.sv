// Engineering receive-pool accounting only; no wire credit/VC encoding.
// Reset is permitted only at initialization or after coordinated isolation.
module ualink_resource_ledger #(
    parameter integer CAPACITY = 128,
    localparam integer COUNT_W = (CAPACITY <= 1) ? 1 : $clog2(CAPACITY + 1)
) (
    input  wire                   clk,
    input  wire                   rst,  // synchronous, active high, local domain
    input  wire                   event_valid,
    output wire                   event_ready,
    input  wire [COUNT_W-1:0]     grant_new,
    input  wire [COUNT_W-1:0]     reserve_local,
    input  wire [COUNT_W-1:0]     arrival,
    input  wire [COUNT_W-1:0]     commit_local,
    input  wire [COUNT_W-1:0]     cancel_local,
    input  wire [COUNT_W-1:0]     release_occupied,
    output reg  [COUNT_W-1:0]     free_unpromised,
    output reg  [COUNT_W-1:0]     granted_unspent,
    output reg  [COUNT_W-1:0]     local_reserved,
    output reg  [COUNT_W-1:0]     occupied,
    output reg                    applied,
    output reg                    fault
);
    wire [COUNT_W:0] grant_and_reserve =
        {1'b0, grant_new} + {1'b0, reserve_local};
    wire [COUNT_W:0] commit_and_cancel =
        {1'b0, commit_local} + {1'b0, cancel_local};
    wire legal = (grant_and_reserve <= {1'b0, free_unpromised}) &&
                 (arrival <= granted_unspent) &&
                 (commit_and_cancel <= {1'b0, local_reserved}) &&
                 (release_occupied <= occupied);
    assign event_ready = !rst && !fault && legal;

    always @(posedge clk) begin
        if (rst) begin
            free_unpromised <= COUNT_W'(CAPACITY);
            granted_unspent <= 0;
            local_reserved <= 0;
            occupied <= 0;
            applied <= 0;
            fault <= 0;
        end else begin
            applied <= 0;
            if (event_valid && !fault) begin
                if (!legal) begin
                    // Reject the complete event bundle; retain all reservations.
                    fault <= 1;
                end else begin
                    free_unpromised <= free_unpromised - grant_new - reserve_local
                                        + release_occupied + cancel_local;
                    granted_unspent <= granted_unspent + grant_new - arrival;
                    local_reserved <= local_reserved + reserve_local - commit_local - cancel_local;
                    occupied <= occupied + arrival + commit_local - release_occupied;
                    applied <= 1;
                end
            end
        end
    end

    // synthesis translate_off
    initial begin
        if (CAPACITY < 1 || CAPACITY > 1073741823)
            $fatal(1, "CAPACITY must be in [1,2^30-1]");
    end
    always @(posedge clk) begin
        if (!rst && (integer'(free_unpromised) + integer'(granted_unspent) +
                     integer'(local_reserved) + integer'(occupied) != CAPACITY))
            $fatal(1, "resource ledger conservation failed");
    end
    // synthesis translate_on
endmodule
