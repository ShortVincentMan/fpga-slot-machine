`timescale 1ns / 1ps
// generate reel/blink timing pulses 
// Use slow clock from Lab 5-8 and edit it so that it takes its time with each digit on the board

module timing_enables #(

    parameter int CLOCK_HZ = 100_000_000, //Clock Frequency 

    parameter int SPIN_TICK_HZ = 10, //Reel steps per second

    parameter int DISPLAY_TICK_HZ = 4_000, //Refreshses Per Second

    parameter int BLINK_TICK_HZ = 4 //Blink Timing Pulses Per Second

)(

    input logic clk, // 100 Mhz Board Clock
    input logic reset, //Activate-High reset

    output logic spin_tick, //One-Board-Clock-Cycle pulse, 10 per second, steps the reels
    output logic display_tick, //One-Board-Clock-Cycle 
    output logic blink_tick //One-Board-Clock Cyle 

);

    //Board clocks between spin ticks
    //(was a divided slow_clk; a one-clock enable pulse keeps the whole
    // design on the single 100 MHz clock so no FSM pulse is missed)
    localparam int SPIN_COUNT = CLOCK_HZ / SPIN_TICK_HZ;

    localparam int DISPLAY_COUNT = CLOCK_HZ / DISPLAY_TICK_HZ;

    localparam int BLINK_COUNT = CLOCK_HZ / BLINK_TICK_HZ;


    //Minimum width of 1 makes it so that 0-width counter isnt needed
    localparam int SPIN_WIDTH = (SPIN_COUNT <= 1) ? 1 : $clog2(SPIN_COUNT);

    localparam int DISPLAY_WIDTH = (DISPLAY_COUNT <= 1) ? 1 : $clog2(DISPLAY_COUNT);

    localparam int BLINK_WIDTH = (BLINK_COUNT <= 1) ? 1 : $clog2(BLINK_COUNT);

    logic [SPIN_WIDTH - 1:0] spin_counter;
    logic [DISPLAY_WIDTH - 1:0] display_counter;
    logic [BLINK_WIDTH - 1:0] blink_counter;



    //Pulse for reel steps (same pattern as the other two ticks)

    always_ff @(posedge clk) begin

        if(reset) begin
            spin_counter <= '0;
            spin_tick <= 1'b0;
        end

        else if (spin_counter == SPIN_COUNT - 1) begin
            spin_counter <= '0;
            spin_tick <= 1'b1;
        end

        else begin
            spin_counter <= spin_counter + 1'b1;
            spin_tick <= 1'b0;
        end
    end

    //Pulse for display Refreshses

    always_ff @(posedge clk) begin

        if(reset) begin
            display_counter <= '0;
            display_tick <= 1'b0;
        end

        else if (display_counter == DISPLAY_COUNT - 1) begin
            display_counter <= '0;
            display_tick <= 1'b1;
        end

        else begin
            display_counter <= display_counter + 1'b1;
            display_tick <= 1'b0;
        end
    end

    //Pulse for blink timing 

    always_ff @(posedge clk) begin

        if(reset) begin
            blink_counter <= '0;
            blink_tick <= 1'b0;
        end

        else if (blink_counter == BLINK_COUNT - 1) begin
            blink_counter <= '0;
            blink_tick <= 1'b1;
        end

        else begin
            blink_counter <= blink_counter + 1'b1;
            blink_tick <= 1'b0;
        end
    end
endmodule 

