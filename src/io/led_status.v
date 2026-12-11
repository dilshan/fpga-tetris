/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module led_status (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       frame_tick,    // 60 Hz
    input  wire       game_playing,
    input  wire       game_over,
    input  wire       line_clear,
    output reg  [3:0] led_n
);

    reg [5:0] frames;
    reg [4:0] clear_timer;

    always @(posedge clk) begin
        if (!rst_n) begin
            frames      <= 6'd0;
            clear_timer <= 5'd0;
            led_n       <= 4'b1111;
        end else begin
            if (frame_tick)
                frames <= frames + 6'd1;

            if (line_clear)
                clear_timer <= 5'd30;
            else if (frame_tick && clear_timer != 5'd0)
                clear_timer <= clear_timer - 5'd1;

            led_n[0] <= ~frames[5];
            led_n[1] <= ~game_playing;
            led_n[2] <= ~(clear_timer != 5'd0);
            led_n[3] <= ~(game_over && frames[3]);
        end
    end

endmodule