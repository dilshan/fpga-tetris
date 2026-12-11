/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module sound_fx (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               sample_tick,
    input  wire               frame_tick,
    input  wire               stop,        // Pulse: silence (new game).

    input  wire               ev_move,
    input  wire               ev_rotate,
    input  wire               ev_lock,
    input  wire               ev_line,
    input  wire               ev_tetris,
    input  wire               ev_over,

    output reg  signed [15:0] sample
);

    localparam [2:0] FX_NONE   = 3'd0,
                     FX_MOVE   = 3'd1,
                     FX_ROTATE = 3'd2,
                     FX_LOCK   = 3'd3,
                     FX_LINE   = 3'd4,
                     FX_TETRIS = 3'd5,
                     FX_OVER   = 3'd6;

    localparam TONE = 1'b0, NOISE = 1'b1;
    localparam MORE = 1'b0, LAST  = 1'b1;

    // Effect table.
    reg [2:0] effect; // What is playing...
    reg [2:0] step;
    reg [20:0] entry;

    wire        is_noise  = entry[20];
    wire        is_last   = entry[19];
    wire [12:0] increment = entry[18:6];
    wire [5:0]  length    = entry[5:0];

    always @* begin
        case ({effect, step})
            // Move: tiny click.
            {FX_MOVE,   3'd0}: entry = {TONE,  LAST, 13'd1598, 6'd2};   //  300 Hz
            // Rotate: two rising blips.
            {FX_ROTATE, 3'd0}: entry = {TONE,  MORE, 13'd3196, 6'd2};   //  600
            {FX_ROTATE, 3'd1}: entry = {TONE,  LAST, 13'd4793, 6'd2};   //  900
            // Lock: thud.
            {FX_LOCK,   3'd0}: entry = {NOISE, LAST, 13'd4793, 6'd5};
            // Line clear: C E G C.
            {FX_LINE,   3'd0}: entry = {TONE,  MORE, 13'd2787, 6'd4};   // C5
            {FX_LINE,   3'd1}: entry = {TONE,  MORE, 13'd3511, 6'd4};   // E5
            {FX_LINE,   3'd2}: entry = {TONE,  MORE, 13'd4176, 6'd4};   // G5
            {FX_LINE,   3'd3}: entry = {TONE,  LAST, 13'd5574, 6'd8};   // C6
            // Four lines: longer fanfare.
            {FX_TETRIS, 3'd0}: entry = {TONE,  MORE, 13'd2787, 6'd4};   // C5
            {FX_TETRIS, 3'd1}: entry = {TONE,  MORE, 13'd3511, 6'd4};   // E5
            {FX_TETRIS, 3'd2}: entry = {TONE,  MORE, 13'd4176, 6'd4};   // G5
            {FX_TETRIS, 3'd3}: entry = {TONE,  MORE, 13'd5574, 6'd8};   // C6
            {FX_TETRIS, 3'd4}: entry = {TONE,  MORE, 13'd4176, 6'd4};   // G5
            {FX_TETRIS, 3'd5}: entry = {TONE,  MORE, 13'd5574, 6'd4};   // C6
            {FX_TETRIS, 3'd6}: entry = {TONE,  LAST, 13'd7022, 6'd16};  // E6
            // Game over: falling tune.
            {FX_OVER,   3'd0}: entry = {TONE,  MORE, 13'd3511, 6'd12};  // E5
            {FX_OVER,   3'd1}: entry = {TONE,  MORE, 13'd2787, 6'd12};  // C5
            {FX_OVER,   3'd2}: entry = {TONE,  MORE, 13'd2343, 6'd12};  // A4
            {FX_OVER,   3'd3}: entry = {TONE,  MORE, 13'd1756, 6'd12};  // E4
            {FX_OVER,   3'd4}: entry = {TONE,  LAST, 13'd1172, 6'd40};  // A3
            default:           entry = {TONE,  LAST, 13'd0, 6'd1};
        endcase
    end

    // Sequencer.
    wire [2:0] request = ev_over   ? FX_OVER   :
                         ev_tetris ? FX_TETRIS :
                         ev_line   ? FX_LINE   :
                         ev_lock   ? FX_LOCK   :
                         ev_rotate ? FX_ROTATE :
                         ev_move   ? FX_MOVE   : FX_NONE;

    reg [5:0] frames;

    always @(posedge clk) begin
        if (!rst_n || stop) begin
            effect <= FX_NONE;
            step <= 3'd0;
            frames <= 6'd0;
        end else if (request != FX_NONE && request >= effect) begin
            effect <= request;
            step <= 3'd0;
            frames <= 6'd0;
        end else if (frame_tick && effect != FX_NONE) begin
            if (frames >= length - 6'd1) begin
                frames <= 6'd0;
                step   <= step + 3'd1;
                if (is_last) begin
                    effect <= FX_NONE;
                    step   <= 3'd0;
                end
            end else begin
                frames <= frames + 6'd1;
            end
        end
    end

    // Sound sources.
    localparam signed [15:0] TONE_LEVEL  = 16'sd4000,
                             NOISE_LEVEL = 16'sd5000;

    reg [17:0] phase;
    reg  phase_msb_prev;
    reg [15:0] lfsr;

    wire signed [15:0] tone  = phase[17] ? -TONE_LEVEL  : TONE_LEVEL;
    wire signed [15:0] noise = lfsr[0]   ?  NOISE_LEVEL : -NOISE_LEVEL;

    always @(posedge clk) begin
        if (!rst_n) begin
            phase          <= 18'd0;
            phase_msb_prev <= 1'b0;
            lfsr           <= 16'hACE1;
            sample         <= 16'sd0;
        end else if (sample_tick) begin
            phase <= phase + {5'd0, increment};
            phase_msb_prev <= phase[17];

            if (phase[17] != phase_msb_prev)
                lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};

            sample <= (effect == FX_NONE) ? 16'sd0 : (is_noise ? noise : tone);
        end
    end

endmodule