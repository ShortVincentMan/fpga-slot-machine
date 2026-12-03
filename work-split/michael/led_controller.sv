module led_controller #(
    // Basys 3 onboard clock is normally 100 MHz.
    parameter integer CLOCK_FREQ = 100_000_000,

    // Number of times the LEDs change state per second.
    // A value of 2 means 0.5 seconds on, 0.5 seconds off.
    parameter integer BLINK_RATE = 2
)(
    input  logic        clk,
    input  logic        reset,

    // High when the FSM detects a jackpot.
    input  logic        jackpot,

    output logic [15:0] leds
);

    localparam integer BLINK_LIMIT = CLOCK_FREQ / BLINK_RATE;

    localparam integer COUNTER_WIDTH =
        (BLINK_LIMIT <= 1) ? 1 : $clog2(BLINK_LIMIT);

    logic [COUNTER_WIDTH-1:0] blink_counter;
    logic jackpot_active;
    logic blink_on;

    always_ff @(posedge clk) begin
        if (reset) begin
            jackpot_active <= 1'b0;
            blink_counter  <= '0;
            blink_on       <= 1'b0;
        end
        else if (!jackpot_active) begin
            blink_counter <= '0;
            blink_on      <= 1'b0;

            if (jackpot) begin
                jackpot_active <= 1'b1;
                blink_on       <= 1'b1;
            end
        end
        else begin
            if (blink_counter == BLINK_LIMIT - 1) begin
                blink_counter <= '0;
                blink_on      <= ~blink_on;
            end
            else begin
                blink_counter <= blink_counter + 1'b1;
            end
        end
    end

    // All LEDs blink together after a jackpot.
    always_comb begin
        if (jackpot_active && blink_on)
            leds = 16'hFFFF;
        else
            leds = 16'h0000;
    end

endmodule