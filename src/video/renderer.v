/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module renderer (
    input  wire        clk,
    input  wire [9:0]  x,
    input  wire [9:0]  y,
    input  wire        hsync_in,
    input  wire        vsync_in,
    input  wire        de_in,

    // Game state.
    output wire [4:0]  board_row,       // Row of the board to read.
    input  wire [29:0] board_cells,     // 10 cells x 3 bits, column 0 in LSBs.
    input  wire [2:0]  piece_type,
    input  wire [15:0] piece_mask,
    input  wire [4:0]  piece_x,         // Signed.
    input  wire [4:0]  piece_y,
    input  wire        piece_visible,
    input  wire [2:0]  next_type,
    input  wire [15:0] next_mask,
    input  wire [19:0] flash_rows,
    input  wire        flash_on,

    input  wire        game_title,
    input  wire        game_over,
    input  wire [23:0] score_bcd,
    input  wire [11:0] lines_bcd,
    input  wire [7:0]  level_bcd,
    input  wire [1:0]  mute,

    // Picture.
    output reg  [7:0]  red,
    output reg  [7:0]  green,
    output reg  [7:0]  blue,
    output reg         hsync_out,
    output reg         vsync_out,
    output reg         de_out
);

    localparam BOARD_X = 220;
    localparam BOARD_Y = 40;
    localparam CELL    = 20;
    localparam BORDER  = 4;

    reg [4:0] sub_x, sub_y; 
    reg [4:0] grid_col, grid_row;    // Cell number.
    reg       grid_x_on, grid_y_on;

    always @(posedge clk) begin
        if (x == BOARD_X - 1) begin
            sub_x     <= 5'd0;
            grid_col  <= 5'd0;
            grid_x_on <= 1'b1;
        end else if (x == 10'd799) begin
            grid_x_on <= 1'b0;
        end else if (sub_x == CELL - 1) begin
            sub_x    <= 5'd0;
            grid_col <= grid_col + 5'd1;
        end else begin
            sub_x <= sub_x + 5'd1;
        end

        // Advance once per line.
        if (x == 10'd799) begin          
            if (y == BOARD_Y - 1) begin
                sub_y     <= 5'd0;
                grid_row  <= 5'd0;
                grid_y_on <= 1'b1;
            end else if (y == 10'd524) begin
                grid_y_on <= 1'b0;
            end else if (sub_y == CELL - 1) begin
                sub_y    <= 5'd0;
                grid_row <= grid_row + 5'd1;
            end else begin
                sub_y <= sub_y + 5'd1;
            end
        end
    end

    wire grid_on    = grid_x_on && grid_y_on;
    wire in_board   = grid_on && (grid_col < 5'd10) && (grid_row < 5'd20);
    wire in_preview = grid_on && (grid_col >= 5'd12) && (grid_col < 5'd16) && (grid_row >= 5'd16) && (grid_row < 5'd20);

    wire in_frame = (x >= BOARD_X - BORDER) && (x < BOARD_X + 10*CELL + BORDER) && (y >= BOARD_Y - BORDER) && (y < BOARD_Y + 20*CELL + BORDER);

    // Which color is in this cell?
    assign board_row = (grid_row < 5'd20) ? grid_row : 5'd0;

    wire [2:0] settled = board_cells[grid_col[3:0] * 3 +: 3];

    // Is the cell covered by the falling piece?
    wire signed [5:0] dx = $signed({1'b0, grid_col}) - $signed({piece_x[4], piece_x});
    wire signed [5:0] dy = $signed({1'b0, grid_row}) - $signed({1'b0, piece_y});
    wire in_piece_box = (dx >= 0) && (dx < 4) && (dy >= 0) && (dy < 4);
    wire on_piece     = piece_visible && in_piece_box && piece_mask[4'd15 - {dy[1:0], dx[1:0]}];

    // Same test for the preview box.
    wire [4:0] pv_col = grid_col - 5'd12;
    wire [4:0] pv_row = grid_row - 5'd16;
    wire on_next = !game_title && next_mask[4'd15 - {pv_row[1:0], pv_col[1:0]}];

    wire [2:0] cell_color = in_preview ? (on_next  ? next_type  : 3'd0) : (on_piece ? piece_type : settled);

    // Text.
    wire [7:0] ch;
    wire [2:0] ch_color;
    wire       in_msg_box;

    text_layer u_text (
        .col        (x[9:4]),
        .row        (y[8:4]),
        .game_title (game_title),
        .game_over  (game_over),
        .score_bcd  (score_bcd),
        .lines_bcd  (lines_bcd),
        .level_bcd  (level_bcd),
        .ch         (ch),
        .ch_color   (ch_color),
        .in_msg_box (in_msg_box)
    );

    // Registers.
    reg [7:0] s1_ch;
    reg [2:0] s1_ch_color;
    reg [2:0] s1_font_x, s1_font_y;
    reg [4:0] s1_sub_x, s1_sub_y;
    reg [2:0] s1_cell_color;
    reg       s1_in_board, s1_in_preview, s1_in_frame, s1_in_box, s1_flash;
    reg       s1_hsync, s1_vsync, s1_de;

    always @(posedge clk) begin
        s1_sub_x      <= sub_x;
        s1_sub_y      <= sub_y;
        s1_cell_color <= cell_color;
        s1_in_board   <= in_board;
        s1_in_preview <= in_preview;
        s1_in_frame   <= in_frame;
        s1_flash      <= flash_on && flash_rows[board_row];
        s1_hsync      <= hsync_in;
        s1_vsync      <= vsync_in;
        s1_de         <= de_in;
        s1_ch         <= ch;
        s1_ch_color   <= ch_color;
        s1_font_x     <= x[3:1];       // Characters are drawn at 2x size.
        s1_font_y     <= y[3:1];
        s1_in_box     <= in_msg_box;
    end

    // Mute icons.
    wire        icon_on;
    wire [23:0] icon_rgb;

    icon_layer u_icons (
        .clk      (clk),
        .x        (x),
        .y        (y),
        .mute     (mute),
        .icon_on  (icon_on),
        .icon_rgb (icon_rgb)
    );

    // Color.
    wire text_pixel;

    font_rom u_font (
        .ch    (s1_ch),
        .col   (s1_font_x),
        .row   (s1_font_y),
        .pixel (text_pixel)
    );

    wire [23:0] block_rgb, text_rgb;

    color_palette u_block_color (.index (s1_cell_color), .rgb (block_rgb));
    color_palette u_text_color  (.index (s1_ch_color),   .rgb (text_rgb));

    // Give some 3D effect.
    wire edge_gap   = (s1_sub_x == 5'd0)  || (s1_sub_y == 5'd0);
    wire edge_light = (s1_sub_x <= 5'd3)  || (s1_sub_y <= 5'd3);
    wire edge_dark  = (s1_sub_x >= 5'd17) || (s1_sub_y >= 5'd17);

    wire [23:0] light_rgb = {1'b1, block_rgb[23:17], 1'b1, block_rgb[15:9], 1'b1, block_rgb[7:1]};
    wire [23:0] dark_rgb  = {1'b0, block_rgb[23:17], 1'b0, block_rgb[15:9], 1'b0, block_rgb[7:1]};

    reg [23:0] pixel;

    always @* begin
        if (s1_in_box) begin
            pixel = text_pixel ? text_rgb : 24'h101030;
        end else if (s1_in_board || s1_in_preview) begin
            if (s1_in_board && s1_flash)              // Completed line.
                pixel = 24'hFFFFFF;
            else if (s1_cell_color == 3'd0)           // Empty cell.
                pixel = edge_gap ? 24'h202028 : 24'h08080C;
            else if (edge_gap)
                pixel = 24'h000000;
            else if (edge_dark)
                pixel = dark_rgb;
            else if (edge_light)
                pixel = light_rgb;
            else
                pixel = block_rgb;
        end else if (s1_in_frame) begin
            pixel = 24'h8080A0;
        end else begin
            pixel = icon_on ? icon_rgb : text_pixel ? text_rgb : 24'h000018;
        end
    end

    always @(posedge clk) begin
        {red, green, blue} <= s1_de ? pixel : 24'h000000;
        hsync_out <= s1_hsync;
        vsync_out <= s1_vsync;
        de_out    <= s1_de;
    end

endmodule