module tetris_top (
    input  wire       clk_27m,        // On-board oscillator.
    input  wire [4:0] key_n,          // Push buttons, 0 = pressed.
    output wire [3:0] led_n,           // LEDs, 0 = lit

    output wire       tmds_clk_p,     // HDMI differential pairs.
    output wire       tmds_clk_n,
    output wire [2:0] tmds_d_p,
    output wire [2:0] tmds_d_n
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

    button_ctrl u_buttons (
        .clk        (clk_pixel),
        .rst_n      (rst_n),
        .frame_tick (frame_tick),
        .key_n      (key_n),
        .move_left  (move_left),
        .move_right (move_right),
        .rotate     (rotate),
        .soft_drop  (soft_drop),
        .new_game   (new_game),
        .key_held   (key_held)
    );

    wire [4:0]  board_row;
    reg  [29:0] board_cells;

    always @* begin
        case (board_row)
            5'd19:   board_cells = 30'o1122334455;
            5'd18:   board_cells = 30'o6677001122;
            5'd17:   board_cells = 30'o0000330044;
            5'd16:   board_cells = 30'o0000000005;
            default: board_cells = 30'o0000000000;
        endcase
    end

    reg [4:0] piece_x, piece_y;       // Top-left corner of the 4x4 box.
    reg [2:0] piece_type;             // Color 1..7.
    reg [2:0] blink;

    always @(posedge clk_pixel) begin
        if (frame_tick)
            blink <= blink + 3'd1;

        if (!rst_n || new_game) begin
            piece_x    <= 5'd3;
            piece_y    <= 5'd0;
            piece_type <= 3'd3;
        end else begin
            if (move_left && piece_x != 5'd0)
                piece_x <= piece_x - 5'd1;
            if (move_right && piece_x != 5'd7)
                piece_x <= piece_x + 5'd1;
            if (rotate)
                piece_type <= (piece_type == 3'd7) ? 3'd1 : piece_type + 3'd1;
            if (frame_tick && soft_drop && blink[1:0] == 2'd0 && piece_y != 5'd14)
                piece_y <= piece_y + 5'd1;
        end
    end

    wire [15:0] piece_mask    = {4'b0100, 4'b1110, 4'b0000, 4'b0000};  // T
    wire        piece_visible = 1'b1;
    wire [2:0]  next_type     = 3'd2;
    wire [15:0] next_mask     = {4'b0110, 4'b0110, 4'b0000, 4'b0000};  // O
    wire [19:0] flash_rows    = key_held[4] ? 20'h80000 : 20'h00000;
    wire        flash_on      = ~blink[2];

    reg game_title;

    always @(posedge clk_pixel) begin
        if (!rst_n)
            game_title <= 1'b1;
        else if (new_game)
            game_title <= 1'b0;
    end

    wire        game_over = (piece_y == 5'd14);
    wire [23:0] score_bcd = 24'h012345;
    wire [11:0] lines_bcd = {9'd0, piece_x[2:0]};
    wire [7:0]  level_bcd = {5'd0, piece_type};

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
        .key_held      (key_held),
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

    led_status u_leds (
        .clk          (clk_pixel),
        .rst_n        (rst_n),
        .frame_tick   (frame_tick),
        .game_playing (soft_drop),
        .game_over    (key_held[4]),
        .line_clear   (rotate),
        .led_n        (led_n)
    );

endmodule