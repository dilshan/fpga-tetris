/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module button_ctrl #(
    parameter DEBOUNCE_BITS = 17,
    parameter REPEAT_DELAY  = 16,   // Frames before auto-repeat starts.
    parameter REPEAT_RATE   = 6     // Frames between repeats.
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       frame_tick,
    input  wire [4:0] key_n,

    output wire       move_left,
    output wire       move_right,
    output wire       rotate,
    output wire       soft_drop,
    output wire       new_game,
    output wire [4:0] key_held      // Debounced state (for the display).
);

    genvar i;
    generate
        for (i = 0; i < 5; i = i + 1) begin : g_key
            debounce #(.CNT_BITS (DEBOUNCE_BITS)) u_debounce (
                .clk     (clk),
                .rst_n   (rst_n),
                .key_n   (key_n[i]),
                .pressed (key_held[i])
            );
        end
    endgenerate

    // Remember new presses until the next frame.
    reg [4:0] held_prev;
    reg [4:0] new_press;

    wire [4:0] edges = key_held & ~held_prev;

    always @(posedge clk) begin
        if (!rst_n) begin
            held_prev <= 5'd0;
            new_press <= 5'd0;
        end else begin
            held_prev <= key_held;
            new_press <= frame_tick ? edges : (new_press | edges);
        end
    end

    // Auto-repeat for left (0) and right (1).
    wire [1:0] repeat_pulse;

    generate
        for (i = 0; i < 2; i = i + 1) begin : g_repeat
            reg [5:0] timer;

            always @(posedge clk) begin
                if (!rst_n || !key_held[i] || new_press[i])
                    timer <= 6'd0;
                else if (frame_tick) begin
                    if (timer == REPEAT_DELAY - 1)
                        timer <= REPEAT_DELAY - REPEAT_RATE;
                    else
                        timer <= timer + 6'd1;
                end
            end

            assign repeat_pulse[i] = key_held[i] && (timer == REPEAT_DELAY - 1);
        end
    endgenerate

    assign move_left  = frame_tick && (new_press[0] || repeat_pulse[0]);
    assign move_right = frame_tick && (new_press[1] || repeat_pulse[1]);
    assign rotate     = frame_tick &&  new_press[2];
    assign soft_drop  = key_held[3];
    assign new_game   = frame_tick &&  new_press[4];

endmodule