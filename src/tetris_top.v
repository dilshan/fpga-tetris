/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module tetris_top #(
    parameter MUSIC_ENABLE = 1        // 0 = sound effects without music.
) (
    input  wire       clk_27m,        // On-board oscillator.
    input  wire [4:0] key_n,          // Push buttons, 0 = pressed.
    input  wire [6:0] pad_n,          // external keypad, 0 = pressed
    output wire [3:0] led_n,          // LEDs, 0 = lit

    output wire       tmds_clk_p,     // HDMI differential pairs.
    output wire       tmds_clk_n,
    output wire [2:0] tmds_d_p,
    output wire [2:0] tmds_d_n,

    output wire       dac_bck,        // PT8211 audio DAC.
    output wire       dac_ws,
    output wire       dac_din,
    output wire       amp_en
);

    // Clocks and reset.
    wire clk_pixel;
    wire clk_serial;
    wire rst_n;

    clock_gen u_clock (
        .clk_27m    (clk_27m),
        .clk_pixel  (clk_pixel),
        .clk_serial (clk_serial),
        .rst_n      (rst_n)
    );

    // Video timing.
    wire [9:0] x;
    wire [9:0] y;
    wire       hsync, vsync, de;
    wire       frame_tick;            // One pulse per frame, in vertical blank.

    video_timing u_timing (
        .clk        (clk_pixel),
        .rst_n      (rst_n),
        .x          (x),
        .y          (y),
        .hsync      (hsync),
        .vsync      (vsync),
        .de         (de),
        .frame_tick (frame_tick)
    );

    wire       move_left, move_right, rotate, new_game;
    wire       soft_drop;
    wire [4:0] key_held;

    wire [4:0] keys_n = key_n & pad_n[4:0];

    wire [1:0] mute;

    mute_ctrl u_mute (
        .clk   (clk_pixel),
        .rst_n (rst_n),
        .key_n (pad_n[6:5]),
        .mute  (mute)
    );

    button_ctrl u_buttons (
        .clk        (clk_pixel),
        .rst_n      (rst_n),
        .frame_tick (frame_tick),
        .key_n      (keys_n),
        .move_left  (move_left),
        .move_right (move_right),
        .rotate     (rotate),
        .soft_drop  (soft_drop),
        .new_game   (new_game),
        .key_held   (key_held)
    );

    // Game.
    wire [4:0]  board_row;
    wire [29:0] board_cells;
    wire [2:0]  piece_type, next_type;
    wire [15:0] piece_mask, next_mask;
    wire [4:0]  piece_x, piece_y;
    wire        piece_visible;
    wire [19:0] flash_rows;
    wire        flash_on;
    wire        game_title, game_playing, game_over;
    wire        line_clear;
    wire        ev_move, ev_rotate, ev_lock, ev_line, ev_tetris, ev_over;

    wire [23:0] score_bcd;
    wire [11:0] lines_bcd;
    wire [7:0]  level_bcd;

    game_core u_game (
        .clk           (clk_pixel),
        .rst_n         (rst_n),
        .frame_tick    (frame_tick),
        .move_left     (move_left),
        .move_right    (move_right),
        .rotate        (rotate),
        .soft_drop     (soft_drop),
        .new_game      (new_game),
        .rd_row        (board_row),
        .rd_cells      (board_cells),
        .piece_type    (piece_type),
        .piece_mask    (piece_mask),
        .piece_x       (piece_x),
        .piece_y       (piece_y),
        .piece_visible (piece_visible),
        .next_type     (next_type),
        .next_mask     (next_mask),
        .flash_rows    (flash_rows),
        .flash_on      (flash_on),
        .game_title    (game_title),
        .game_playing  (game_playing),
        .game_over     (game_over),
        .line_clear    (line_clear),
        .ev_move       (ev_move),
        .ev_rotate     (ev_rotate),
        .ev_lock       (ev_lock),
        .ev_line       (ev_line),
        .ev_tetris     (ev_tetris),
        .ev_over       (ev_over),
        .score_bcd     (score_bcd),
        .lines_bcd     (lines_bcd),
        .level_bcd     (level_bcd)
    );

    // Picture
    wire [7:0] red, green, blue;
    wire       hsync_out, vsync_out, de_out;

    renderer u_renderer (
        .clk           (clk_pixel),
        .x             (x),
        .y             (y),
        .hsync_in      (hsync),
        .vsync_in      (vsync),
        .de_in         (de),
        .board_row     (board_row),
        .board_cells   (board_cells),
        .piece_type    (piece_type),
        .piece_mask    (piece_mask),
        .piece_x       (piece_x),
        .piece_y       (piece_y),
        .piece_visible (piece_visible),
        .next_type     (next_type),
        .next_mask     (next_mask),
        .flash_rows    (flash_rows),
        .flash_on      (flash_on),
        .game_title    (game_title),
        .game_over     (game_over),
        .score_bcd     (score_bcd),
        .lines_bcd     (lines_bcd),
        .level_bcd     (level_bcd),
        .mute          (mute),
        .red           (red),
        .green         (green),
        .blue          (blue),
        .hsync_out     (hsync_out),
        .vsync_out     (vsync_out),
        .de_out        (de_out)
    );

    // HDMI (DVI) output.
    hdmi_tx u_hdmi (
        .clk_pixel  (clk_pixel),
        .clk_serial (clk_serial),
        .rst_n      (rst_n),
        .red        (red),
        .green      (green),
        .blue       (blue),
        .hsync      (hsync_out),
        .vsync      (vsync_out),
        .de         (de_out),
        .tmds_clk_p (tmds_clk_p),
        .tmds_clk_n (tmds_clk_n),
        .tmds_d_p   (tmds_d_p),
        .tmds_d_n   (tmds_d_n)
    );

    // Audio.
     audio_top #(.MUSIC_ENABLE (MUSIC_ENABLE)) u_audio (
        .clk        (clk_pixel),
        .rst_n      (rst_n),
        .frame_tick (frame_tick),
        .music_play (game_playing),
        .new_game   (new_game),
        .ev_move    (ev_move),
        .ev_rotate  (ev_rotate),
        .ev_lock    (ev_lock),
        .ev_line    (ev_line),
        .ev_tetris  (ev_tetris),
        .ev_over    (ev_over),
        .mute_music (mute[0]),
        .mute_sfx   (mute[1]),
        .dac_bck    (dac_bck),
        .dac_ws     (dac_ws),
        .dac_din    (dac_din),
        .amp_en     (amp_en)
    );

    // Onboard LED.
    led_status u_leds (
        .clk          (clk_pixel),
        .rst_n        (rst_n),
        .frame_tick   (frame_tick),
        .game_playing (game_playing),
        .game_over    (game_over),
        .line_clear   (line_clear),
        .led_n        (led_n)
    );

endmodule