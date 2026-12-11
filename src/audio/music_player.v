/******************************************************************************
 * FPGA Tetris for Tang Primer 20K.
 * 
 * SPDX-FileCopyrightText: 2026 Dilshan R Jayakody <jayakody2000lk@gmail.com>
 * SPDX-License-Identifier: MIT
******************************************************************************/

module music_player #(
    parameter EIGHTH_FRAMES = 12, // Tempo: 12 frames = 150 quarters/min.
    parameter SONG_LENGTH   = 56
) (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               sample_tick,
    input  wire               frame_tick,
    input  wire               play,
    input  wire               restart,
    output reg  signed [15:0] sample
);

    // Notes.
    localparam [3:0] REST = 4'd0,
                     GS4 = 4'd1, A4 = 4'd2, B4 = 4'd3, C5 = 4'd4,  D5 = 4'd5,
                     E5  = 4'd6, F5 = 4'd7, G5 = 4'd8, GS5 = 4'd9, A5 = 4'd10;

    reg [5:0] index;
    reg [7:0] entry;

    // Melody based on 19th century Russian folk song - Korobeiniki.
    // https://en.wikipedia.org/wiki/Korobeiniki
    always @* begin : score
        case (index)
            // Part A.
             0: entry = {E5, 4'd2};   1: entry = {B4, 4'd1};   2: entry = {C5, 4'd1};
             3: entry = {D5, 4'd2};   4: entry = {C5, 4'd1};   5: entry = {B4, 4'd1};

             6: entry = {A4, 4'd2};   7: entry = {A4, 4'd1};   8: entry = {C5, 4'd1};
             9: entry = {E5, 4'd2};  10: entry = {D5, 4'd1};  11: entry = {C5, 4'd1};

            12: entry = {B4, 4'd3};  13: entry = {C5, 4'd1};  14: entry = {D5, 4'd2};
            15: entry = {E5, 4'd2};

            16: entry = {C5, 4'd2};  17: entry = {A4, 4'd2};  18: entry = {A4, 4'd2};
            19: entry = {REST, 4'd2};

            20: entry = {D5, 4'd3};  21: entry = {F5, 4'd1};  22: entry = {A5, 4'd2};
            23: entry = {G5, 4'd1};  24: entry = {F5, 4'd1};

            25: entry = {E5, 4'd3};  26: entry = {C5, 4'd1};  27: entry = {E5, 4'd2};
            28: entry = {D5, 4'd1};  29: entry = {C5, 4'd1};

            30: entry = {B4, 4'd2};  31: entry = {B4, 4'd1};  32: entry = {C5, 4'd1};
            33: entry = {D5, 4'd2};  34: entry = {E5, 4'd2};

            35: entry = {C5, 4'd2};  36: entry = {A4, 4'd2};  37: entry = {A4, 4'd2};
            38: entry = {REST, 4'd2};

            // Part B.
            39: entry = {E5, 4'd4};  40: entry = {C5, 4'd4};
            41: entry = {D5, 4'd4};  42: entry = {B4, 4'd4};
            43: entry = {C5, 4'd4};  44: entry = {A4, 4'd4};
            45: entry = {GS4, 4'd4}; 46: entry = {B4, 4'd2};  47: entry = {REST, 4'd2};

            48: entry = {E5, 4'd4};  49: entry = {C5, 4'd4};
            50: entry = {D5, 4'd4};  51: entry = {B4, 4'd4};
            52: entry = {C5, 4'd2};  53: entry = {E5, 4'd2};  54: entry = {A5, 4'd4};
            55: entry = {GS5, 4'd8};

            default: entry = {REST, 4'd1};
        endcase
    end

    wire [3:0] note    = entry[7:4];
    wire [7:0] eighths = {4'd0, entry[3:0]};

    reg [12:0] increment;

    always @* begin
        case (note)
            GS4:     increment = 13'd2212;   // 415.3 Hz
            A4:      increment = 13'd2343;   // 440.0
            B4:      increment = 13'd2630;   // 493.9
            C5:      increment = 13'd2787;   // 523.3
            D5:      increment = 13'd3128;   // 587.3
            E5:      increment = 13'd3511;   // 659.3
            F5:      increment = 13'd3720;   // 698.5
            G5:      increment = 13'd4176;   // 784.0
            GS5:     increment = 13'd4424;   // 830.6
            A5:      increment = 13'd4687;   // 880.0
            default: increment = 13'd0;
        endcase
    end

    // Timing and envelope.
    localparam [11:0] LOUD  = 12'd2400,
                      SOFT  = 12'd1200,
                      DECAY = 12'd80;

    reg [7:0]  frames;
    reg [11:0] amplitude;

    wire [7:0] note_frames = eighths * EIGHTH_FRAMES[7:0];
    wire       note_done   = (frames >= note_frames - 8'd1);

    // A short gap at the end separates repeated notes.
    wire       gap         = (frames >= note_frames - 8'd2);

    always @(posedge clk) begin
        if (!rst_n || !play || restart) begin
            index     <= 6'd0;
            frames    <= 8'd0;
            amplitude <= LOUD;
        end else if (frame_tick) begin
            if (note_done) begin
                index <= (index == SONG_LENGTH - 1) ? 6'd0 : index + 6'd1;
                frames <= 8'd0;
                amplitude <= LOUD;
            end else begin
                frames <= frames + 8'd1;
                if (amplitude > SOFT)
                    amplitude <= amplitude - DECAY;
            end
        end
    end

    // Oscillator.
    reg [17:0] phase;

    wire silent = !play || gap || (note == REST);
    wire signed [15:0] level  = $signed({4'd0, amplitude});

    always @(posedge clk) begin
        if (!rst_n) begin
            phase  <= 18'd0;
            sample <= 16'sd0;
        end else if (sample_tick) begin
            phase  <= phase + {5'd0, increment};
            sample <= silent ? 16'sd0 : (phase[17] ? -level : level);
        end
    end

endmodule