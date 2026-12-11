/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module random_gen (
    input  wire       clk,
    input  wire       rst_n,
    output wire [2:0] piece  // 1..7
);

    reg [15:0] lfsr;

    always @(posedge clk) begin
        if (!rst_n)
            lfsr <= 16'hACE1;
        else
            lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
    end

    wire [10:0] scaled = {lfsr[7:0], 3'b000} - {3'b000, lfsr[7:0]}; 

    assign piece = scaled[10:8] + 3'd1;

endmodule