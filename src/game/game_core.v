module game_core (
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

    // Status.
    output wire        game_title,
    output wire        game_playing,
    output wire        game_over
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

    genvar r, c;
    generate
        for (r = 0; r < 20; r = r + 1) begin : g_row
            for (c = 0; c < 10; c = c + 1) begin : g_col
                assign occupied[r*10 + c] = |board[r][c*3 +: 3];
            end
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

    wire [5:0] gravity_frames = 6'd48;

    // Soft drop must be released and pressed again for each new piece.
    reg  soft_armed;
    wire soft_active = soft_drop && soft_armed;
    wire [5:0] fall_period = soft_active ? SOFT_FRAMES : gravity_frames;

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
                case (wipe_row)
                    5'd19: wr_data = 30'o1122334455;
                    5'd18: wr_data = 30'o6677001122;
                    5'd17: wr_data = 30'o0000330044;
                    5'd16: wr_data = 30'o0000000005;
                    default: wr_data = 30'd0;
                endcase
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

    // ** Main state machine **
    always @(posedge clk) begin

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
        end else begin

            if (!soft_drop)
                soft_armed <= 1'b1;

            case (state)
                // Wait for new_game...
                S_TITLE, S_OVER: ;        

                S_WIPE: begin
                    if (wipe_row == 5'd19) begin
                        next_type <= 3'd1;
                        state <= S_SPAWN;
                    end
                    wipe_row <= wipe_row + 5'd1;
                end

                S_SPAWN: begin
                    piece_type  <= next_type;
                    next_type   <= (next_type == 3'd7) ? 3'd1 : next_type + 3'd1;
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
                        state <= S_PLAY;
                    end else if (rotating && kick != 3'd4) begin
                        kick <= kick + 3'd1;
                        cand_x <= piece_x + kick_offset(kick + 3'd1);
                    end else if (falling) begin
                        state <= S_SPAWN;
                    end else begin
                        state <= S_PLAY;
                    end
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

endmodule