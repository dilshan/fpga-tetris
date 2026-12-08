module audio_top (
    input  wire clk,
    input  wire rst_n,
    input  wire [4:0] key_held,

    output wire dac_bck,
    output wire dac_ws,
    output wire dac_din,
    output reg  amp_en
);

    wire        sample_tick;

    reg [12:0] increment;

    always @* begin
        if      (key_held[0]) increment = 13'd2343;   // A4, 440 Hz
        else if (key_held[1]) increment = 13'd2787;   // C5
        else if (key_held[2]) increment = 13'd3511;   // E5
        else if (key_held[3]) increment = 13'd4176;   // G5
        else if (key_held[4]) increment = 13'd5574;   // C6
        else                  increment = 13'd0;      // Silent.
    end

    reg [17:0]        phase;
    reg signed [15:0] tone;

    always @(posedge clk) begin
        if (!rst_n) begin
            phase <= 18'd0;
            tone <= 16'sd0;
        end else if (sample_tick) begin
            phase <= phase + {5'd0, increment};
            if (increment == 13'd0)
                tone <= 16'sd0;
            else
                tone <= phase[17] ? -16'sd3000 : 16'sd3000;
        end
    end

    pt8211_tx u_dac (
        .clk         (clk),
        .rst_n       (rst_n),
        .sample      (tone),
        .sample_tick (sample_tick),
        .dac_bck     (dac_bck),
        .dac_ws      (dac_ws),
        .dac_din     (dac_din)
    );

    always @(posedge clk)
        amp_en <= rst_n;

endmodule