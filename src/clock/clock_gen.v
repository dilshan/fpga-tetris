/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module clock_gen (
    input  wire clk_27m,
    output wire clk_pixel,    // 25.2 MHz
    output wire clk_serial,   // 126 MHz
    output wire rst_n         // released a few pixel clocks after PLL lock
);

    wire pll_lock;

    rPLL #(
        .FCLKIN          ("27"),
        .DEVICE          ("GW2A-18C"),
        .IDIV_SEL        (2),
        .FBDIV_SEL       (13),
        .ODIV_SEL        (8),
        .DYN_IDIV_SEL    ("false"),
        .DYN_FBDIV_SEL   ("false"),
        .DYN_ODIV_SEL    ("false"),
        .DYN_SDIV_SEL    (2),
        .PSDA_SEL        ("0000"),
        .DYN_DA_EN       ("false"),
        .DUTYDA_SEL      ("1000"),
        .CLKFB_SEL       ("internal"),
        .CLKOUT_BYPASS   ("false"),
        .CLKOUTP_BYPASS  ("false"),
        .CLKOUTD_BYPASS  ("false"),
        .CLKOUTD_SRC     ("CLKOUT"),
        .CLKOUTD3_SRC    ("CLKOUT")
    ) u_pll (
        .CLKIN    (clk_27m),
        .CLKFB    (1'b0),
        .RESET    (1'b0),
        .RESET_P  (1'b0),
        .FBDSEL   (6'd0),
        .IDSEL    (6'd0),
        .ODSEL    (6'd0),
        .PSDA     (4'd0),
        .DUTYDA   (4'd0),
        .FDLY     (4'd0),
        .CLKOUT   (clk_serial),
        .LOCK     (pll_lock),
        .CLKOUTP  (),
        .CLKOUTD  (),
        .CLKOUTD3 ()
    );

    CLKDIV #(
        .DIV_MODE ("5"),
        .GSREN    ("false")
    ) u_clkdiv (
        .HCLKIN (clk_serial),
        .RESETN (pll_lock),
        .CALIB  (1'b0),
        .CLKOUT (clk_pixel)
    );

    // Triggers reset when PLL lock state is cleared. 
    reg [3:0] rst_sync = 4'b0000;

    always @(posedge clk_pixel or negedge pll_lock) begin
        if (!pll_lock)
            rst_sync <= 4'b0000;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end

    assign rst_n = rst_sync[3];

endmodule