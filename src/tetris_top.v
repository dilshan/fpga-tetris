module tetris_top (
    input  wire       clk_27m,        // on-board oscillator
    output wire [3:0] led_n           // LEDs, 0 = lit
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

    localparam ONE_SECOND = 25_200_000;   // pixel clocks

    reg [24:0] ticks;
    reg [3:0]  seconds;

    always @(posedge clk_pixel) begin
        if (!rst_n) begin
            ticks   <= 25'd0;
            seconds <= 4'd0;
        end else if (ticks == ONE_SECOND - 1) begin
            ticks   <= 25'd0;
            seconds <= seconds + 4'd1;
        end else begin
            ticks <= ticks + 25'd1;
        end
    end

    assign led_n = ~seconds;

endmodule