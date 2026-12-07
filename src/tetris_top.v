module tetris_top (
    input  wire       clk_27m,        // on-board oscillator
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
    wire       frame_tick;            // one pulse per frame, in vertical blank.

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

    // Picture.
    wire [7:0] red, green, blue;
    wire       hsync_out, vsync_out, de_out;

    // New bar every 64 pixels.
    wire [2:0] bar    = x[8:6];                      
    wire       border = (x == 10'd0) || (x == 10'd639) || (y == 10'd0) || (y == 10'd479);
    wire       ramp   = (y >= 10'd360); // bottom quarter

    assign red   = border ? 8'hFF : ramp ? x[7:0] : {8{bar[2]}};
    assign green = border ? 8'hFF : ramp ? x[7:0] : {8{bar[1]}};
    assign blue  = border ? 8'hFF : ramp ? x[7:0] : {8{bar[0]}};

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

    reg [5:0]  frames;
    reg [3:0]  seconds;

    always @(posedge clk_pixel) begin
        if (!rst_n) begin
            frames  <= 6'd0;
            seconds <= 4'd0;
        end else if (frame_tick) begin
            if (frames == 6'd59) begin
                frames  <= 6'd0;
                seconds <= seconds + 4'd1;
            end else begin
                frames <= frames + 6'd1;
            end
        end
    end

    assign led_n = ~seconds;

endmodule