`timescale 1ns / 1ps
module reset_sync(

    //Clock is used by modules being reset
    input logic slow_clk,

    //Active-High reset request
    input logic reset,

    //Reset signal for modules running on slow_clk
    output logic slow_reset

);

    //Registers that control when slow_reset is released 
    logic reset_stage1;
    logic reset_stage2;

    //Stops runs when:
    //    1. slow_clk has increasing edge
    //      2. reset changes from 0 to 1
    always_ff @(posedge slow_clk or posedge reset) begin

        //If reset is active, assert both stages

        if(reset) begin
            reset_stage1 <= 1'b1;
            reset_stage2 <= 1'b1;
        end

        //After reset goes low, release it in stages
        
        else begin

            //For first slow-clock edge after reset
            //  stage 1 becomes 0

            reset_stage1 <= 1'b0;

            //Stage 2 recives the previous value of stage 1
            //Stayes high for first edge and low on Second

            reset_stage2 <= reset_stage1;
        end
    end

    //Second stage is the reset used by slow-clock module
    
    assign slow_reset = reset_stage2;

endmodule