/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module collision (
    input  wire [199:0] occupied,   // bit [row*10 + col]
    input  wire [15:0]  mask,       // Piece shape (Refer tetromino_rom.v).
    input  wire [4:0]   x,          // Signed, -3..9.
    input  wire [4:0]   y,          // 0..20
    output reg          hit
);

    wire [9:0] rows [0:19];

    genvar r;
    generate
        for (r = 0; r < 20; r = r + 1) begin : g_row
            assign rows[r] = occupied[r*10 +: 10];
        end
    endgenerate

    wire [3:0] shift = x[3:0] + 4'd3;

    integer      j;
    reg  [4:0]   row;
    reg  [15:0]  wide;
    reg  [15:0]  window;
    reg  [3:0]   bits;

    always @* begin
        hit = 1'b0;
        for (j = 0; j < 4; j = j + 1) begin
            row    = y + j[4:0];
            wide   = (row < 5'd20) ? {3'b111, rows[row], 3'b111} : 16'hFFFF;
            window = wide >> shift;

            bits = {mask[12 - 4*j], mask[13 - 4*j], mask[14 - 4*j], mask[15 - 4*j]};

            if ((window[3:0] & bits) != 4'd0)
                hit = 1'b1;
        end
    end

endmodule