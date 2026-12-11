/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

// Implement based on https://glenwing.github.io/docs/DVI-1.0.pdf (page 29).
// Figure 3-5 symbol mapping:
// D[7:0]                   -> data
// C1, C0                   -> ctrl
// DE                       ->  de
// N1{ } (number of ones)   -> count_ones()
// q_m                      -> q_m
// cnt (running disparity)  ->  disparity
// N1{q_m} - N0{q_m}        ->  diff
// q_out                    -> symbol

module tmds_encoder (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] data,
    input  wire [1:0] ctrl,        // {c1, c0}
    input  wire       de,
    output reg  [9:0] symbol
);

    function [3:0] count_ones;
        input [7:0] v;
        integer i;
        begin
            count_ones = 4'd0;
            for (i = 0; i < 8; i = i + 1)
                count_ones = count_ones + v[i];
        end
    endfunction

    // Minimise transitions.
    wire [3:0] ones_in  = count_ones(data);
    wire       use_xnor = (ones_in > 4'd4) || (ones_in == 4'd4 && !data[0]);

    wire [8:0] q_m;
    assign q_m[0] = data[0];
    genvar i;

    generate
        for (i = 1; i < 8; i = i + 1) begin : chain
            assign q_m[i] = use_xnor ? ~(q_m[i-1] ^ data[i]) :  (q_m[i-1] ^ data[i]);
        end
    endgenerate

    assign q_m[8] = ~use_xnor;

    // DC balance.
    wire        [3:0] ones_qm = count_ones(q_m[7:0]);
    wire signed [4:0] diff    = $signed({ones_qm, 1'b0}) - 5'sd8;
    reg  signed [4:0] disparity;

    wire balanced = (disparity == 5'sd0) || (diff == 5'sd0);
    wire invert   = balanced ? ~q_m[8] : (disparity[4] == diff[4]);   // same sign

    always @(posedge clk) begin
        if (!rst_n) begin
            symbol    <= 10'b1101010100;
            disparity <= 5'sd0;
        end else if (!de) begin
            disparity <= 5'sd0;
            case (ctrl)
                2'b00:   symbol <= 10'b1101010100;
                2'b01:   symbol <= 10'b0010101011;
                2'b10:   symbol <= 10'b0101010100;
                default: symbol <= 10'b1010101011;
            endcase
        end else begin
            symbol <= {invert, q_m[8], invert ? ~q_m[7:0] : q_m[7:0]};

            if (balanced)
                disparity <= q_m[8] ? disparity + diff : disparity - diff;
            else if (invert)
                disparity <= disparity + (q_m[8] ? 5'sd2 : 5'sd0) - diff;
            else
                disparity <= disparity - (q_m[8] ? 5'sd0 : 5'sd2) + diff;
        end
    end

endmodule