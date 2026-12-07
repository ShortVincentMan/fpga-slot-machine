`timescale 1ns / 1ps
module led_controller #(
    // Basys 3 onboard clock is normally 100 MHz.
    parameter integer CLOCK_FREQ = 100_000_000,

    // Steps of the jackpot sweep per second. Each step lights one more
    // LED (LD0 first, LD15 last), then all go dark and it starts over.
    // 16 steps + 1 dark step at 16 per second is about one sweep per second.
    parameter integer STEP_RATE = 16
)(
    input  logic        clk,
    input  logic        reset,

    // High when the FSM detects a jackpot.
    input  logic        jackpot,

    output logic [15:0] leds
);

    localparam integer BLINK_LIMIT = CLOCK_FREQ / STEP_RATE;

    localparam integer COUNTER_WIDTH =
        (BLINK_LIMIT <= 1) ? 1 : $clog2(BLINK_LIMIT);

    logic [COUNTER_WIDTH-1:0] blink_counter;
    logic jackpot_active;
    logic [4:0] lit;     // how many LEDs are on right now, 0-16

    always_ff @(posedge clk) begin
        if (reset) begin
            jackpot_active <= 1'b0;
            blink_counter  <= '0;
            lit            <= 5'd0;
        end
        else if (!jackpot_active) begin
            blink_counter <= '0;
            lit           <= 5'd0;

            if (jackpot) begin
                jackpot_active <= 1'b1;
                lit            <= 5'd1;
            end
        end
        else begin
            if (blink_counter == BLINK_LIMIT - 1) begin
                blink_counter <= '0;
                lit           <= (lit == 5'd16) ? 5'd0 : lit + 5'd1;
            end
            else begin
                blink_counter <= blink_counter + 1'b1;
            end
        end
    end

    // After a jackpot the LEDs fill up one at a time, right to left
    // (LD0 ... LD15), then clear and repeat until reset.
    always_comb begin
        if (jackpot_active)
            leds = ~(16'hFFFF << lit);
        else
            leds = 16'h0000;
    end

endmodule