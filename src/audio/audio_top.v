/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module audio_top #(
    parameter MUSIC_ENABLE = 1  // 0 = sound effects only.
) (
    input  wire clk,
    input  wire rst_n,
    input  wire frame_tick,

    input  wire music_play,
    input  wire new_game,
    input  wire ev_move,
    input  wire ev_rotate,
    input  wire ev_lock,
    input  wire ev_line,
    input  wire ev_tetris,
    input  wire ev_over,

    input  wire mute_music,
    input  wire mute_sfx,

    output wire dac_bck,
    output wire dac_ws,
    output wire dac_din,
    output reg  amp_en
);

    wire        sample_tick;
    wire signed [15:0] music, effects;
    wire signed [15:0] music_out = mute_music ? 16'sd0 : music;
    wire signed [15:0] sfx_out   = mute_sfx   ? 16'sd0 : effects;

    music_player u_music (
        .clk         (clk),
        .rst_n       (rst_n),
        .sample_tick (sample_tick),
        .frame_tick  (frame_tick),
        .play        (music_play && (MUSIC_ENABLE != 0)),
        .restart     (new_game),
        .sample      (music)
    );

    sound_fx u_fx (
        .clk         (clk),
        .rst_n       (rst_n),
        .sample_tick (sample_tick),
        .frame_tick  (frame_tick),
        .stop        (new_game),
        .ev_move     (ev_move),
        .ev_rotate   (ev_rotate),
        .ev_lock     (ev_lock),
        .ev_line     (ev_line),
        .ev_tetris   (ev_tetris),
        .ev_over     (ev_over),
        .sample      (effects)
    );

    pt8211_tx u_dac (
        .clk         (clk),
        .rst_n       (rst_n),
        .sample      (music_out + sfx_out),
        .sample_tick (sample_tick),
        .dac_bck     (dac_bck),
        .dac_ws      (dac_ws),
        .dac_din     (dac_din)
    );

    always @(posedge clk)
        amp_en <= rst_n;

endmodule