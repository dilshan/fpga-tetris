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

    // Picture.
    wire [7:0] red, green, blue;
    wire       hsync_out, vsync_out, de_out;

    reg [9:0] box_x;
    reg [9:0] box_y;
    reg [2:0] box_color;

    always @(posedge clk_pixel) begin
        if (!rst_n || new_game) begin
            box_x     <= 10'd288;
            box_y     <= 10'd64;
            box_color <= 3'b111;
        end else begin
            if (move_left && box_x != 10'd0)
                box_x <= box_x - 10'd32;
            if (move_right && box_x != 10'd608)
                box_x <= box_x + 10'd32;
            if (rotate)
                box_color <= (box_color == 3'd1) ? 3'd7 : box_color - 3'd1;
            if (frame_tick && soft_drop && box_y < 10'd416)
                box_y <= box_y + 10'd4;
        end
    end

    wire in_box = (x >= box_x) && (x < box_x + 10'd32) && (y >= box_y) && (y < box_y + 10'd32);

    wire [3:0] slot     = x[9:6];                 // 64-pixel columns.
    wire in_light = (y >= 10'd456) && (y < 10'd472) && (slot >= 4'd2) && (slot < 4'd7) && (x[5:0] >= 6'd8);
    wire key_down = key_held[slot[2:0] - 3'd2];

    assign red   = in_box ? {8{box_color[2]}} : in_light ? (key_down ? 8'h00 : 8'h50) : 8'h00;
    assign green = in_box ? {8{box_color[1]}} : in_light ? (key_down ? 8'hFF : 8'h50) : 8'h00;
    assign blue  = in_box ? {8{box_color[0]}} : in_light ? (key_down ? 8'h00 : 8'h50) : 8'h30;

    assign hsync_out = hsync;
    assign vsync_out = vsync;
    assign de_out    = de;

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