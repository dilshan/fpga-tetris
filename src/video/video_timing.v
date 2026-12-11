/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

// |<----------- 800 clocks per line ------------>|
// |  640 visible  | 16 front | 96 sync | 48 back | x 525 lines (480 visible)

module video_timing (
    input  wire       clk,          // pixel clock
    input  wire       rst_n,
    output reg  [9:0] x,            // 0..799
    output reg  [9:0] y,            // 0..524
    output wire       hsync,
    output wire       vsync,
    output wire       de,           // 1 inside the visible area
    output wire       frame_tick
);

    localparam H_VISIBLE = 640, H_FRONT = 16, H_SYNC = 96, H_TOTAL = 800;
    localparam V_VISIBLE = 480, V_FRONT = 10, V_SYNC = 2,  V_TOTAL = 525;

    // y advances only when x wraps.
    always @(posedge clk) begin
        if (!rst_n) begin
            x <= 10'd0;
            y <= 10'd0;
        end else if (x == H_TOTAL - 1) begin
            x <= 10'd0;
            y <= (y == V_TOTAL - 1) ? 10'd0 : y + 10'd1;
        end else begin
            x <= x + 10'd1;
        end
    end

    assign hsync = ~((x >= H_VISIBLE + H_FRONT) && (x <  H_VISIBLE + H_FRONT + H_SYNC));
    assign vsync = ~((y >= V_VISIBLE + V_FRONT) && (y <  V_VISIBLE + V_FRONT + V_SYNC));
    assign de    = (x < H_VISIBLE) && (y < V_VISIBLE);
    assign frame_tick = (x == 10'd0) && (y == V_VISIBLE);

endmodule