/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module hdmi_tx (
    input  wire       clk_pixel,
    input  wire       clk_serial,     // 5 x clk_pixel, phase aligned
    input  wire       rst_n,

    input  wire [7:0] red,
    input  wire [7:0] green,
    input  wire [7:0] blue,
    input  wire       hsync,
    input  wire       vsync,
    input  wire       de,

    output wire       tmds_clk_p,
    output wire       tmds_clk_n,
    output wire [2:0] tmds_d_p,
    output wire [2:0] tmds_d_n
);

    wire [9:0] symbol [0:2];

    tmds_encoder u_enc_blue (
        .clk (clk_pixel), .rst_n (rst_n), .data (blue),
        .ctrl ({vsync, hsync}), .de (de), .symbol (symbol[0])
    );
    tmds_encoder u_enc_green (
        .clk (clk_pixel), .rst_n (rst_n), .data (green),
        .ctrl (2'b00), .de (de), .symbol (symbol[1])
    );
    tmds_encoder u_enc_red (
        .clk (clk_pixel), .rst_n (rst_n), .data (red),
        .ctrl (2'b00), .de (de), .symbol (symbol[2])
    );

    // Serializers.
    wire [2:0] serial_data;

    genvar i;
    generate
        for (i = 0; i < 3; i = i + 1) begin : lane
            OSER10 u_ser (
                .D0 (symbol[i][0]), .D1 (symbol[i][1]),
                .D2 (symbol[i][2]), .D3 (symbol[i][3]),
                .D4 (symbol[i][4]), .D5 (symbol[i][5]),
                .D6 (symbol[i][6]), .D7 (symbol[i][7]),
                .D8 (symbol[i][8]), .D9 (symbol[i][9]),
                .PCLK  (clk_pixel),
                .FCLK  (clk_serial),
                .RESET (~rst_n),
                .Q     (serial_data[i])
            );

            TLVDS_OBUF u_buf (
                .I  (serial_data[i]),
                .O  (tmds_d_p[i]),
                .OB (tmds_d_n[i])
            );
        end
    endgenerate

    // Clock lane: five ones then five zeros = clk_pixel, same delay as data
    wire serial_clock;

    OSER10 u_ser_clk (
        .D0 (1'b1), .D1 (1'b1), .D2 (1'b1), .D3 (1'b1), .D4 (1'b1),
        .D5 (1'b0), .D6 (1'b0), .D7 (1'b0), .D8 (1'b0), .D9 (1'b0),
        .PCLK  (clk_pixel),
        .FCLK  (clk_serial),
        .RESET (~rst_n),
        .Q     (serial_clock)
    );

    TLVDS_OBUF u_buf_clk (
        .I  (serial_clock),
        .O  (tmds_clk_p),
        .OB (tmds_clk_n)
    );

endmodule