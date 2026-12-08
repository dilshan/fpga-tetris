module text_layer (
    input  wire [5:0]  col,           // 0..39 visible.
    input  wire [4:0]  row,           // 0..29 visible.
    input  wire        game_title,
    input  wire        game_over,
    input  wire [23:0] score_bcd,     // 6 digits.
    input  wire [11:0] lines_bcd,     // 3 digits.
    input  wire [7:0]  level_bcd,     // 2 digits.
    input  wire [4:0]  key_held,      // Highlights the key list.
    output reg  [7:0]  ch,
    output reg  [2:0]  ch_color,      // Index into color_palette.
    output reg         in_msg_box     // Inside the pop-up message window ?
);

    localparam GREY = 3'd0, CYAN = 3'd1, YELLOW = 3'd2, PURPLE = 3'd3, GREEN = 3'd4, RED = 3'd5, BLUE = 3'd6, ORANGE = 3'd7;
    localparam MAXLEN = 8;

    // Character number (col - start) of the string, or a space outside it.
    function [7:0] str_char;
        input [8*MAXLEN-1:0] str;
        input [5:0]          len;
        input [5:0]          start;
        input [5:0]          at;
        reg   [5:0]          n;
        begin
            if (at >= start && at < start + len) begin
                n = len - 6'd1 - (at - start);
                str_char = str[n[2:0] * 8 +: 8];
            end else begin
                str_char = " ";
            end
        end
    endfunction

    function [7:0] digit;
        input [3:0] d;
        digit = {4'h3, d};           // ASCII '0'..'9'.
    endfunction

    // Message window.
    wire box_area = (col >= 6'd14) && (col < 6'd26) && (row >= 5'd11) && (row < 5'd19);

    always @* begin
        ch         = " ";
        ch_color   = GREY;
        in_msg_box = box_area && (game_title || game_over);

        if (in_msg_box) begin
            if (game_over) begin
                case (row)
                    5'd12: begin
                        ch = str_char("YOU LOSE", 8, 16, col);
                        ch_color = RED;
                    end
                    5'd15: ch = str_char("PUSH", 4, 18, col);
                    5'd17: begin
                        ch = str_char("NEW GAME", 8, 16, col);
                        ch_color = YELLOW;
                    end
                    default: ;
                endcase
            end else begin
                case (row)
                    5'd12: begin
                        ch = str_char("TETRIS", 6, 17, col);
                        ch_color = CYAN;
                    end
                    5'd15: ch = str_char("PUSH", 4, 18, col);
                    5'd17: begin
                        ch = str_char("NEW GAME", 8, 16, col);
                        ch_color = YELLOW;
                    end
                    default: ;
                endcase
            end
        end else if (col < 6'd13) begin
            // Left panel.
            case (row)
                5'd3: begin
                    // TETRIS appears as one colour per letter :)
                    ch = str_char("TETRIS", 6, 3, col);
                    case (col)
                        6'd3: ch_color = RED;
                        6'd4: ch_color = ORANGE;
                        6'd5: ch_color = YELLOW;
                        6'd6: ch_color = GREEN;
                        6'd7: ch_color = CYAN;
                        default: ch_color = PURPLE;
                    endcase
                end
                5'd17: begin
                    ch = str_char("KEYS", 4, 2, col);
                    ch_color = CYAN;
                end
                5'd19: begin
                    ch = str_char("LEFT", 4, 2, col);
                    ch_color = key_held[0] ? YELLOW : GREY;
                end
                5'd21: begin
                    ch = str_char("RIGHT", 5, 2, col);
                    ch_color = key_held[1] ? YELLOW : GREY;
                end
                5'd23: begin
                    ch = str_char("ROTATE", 6, 2, col);
                    ch_color = key_held[2] ? YELLOW : GREY;
                end
                5'd25: begin
                    ch = str_char("DROP", 4, 2, col);
                    ch_color = key_held[3] ? YELLOW : GREY;
                end
                5'd27: begin
                    ch = str_char("NEW GAME", 8, 2, col);
                    ch_color = key_held[4] ? YELLOW : GREY;
                end
                default: ;
            endcase
        end else if (col >= 6'd27) begin
            // Right panel.
            case (row)
                5'd3: begin
                    ch = str_char("SCORE", 5, 28, col);
                    ch_color = CYAN;
                end
                5'd5:
                    case (col)
                        6'd28: ch = digit(score_bcd[23:20]);
                        6'd29: ch = digit(score_bcd[19:16]);
                        6'd30: ch = digit(score_bcd[15:12]);
                        6'd31: ch = digit(score_bcd[11:8]);
                        6'd32: ch = digit(score_bcd[7:4]);
                        6'd33: ch = digit(score_bcd[3:0]);
                        default: ;
                    endcase
                5'd7: begin
                    ch = str_char("LINES", 5, 28, col);
                    ch_color = CYAN;
                end
                5'd9:
                    case (col)
                        6'd28: ch = digit(lines_bcd[11:8]);
                        6'd29: ch = digit(lines_bcd[7:4]);
                        6'd30: ch = digit(lines_bcd[3:0]);
                        default: ;
                    endcase
                5'd11: begin
                    ch = str_char("LEVEL", 5, 28, col);
                    ch_color = CYAN;
                end
                5'd13:
                    case (col)
                        6'd28: ch = digit(level_bcd[7:4]);
                        6'd29: ch = digit(level_bcd[3:0]);
                        default: ;
                    endcase
                5'd15: begin
                    ch = str_char("NEXT", 4, 29, col);
                    ch_color = CYAN;
                end
                default: ;
            endcase
        end
    end

endmodule