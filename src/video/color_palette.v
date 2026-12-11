/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module color_palette (
    input  wire [2:0]  index,
    output reg  [23:0] rgb          // Red, Green, Blue.
);

    always @* begin
        case (index)
            3'd1:    rgb = 24'h00E0E0;   // I : Cyan
            3'd2:    rgb = 24'hF0E000;   // O : Yellow
            3'd3:    rgb = 24'hB040F0;   // T : Purple
            3'd4:    rgb = 24'h20D040;   // S : Green
            3'd5:    rgb = 24'hF02020;   // Z : Red
            3'd6:    rgb = 24'h2060F0;   // J : Blue
            3'd7:    rgb = 24'hF09000;   // L : Orange
            default: rgb = 24'hC0C0C0;   // Grey
        endcase
    end

endmodule