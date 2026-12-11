/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module game_core #(
    parameter FLASH_FRAMES = 24        // How long completed lines blink
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        frame_tick,     // 60 Hz

    input  wire        move_left,
    input  wire        move_right,
    input  wire        rotate,
    input  wire        soft_drop,
    input  wire        new_game,

    input  wire [4:0]  rd_row,
    output wire [29:0] rd_cells,

    // Falling and next piece.
    output reg  [2:0]  piece_type,
    output wire [15:0] piece_mask,
    output reg  [4:0]  piece_x,        // Signed.
    output reg  [4:0]  piece_y,
    output wire        piece_visible,
    output reg  [2:0]  next_type,
    output wire [15:0] next_mask,

    // Line clear animation.
    output wire [19:0] flash_rows,
    output wire        flash_on,

    // Status.
    output wire        game_title,
    output wire        game_playing,
    output wire        game_over,
    output reg         line_clear,      // Pulse when lines are removed.

    // Single clock event pulses (used for the sound effects).
    output reg         ev_move,
    output reg         ev_rotate,
    output reg         ev_lock,
    output reg         ev_line,
    output reg         ev_tetris, 
    output reg         ev_over,

    output wire [23:0] score_bcd,
    output wire [11:0] lines_bcd,
    output wire [7:0]  level_bcd
);

    localparam [3:0] S_TITLE       = 4'd0,
                     S_WIPE        = 4'd1,
                     S_SPAWN       = 4'd2,
                     S_SPAWN_CHECK = 4'd3,
                     S_PLAY        = 4'd4,
                     S_TRY         = 4'd5,
                     S_LOCK        = 4'd6,
                     S_LINE_CHECK  = 4'd7,
                     S_FLASH       = 4'd8,
                     S_COMPACT     = 4'd9,
                     S_FILL        = 4'd10,
                     S_OVER        = 4'd11;

    localparam [4:0] SPAWN_X     = 5'd3;
    localparam       SOFT_FRAMES = 6'd2;   // Soft drop feature (one row per 2 frames).

    reg [3:0] state;

    // Board storage.
    reg [29:0] board [0:19];

    reg        wr_en;
    reg [4:0]  wr_row;
    reg [29:0] wr_data;

    integer k;
    initial begin
        for (k = 0; k < 20; k = k + 1)
            board[k] = 30'd0;
    end

    always @(posedge clk) begin
        if (wr_en)
            board[wr_row] <= wr_data;
    end

    assign rd_cells = board[rd_row];

    // One "occupied" bit per cell.
    wire [199:0] occupied;
    wire [19:0] row_full;

    genvar r, c;
    generate
        for (r = 0; r < 20; r = r + 1) begin : g_row
            for (c = 0; c < 10; c = c + 1) begin : g_col
                assign occupied[r*10 + c] = |board[r][c*3 +: 3];
            end
            assign row_full[r] = &occupied[r*10 +: 10];
        end
    endgenerate

    // Piece shapes and collision.
    reg [1:0] piece_rot;

    reg [1:0] cand_rot;
    reg [4:0] cand_x, cand_y;
    wire [15:0] cand_mask;

    tetromino_rom u_rom_piece (.piece (piece_type), .rot (piece_rot), .mask (piece_mask));
    tetromino_rom u_rom_cand  (.piece (piece_type), .rot (cand_rot),  .mask (cand_mask));
    tetromino_rom u_rom_next  (.piece (next_type),  .rot (2'd0),      .mask (next_mask));

    wire hit;

    collision u_collision (
        .occupied (occupied),
        .mask     (cand_mask),
        .x        (cand_x),
        .y        (cand_y),
        .hit      (hit)
    );

    wire [2:0] random_piece;

    random_gen u_random (
        .clk   (clk),
        .rst_n (rst_n),
        .piece (random_piece)
    );

    // Score.
    reg        score_clear;
    reg        score_soft;               // +1 point for a soft-dropped row
    reg        score_award;              // lines were completed
    reg  [2:0] cleared;                  // how many (1..4)
    wire [3:0] level;                    // binary level, 0..15

    score_unit u_score (
        .clk       (clk),
        .rst_n     (rst_n),
        .clear     (score_clear),
        .soft_step (score_soft),
        .award     (score_award),
        .num_lines (cleared),
        .score_bcd (score_bcd),
        .lines_bcd (lines_bcd),
        .level_bcd (level_bcd),
        .level     (level)
    );

    // Gravity.
    reg [5:0] gravity_frames;

    always @* begin
        case (level)
            4'd0:    gravity_frames = 6'd48;
            4'd1:    gravity_frames = 6'd43;
            4'd2:    gravity_frames = 6'd38;
            4'd3:    gravity_frames = 6'd33;
            4'd4:    gravity_frames = 6'd28;
            4'd5:    gravity_frames = 6'd23;
            4'd6:    gravity_frames = 6'd18;
            4'd7:    gravity_frames = 6'd13;
            4'd8:    gravity_frames = 6'd8;
            4'd9:    gravity_frames = 6'd6;
            4'd10:   gravity_frames = 6'd5;
            4'd11:   gravity_frames = 6'd5;
            4'd12:   gravity_frames = 6'd5;
            4'd13:   gravity_frames = 6'd4;
            4'd14:   gravity_frames = 6'd4;
            default: gravity_frames = 6'd3;
        endcase
    end

    // Soft drop must be released and pressed again for each new piece.
    reg  soft_armed;
    wire soft_active = soft_drop && soft_armed;
    wire [5:0] fall_period = soft_active ? SOFT_FRAMES : gravity_frames;

    // Locking the piece into the board.
    reg  [1:0] lock_idx;
    wire [4:0] lock_row  = piece_y + {3'd0, lock_idx};
    wire [3:0] lock_bits = piece_mask[(3 - lock_idx) * 4 +: 4]; // MSB = left
    wire [3:0] lock_lsb  = {lock_bits[0], lock_bits[1], lock_bits[2], lock_bits[3]};
    wire [15:0] lock_shift = {12'd0, lock_lsb} << (piece_x[3:0] + 4'd3);
    wire [9:0]  covered      = lock_shift[12:3];

    wire [29:0] lock_data;
    wire [29:0] lock_old = board[(lock_row < 5'd20) ? lock_row : 5'd0];

    generate
        for (c = 0; c < 10; c = c + 1) begin : g_merge
            assign lock_data[c*3 +: 3] = covered[c] ? piece_type : lock_old[c*3 +: 3];
        end
    endgenerate

    // Line removal.
    reg [4:0] src_row, dst_row;
    reg [4:0] flash_timer;

    // Write port.
    reg [4:0] wipe_row;

    always @* begin
        wr_en   = 1'b0;
        wr_row  = 5'd0;
        wr_data = 30'd0;

        case (state)
            S_WIPE: begin
                wr_en  = 1'b1;
                wr_row = wipe_row;
            end
            S_LOCK: begin
                wr_en   = (covered != 10'd0) && (lock_row < 5'd20);
                wr_row  = lock_row;
                wr_data = lock_data;
            end
            S_COMPACT: begin
                wr_en   = !row_full[src_row];
                wr_row  = dst_row;
                wr_data = board[src_row];
            end
            S_FILL: begin
                wr_en  = 1'b1;
                wr_row = dst_row;
            end
            default: ;
        endcase
    end

    // Pending player requests.
    reg       pend_rotate, pend_left, pend_right, pend_fall;
    reg [5:0] fall_timer;

    // Rotation tries these horizontal offsets in turn.
    reg       rotating;
    reg       falling;
    reg [2:0] kick;

    function [4:0] kick_offset;
        input [2:0] n;
        case (n)
            3'd0: kick_offset = 5'd0;
            3'd1: kick_offset = -5'sd1;
            3'd2: kick_offset = 5'd1;
            3'd3: kick_offset = -5'sd2;
            default: kick_offset = 5'd2;
        endcase
    endfunction

    // Number of completed rows.
    reg [4:0] full_count;
    integer   n;

    always @* begin
        full_count = 5'd0;
        for (n = 0; n < 20; n = n + 1)
            full_count = full_count + {4'd0, row_full[n]};
    end

    // ** Main state machine **
    always @(posedge clk) begin

        score_clear <= 1'b0;
        score_soft  <= 1'b0;
        score_award <= 1'b0;
        
        line_clear  <= 1'b0;
        ev_move     <= 1'b0;
        ev_rotate   <= 1'b0;
        ev_lock     <= 1'b0;
        ev_line     <= 1'b0;
        ev_tetris   <= 1'b0;
        ev_over     <= 1'b0;

        if (!rst_n) begin
            state       <= S_TITLE;
            piece_type  <= 3'd1;
            next_type   <= 3'd1;
            piece_rot   <= 2'd0;
            piece_x     <= SPAWN_X;
            piece_y     <= 5'd0;
            cand_rot    <= 2'd0;
            cand_x      <= SPAWN_X;
            cand_y      <= 5'd0;
            wipe_row    <= 5'd0;
            lock_idx    <= 2'd0;
            src_row     <= 5'd0;
            dst_row     <= 5'd0;
            cleared     <= 3'd0;
            flash_timer <= 5'd0;
            fall_timer  <= 6'd0;
            soft_armed  <= 1'b0;
            pend_rotate <= 1'b0;
            pend_left   <= 1'b0;
            pend_right  <= 1'b0;
            pend_fall   <= 1'b0;
            rotating    <= 1'b0;
            falling     <= 1'b0;
            kick        <= 3'd0;
        end else if (new_game) begin
            state       <= S_WIPE;
            wipe_row    <= 5'd0;
            score_clear <= 1'b1;
        end else begin

            if (!soft_drop)
                soft_armed <= 1'b1;

            case (state)
                // Wait for new_game...
                S_TITLE, S_OVER: ;        

                S_WIPE: begin
                    if (wipe_row == 5'd19) begin
                        next_type <= random_piece;
                        state <= S_SPAWN;
                    end
                    wipe_row <= wipe_row + 5'd1;
                end

                S_SPAWN: begin
                    piece_type  <= next_type;
                    next_type   <= random_piece;
                    piece_rot   <= 2'd0;
                    piece_x     <= SPAWN_X;
                    piece_y     <= 5'd0;
                    cand_rot    <= 2'd0;
                    cand_x      <= SPAWN_X;
                    cand_y      <= 5'd0;
                    fall_timer  <= 6'd0;
                    soft_armed  <= !soft_drop;
                    pend_rotate <= 1'b0;
                    pend_left   <= 1'b0;
                    pend_right  <= 1'b0;
                    pend_fall   <= 1'b0;
                    state       <= S_SPAWN_CHECK;
                end

                S_SPAWN_CHECK: begin
                    ev_over <= hit;
                    state   <= hit ? S_OVER : S_PLAY;
                end

                S_PLAY: begin
                    // Collect request.
                    if (rotate) pend_rotate <= 1'b1;
                    if (move_left) pend_left   <= 1'b1;
                    if (move_right) pend_right  <= 1'b1;
                    if (frame_tick) begin
                        if (fall_timer >= fall_period - 6'd1) begin
                            fall_timer <= 6'd0;
                            pend_fall  <= 1'b1;
                        end else begin
                            fall_timer <= fall_timer + 6'd1;
                        end
                    end

                    // Serve one request.
                    rotating <= 1'b0;
                    falling  <= 1'b0;
                    kick     <= 3'd0;
                    cand_rot <= piece_rot;
                    cand_x   <= piece_x;
                    cand_y   <= piece_y;

                    if (pend_rotate) begin
                        pend_rotate <= 1'b0;
                        rotating <= 1'b1;
                        cand_rot <= piece_rot + 2'd1;
                        state <= S_TRY;
                    end else if (pend_left) begin
                        pend_left <= 1'b0;
                        cand_x <= piece_x - 5'd1;
                        state <= S_TRY;
                    end else if (pend_right) begin
                        pend_right <= 1'b0;
                        cand_x <= piece_x + 5'd1;
                        state <= S_TRY;
                    end else if (pend_fall) begin
                        pend_fall <= 1'b0;
                        falling <= 1'b1;
                        cand_y <= piece_y + 5'd1;
                        state <= S_TRY;
                    end
                end

                S_TRY: begin
                    if (!hit) begin
                        piece_rot <= cand_rot;
                        piece_x <= cand_x;
                        piece_y <= cand_y;
                        score_soft <= falling && soft_active;
                        ev_rotate  <= rotating;
                        ev_move    <= !rotating && !falling;
                        state <= S_PLAY;
                    end else if (rotating && kick != 3'd4) begin
                        kick <= kick + 3'd1;
                        cand_x <= piece_x + kick_offset(kick + 3'd1);
                    end else if (falling) begin
                        lock_idx <= 2'd0;
                        ev_lock  <= 1'b1;
                        state    <= S_LOCK;
                    end else begin
                        state <= S_PLAY;
                    end
                end

                S_LOCK: begin
                    if (lock_idx == 2'd3)
                        state <= S_LINE_CHECK;
                    lock_idx <= lock_idx + 2'd1;
                end

                S_LINE_CHECK: begin
                    flash_timer <= 5'd0;
                    cleared <= 3'd0;
                    ev_line <= (full_count != 5'd0) && (full_count < 5'd4);
                    ev_tetris <= (full_count == 5'd4);
                    state <= (row_full != 20'd0) ? S_FLASH : S_SPAWN;
                end

                S_FLASH: begin
                    if (frame_tick) begin
                        if (flash_timer == FLASH_FRAMES - 1) begin
                            src_row <= 5'd19;
                            dst_row <= 5'd19;
                            state <= S_COMPACT;
                        end
                        flash_timer <= flash_timer + 5'd1;
                    end
                end

                S_COMPACT: begin
                    if (row_full[src_row])
                        cleared <= cleared + 3'd1;
                    else
                        dst_row <= dst_row - 5'd1;

                    if (src_row == 5'd0)
                        state <= S_FILL;
                    else
                        src_row <= src_row - 5'd1;
                end

                S_FILL: begin
                    if (dst_row == 5'd0) begin
                        score_award <= 1'b1;
                        line_clear  <= 1'b1;
                        state <= S_SPAWN;
                    end
                    dst_row <= dst_row - 5'd1;
                end

                default: state <= S_TITLE;
            endcase
        end
    end

    // Status outputs.
    assign game_title = (state == S_TITLE);
    assign game_over = (state == S_OVER);
    assign game_playing = !game_title && !game_over;

    assign piece_visible = (state == S_SPAWN_CHECK) || (state == S_PLAY) || (state == S_TRY) || (state == S_LOCK) || (state == S_OVER);

    assign flash_rows = (state == S_FLASH) ? row_full : 20'd0;
    assign flash_on   = ~flash_timer[2];

endmodule