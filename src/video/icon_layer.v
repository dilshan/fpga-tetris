/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

// Music and sound effect icons. 
// The pictures are 24x24 bits, drawn at double size (48x48 pixels).

module icon_layer (
    input  wire        clk,
    input  wire [9:0]  x,
    input  wire [9:0]  y,
    input  wire [1:0]  mute,
    output reg         icon_on,
    output reg  [23:0] icon_rgb
);

    localparam [9:0] ICON_Y  = 10'd392,   // top of both icons
                     MUSIC_X = 10'd40,
                     SFX_X   = 10'd120,
                     SIZE    = 10'd48;

    function [23:0] note_row;
        input [4:0] n;
        case (n)
            5'd3 :   note_row = 24'b000000000000000001111000;
            5'd4 :   note_row = 24'b000000000000111111111000;
            5'd5 :   note_row = 24'b000000001111111111111000;
            5'd6 :   note_row = 24'b000000001111111111111000;
            5'd7 :   note_row = 24'b000000001111111110011000;
            5'd8 :   note_row = 24'b000000001111000000011000;
            5'd9 :   note_row = 24'b000000001100000000011000;
            5'd10:   note_row = 24'b000000001100000000011000;
            5'd11:   note_row = 24'b000000001100000000011000;
            5'd12:   note_row = 24'b000000001100000000011000;
            5'd13:   note_row = 24'b000000001100000000011000;
            5'd14:   note_row = 24'b000000001100000111111000;
            5'd15:   note_row = 24'b000000001100001111111000;
            5'd16:   note_row = 24'b000011111100001111111000;
            5'd17:   note_row = 24'b000111111100001111111000;
            5'd18:   note_row = 24'b000111111100000111110000;
            5'd19:   note_row = 24'b000111111100000000000000;
            5'd20:   note_row = 24'b000011111000000000000000;
            default: note_row = 24'd0;
        endcase
    endfunction

    function [23:0] speaker_row;
        input [4:0] n;
        case (n)
            5'd3 :   speaker_row = 24'b000000000001000000000000;
            5'd4 :   speaker_row = 24'b000000000011000000000000;
            5'd5 :   speaker_row = 24'b000000000111000001100000;
            5'd6 :   speaker_row = 24'b000000001111000000110000;
            5'd7 :   speaker_row = 24'b000000011111000000111000;
            5'd8 :   speaker_row = 24'b001111111111000100011000;
            5'd9 :   speaker_row = 24'b001111111111000110011000;
            5'd10:   speaker_row = 24'b001111111111000110001100;
            5'd11:   speaker_row = 24'b001111111111000110001100;
            5'd12:   speaker_row = 24'b001111111111000110001100;
            5'd13:   speaker_row = 24'b001111111111000110001100;
            5'd14:   speaker_row = 24'b001111111111000110011000;
            5'd15:   speaker_row = 24'b001111111111000100011000;
            5'd16:   speaker_row = 24'b000000011111000000111000;
            5'd17:   speaker_row = 24'b000000001111000000110000;
            5'd18:   speaker_row = 24'b000000000111000001100000;
            5'd19:   speaker_row = 24'b000000000011000000000000;
            5'd20:   speaker_row = 24'b000000000001000000000000;
            default: speaker_row = 24'd0;
        endcase
    endfunction

    function [23:0] stop_row;
        input [4:0] n;
        case (n)
            5'd0 :   stop_row = 24'b000000000111111000000000;
            5'd1 :   stop_row = 24'b000000111111111111000000;
            5'd2 :   stop_row = 24'b000001110000000011100000;
            5'd3 :   stop_row = 24'b000011000000000000110000;
            5'd4 :   stop_row = 24'b000111000000000000011000;
            5'd5 :   stop_row = 24'b001111100000000000001100;
            5'd6 :   stop_row = 24'b011001110000000000000110;
            5'd7 :   stop_row = 24'b011000111000000000000110;
            5'd8 :   stop_row = 24'b010000011100000000000010;
            5'd9 :   stop_row = 24'b110000001110000000000011;
            5'd10:   stop_row = 24'b110000000111000000000011;
            5'd11:   stop_row = 24'b110000000011100000000011;
            5'd12:   stop_row = 24'b110000000001110000000011;
            5'd13:   stop_row = 24'b110000000000111000000011;
            5'd14:   stop_row = 24'b110000000000011100000011;
            5'd15:   stop_row = 24'b010000000000001110000010;
            5'd16:   stop_row = 24'b011000000000000111000110;
            5'd17:   stop_row = 24'b011000000000000011100110;
            5'd18:   stop_row = 24'b001100000000000001111100;
            5'd19:   stop_row = 24'b000110000000000000111000;
            5'd20:   stop_row = 24'b000011000000000000110000;
            5'd21:   stop_row = 24'b000001110000000011100000;
            5'd22:   stop_row = 24'b000000111111111111000000;
            5'd23:   stop_row = 24'b000000000111111000000000;
            default: stop_row = 24'd0;
        endcase
    endfunction

    wire in_y = (y >= ICON_Y)  && (y < ICON_Y + SIZE);
    wire in_music = in_y && (x >= MUSIC_X) && (x < MUSIC_X + SIZE);
    wire in_sfx = in_y && (x >= SFX_X)   && (x < SFX_X + SIZE);

    wire [9:0] dx = x - (in_music ? MUSIC_X : SFX_X);
    wire [9:0] dy = y - ICON_Y;
    wire [4:0] col = 5'd23 - dx[5:1]; 
    wire [4:0] row = dy[5:1];

    wire [23:0] art_bits = in_music ? note_row(row) : speaker_row(row);
    wire [23:0] stop_bits = stop_row(row);

    wire muted = in_music ? mute[0] : mute[1];
    wire art_dot = art_bits[col];
    wire stop_dot = muted && stop_bits[col];

    always @(posedge clk) begin
        icon_on <= (in_music || in_sfx) && (art_dot || stop_dot);

        if (stop_dot)
            icon_rgb <= 24'hF02020;
        else if (muted)
            icon_rgb <= 24'h8888A0;
        else
            icon_rgb <= in_music ? 24'h00E0E0 : 24'hF0E000;
    end

endmodule
