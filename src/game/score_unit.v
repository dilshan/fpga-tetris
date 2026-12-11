/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module score_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        clear,       // New game.
    input  wire        soft_step,   // +1 point.
    input  wire        award,       // Lines completed.
    input  wire [2:0]  num_lines,   // 1..4, valid with 'award'.
    output reg  [23:0] score_bcd,   // 000000..999999
    output reg  [11:0] lines_bcd,   // 000..999
    output wire [7:0]  level_bcd,   // 00..99
    output wire [3:0]  level        // 0..15
);

    // Decimal addition of two 6-digit numbers.
    function [23:0] bcd_add;
        input [23:0] a;
        input [23:0] b;
        integer i;
        reg [4:0] d;
        reg       carry;
        begin
            carry = 1'b0;
            for (i = 0; i < 6; i = i + 1) begin
                d = {1'b0, a[i*4 +: 4]} + {1'b0, b[i*4 +: 4]} + {4'd0, carry};
                carry = (d > 5'd9);
                if (carry)
                    d = d - 5'd10;
                bcd_add[i*4 +: 4] = d[3:0];
            end
            if (carry)
                bcd_add = 24'h999999;
        end
    endfunction

    reg [23:0] base;
    reg [4:0]  adds_left;
    reg [2:0]  lines_left;

    wire [23:0] lines_next = bcd_add({12'd0, lines_bcd}, 24'h000001);

    always @(posedge clk) begin
        if (!rst_n || clear) begin
            score_bcd  <= 24'd0;
            lines_bcd  <= 12'd0;
            base       <= 24'd0;
            adds_left  <= 5'd0;
            lines_left <= 3'd0;
        end else if (award) begin
            case (num_lines)
                3'd1: base <= 24'h000040;
                3'd2: base <= 24'h000100;
                3'd3: base <= 24'h000300;
                default: base <= 24'h001200;
            endcase
            adds_left  <= {1'b0, level} + 5'd1;
            lines_left <= num_lines;
        end else if (adds_left != 5'd0) begin
            score_bcd <= bcd_add(score_bcd, base);
            adds_left <= adds_left - 5'd1;
        end else if (lines_left != 3'd0) begin
            if (lines_bcd != 12'h999)
                lines_bcd <= lines_next[11:0];
            lines_left <= lines_left - 3'd1;
        end else if (soft_step) begin
            score_bcd <= bcd_add(score_bcd, 24'h000001);
        end
    end

    assign level_bcd = lines_bcd[11:4];       // Lines / 10.

    wire [7:0] level_bin = level_bcd[7:4] * 4'd10 + {4'd0, level_bcd[3:0]};
    assign level = (level_bin > 8'd15) ? 4'd15 : level_bin[3:0];

endmodule