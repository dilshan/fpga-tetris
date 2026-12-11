/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module debounce #(
    parameter CNT_BITS = 17
) (
    input  wire clk,
    input  wire rst_n,
    input  wire key_n,          // Raw pin, 0 = pressed.
    output reg  pressed         // Clean, 1 = pressed.
);

    reg [1:0]          sync;
    reg [CNT_BITS-1:0] count;

    always @(posedge clk) begin
        if (!rst_n) begin
            sync    <= 2'b00;
            count   <= {CNT_BITS{1'b0}};
            pressed <= 1'b0;
        end else begin
            sync <= {sync[0], ~key_n};

            if (sync[1] == pressed) begin
                count <= {CNT_BITS{1'b0}};
            end else begin
                count <= count + 1'b1;
                if (&count)
                    pressed <= sync[1];
            end
        end
    end

endmodule