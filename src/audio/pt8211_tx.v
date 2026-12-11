/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module pt8211_tx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] sample,       // Signed.
    output reg         sample_tick,
    output reg         dac_bck,
    output reg         dac_ws,       // 1 = left, 0 = right
    output reg         dac_din
);

    reg [8:0]  count;
    reg [15:0] shifter;
    reg [15:0] held; 

    wire       bit_start = (count[3:0] == 4'd0);
    wire [4:0] bit_no    = count[8:4];

    always @(posedge clk) begin
        if (!rst_n) begin
            count       <= 9'd0;
            shifter     <= 16'd0;
            held        <= 16'd0;
            sample_tick <= 1'b0;
            dac_bck     <= 1'b0;
            dac_ws      <= 1'b0;
            dac_din     <= 1'b0;
        end else begin
            count <= count + 9'd1;
            sample_tick <= (count == 9'd511);
            dac_bck <= count[3];

            if (bit_start) begin
                dac_ws <= ~bit_no[4];

                if (bit_no == 5'd0) begin
                    held <= sample;
                    dac_din <= sample[15];
                    shifter <= {sample[14:0], 1'b0};
                end else if (bit_no == 5'd16) begin
                    dac_din <= held[15];
                    shifter <= {held[14:0], 1'b0};
                end else begin
                    dac_din <= shifter[15];
                    shifter <= {shifter[14:0], 1'b0};
                end
            end
        end
    end

endmodule