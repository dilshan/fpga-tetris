module tetris_top (
    input  wire       clk_27m,        // on-board oscillator
    output wire [3:0] led_n           // LEDs, 0 = lit
);

    reg [26:0] count = 27'd0;

    always @(posedge clk_27m)
        count <= count + 27'd1;

    assign led_n = ~count[26:23];

endmodule