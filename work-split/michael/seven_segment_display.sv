`timescale 1ns / 1ps
module seven_segment_display #(
    parameter integer CLOCK_FREQ = 100_000_000,

    // The scanner advances to another digit 4000 times per second.
    parameter integer SCAN_RATE = 4_000
)(
    input  logic        clk,
    input  logic        reset,

    // Four reel values. Each must be between 0 and 9.
    input  logic [3:0]  reel0,  // Rightmost digit
    input  logic [3:0]  reel1,
    input  logic [3:0]  reel2,
    input  logic [3:0]  reel3,  // Leftmost digit

    input  logic [13:0] credits,

    // Connect to switch S5.
    input  logic        show_credits_switch,

    // High while a spin is in progress.
    input  logic        spin_active,

    // A 1 blanks the corresponding reel digit.
    // The game logic controls when each bit is 1 or 0 for blinking.
    input  logic [3:0]  blank_reels,

    // Basys 3 active-low outputs.
    // Segment order: {g, f, e, d, c, b, a}
    output logic [6:0]  seg,

    // an[0] selects the rightmost digit.
    output logic [3:0]  an,

    // Decimal point: 1 = off on Basys 3.
    output logic        dp
);

    localparam integer SCAN_LIMIT = CLOCK_FREQ / SCAN_RATE;

    localparam integer COUNTER_WIDTH =
        (SCAN_LIMIT <= 1) ? 1 : $clog2(SCAN_LIMIT);

    logic [COUNTER_WIDTH-1:0] scan_counter;
    logic [1:0] digit_select;

    logic [3:0] digit0;
    logic [3:0] digit1;
    logic [3:0] digit2;
    logic [3:0] digit3;

    logic [3:0] selected_digit;
    logic show_credits;

    // ------------------------------------------------------------
    // Scan timing
    // ------------------------------------------------------------

    always_ff @(posedge clk) begin
        if (reset) begin
            scan_counter <= '0;
            digit_select <= 2'd0;
        end
        else if (scan_counter == SCAN_LIMIT - 1) begin
            scan_counter <= '0;
            digit_select <= digit_select + 2'd1;
        end
        else begin
            scan_counter <= scan_counter + 1'b1;
        end
    end

    // ------------------------------------------------------------
    // Select reel display or credit display
    //
    // Credits appear with leading zeros:
    // 10 credits displays as 0010.
    // ------------------------------------------------------------

    always_comb begin
        show_credits = show_credits_switch && !spin_active;

        if (show_credits) begin
            digit0 = credits % 10;
            digit1 = (credits / 10) % 10;
            digit2 = (credits / 100) % 10;
            digit3 = (credits / 1000) % 10;
        end
        else begin
            digit0 = reel0;
            digit1 = reel1;
            digit2 = reel2;
            digit3 = reel3;
        end
    end

    // ------------------------------------------------------------
    // Select one display position
    // ------------------------------------------------------------

    always_comb begin
        an = 4'b1111;
        selected_digit = 4'd0;

        case (digit_select)
            2'd0: begin
                an = 4'b1110;
                selected_digit = digit0;
            end

            2'd1: begin
                an = 4'b1101;
                selected_digit = digit1;
            end

            2'd2: begin
                an = 4'b1011;
                selected_digit = digit2;
            end

            2'd3: begin
                an = 4'b0111;
                selected_digit = digit3;
            end

            default: begin
                an = 4'b1111;
                selected_digit = 4'd0;
            end
        endcase

        // Only blank reel digits, not the credit display.
        if (!show_credits && blank_reels[digit_select])
            an = 4'b1111;
    end

    // ------------------------------------------------------------
    // Seven-segment decoder
    //
    // Basys 3 segments are active-low:
    // 0 turns a segment on.
    // 1 turns a segment off.
    // ------------------------------------------------------------

    always_comb begin
        case (selected_digit)
            4'd0:    seg = 7'b1000000;
            4'd1:    seg = 7'b1111001;
            4'd2:    seg = 7'b0100100;
            4'd3:    seg = 7'b0110000;
            4'd4:    seg = 7'b0011001;
            4'd5:    seg = 7'b0010010;
            4'd6:    seg = 7'b0000010;
            4'd7:    seg = 7'b1111000;
            4'd8:    seg = 7'b0000000;
            4'd9:    seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end

    // Keep the decimal point turned off.
    assign dp = 1'b1;

endmodule