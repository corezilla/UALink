`timescale 1ns/1ps
// Tool/OOC smoke core only. No package pins, board clocks, CIPS or PDI binding.
module ma_x3_smoke #(
    parameter logic [31:0] BUILD_ID = 32'h55414c30
) (
    input  logic clk,
    input  logic rst,
    output wire [31:0] build_id,
    output logic [31:0] heartbeat,
    output logic done,
    output logic failed,
    output logic [4:0] first_bad_address
);
    localparam logic [1:0] WRITE = 0, READ_WAIT = 1, READ_CHECK = 2, FINISH = 3;
    logic [1:0] state;
    logic [4:0] address;
    logic [31:0] mem [0:31];
    logic [31:0] read_data;
    assign build_id = BUILD_ID;

    function automatic logic [31:0] pattern(input logic [4:0] a);
        pattern = 32'ha55a0000 ^ {22'b0, a, a};
    endfunction

    // Synchronous read. Memory contents need not be reset: WRITE covers all words.
    always_ff @(posedge clk) begin
        read_data <= mem[address];
        if (rst) begin
            state <= WRITE;
            address <= 0;
            heartbeat <= 0;
            done <= 0;
            failed <= 0;
            first_bad_address <= 0;
        end else begin
            heartbeat <= heartbeat + 1;
            case (state)
                WRITE: begin
                    mem[address] <= pattern(address);
                    if (address == 31) begin
                        address <= 0;
                        state <= READ_WAIT;
                    end else address <= address + 1;
                end
                READ_WAIT: state <= READ_CHECK;
                READ_CHECK: begin
                    if (read_data != pattern(address)) begin
                        failed <= 1;
                        if (!failed) first_bad_address <= address;
                    end
                    if (address == 31) begin
                        state <= FINISH;
                        done <= 1;
                    end else begin
                        address <= address + 1;
                        state <= READ_WAIT;
                    end
                end
                FINISH: begin end
                default: begin failed <= 1; done <= 1; state <= FINISH; end
            endcase
        end
    end
endmodule
