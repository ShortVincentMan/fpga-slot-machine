`timescale 1ns / 1ps
// generate and latch a step target for each reel
// Make it so that the numbers are random throughout the board

module random_steps(

    input logic clk, //100 MHz board clock (was slow_clk)
    input logic reset, //Active-high reset

    output logic [5:0] step_target //Value from 28 to 38

);

    //8-Bit linear shift register

    logic [7:0] lfsr;

    logic feedback;

    //Feedback comes from selected bits of the lfsr (Linear Feedback Shift Register)
    //  Bits that change in a predictable pattern every time the clock ticks.

    assign feedback = lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3];


    //Update the LFSR on every rising edge of the board clock.
    //It runs millions of times per second, so the value caught when
    //the player presses the button is effectively random.

    always_ff @(posedge clk) begin
        if(reset) begin
            //The starting value must not be zero
            lfsr <= 8'b0000_0001;
        end
        else begin
            lfsr <= {lfsr[6:0], feedback};
        end
    end

    //Convert the LFSR value to a number from 28-38
    //lfsr % 11 produces a value from 0-10
    //Adding 28 changes the range to 28-38

    always_comb begin 
        step_target = 6'd28 + (lfsr % 11);
    end
endmodule