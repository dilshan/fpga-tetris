/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module mute_ctrl #(
    parameter DEBOUNCE_BITS = 17
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] key_n,
    output reg  [1:0] mute
);

    wire [1:0] held;
    reg  [1:0] held_prev;

    genvar i;
    generate
        for (i = 0; i < 2; i = i + 1) begin : g_key
            debounce #(.CNT_BITS (DEBOUNCE_BITS)) u_debounce (
                .clk     (clk),
                .rst_n   (rst_n),
                .key_n   (key_n[i]),
                .pressed (held[i])
            );
        end
    endgenerate

    always @(posedge clk) begin
        if (!rst_n) begin
            held_prev <= 2'b00;
            mute      <= 2'b00;
        end else begin
            held_prev <= held;
            mute      <= mute ^ (held & ~held_prev);
        end
    end

endmodule