`timescale 1ns / 1ps
// four stored digits, manual increments, active reel movement, completion signal
// Have it so that it is moving one at a time like a normal slot machine
// 

module reel_engine (

    input logic clk,        //100 MHz board clock (was slow_clk)
    input logic reset,

    //One-clock pulse from timing_enables, 10 times a second.
    //A spinning reel moves one step only on clocks where this is 1.
    input logic spin_tick,

    //1 when manual setup (S1-S4) is allowed, i.e. the FSM is not busy
    input logic setup_enable,

    //Setup Inputs

    //The FSM should allow setup only while game is not runing 

    //One cycle increment request for each reel

    //setup_increment[0] controls reel 0.
    //setup_increment[1] controls reel 1.
    //setup_increment[2] controls reel 2.
    //setup_increment[3] controls reel 3.

    input logic [3:0] setup_increment,

    //Spin inputs from FSM and random generator

    //Start one selected reel
    input logic start_reel,

    //Selects reel 0, 1, 2, or 3.
    input logic [1:0] reel_select,

    //Number of steps to take during Spin
    input logic [5:0] step_target,

    //OUTPUTS

    //Four digits, each capable of holding value 0-9
    output logic [3:0] reel_0,
    output logic [3:0] reel_1,
    output logic [3:0] reel_2,
    output logic [3:0] reel_3,

    //High while a reel is spinning
    output logic busy,

    //High for one clock cycle when a reel finishes
    output logic reel_done

);

    //Records which reel is currently spinning 
    logic [1:0] active_reel;

    //Counts how many steps have been completed 
    logic [5:0] step_count;

    //Holds selected target for current reel
    logic[5:0] target_count;


    //REEL STATE AND COUNTER LOGIC 

    always_ff @(posedge clk) begin
        if(reset) begin
            reel_0 <= 4'd0;
            reel_1 <= 4'd0;
            reel_2 <= 4'd0;
            reel_3 <= 4'd0;

            active_reel <= 2'd0;
            step_count <= 6'd0;
            target_count <= 6'd0;
            busy <= 1'b0;
            reel_done <= 1'b0;
        
        end
        else begin

            //Unless reel finishes on clock edge,
            // reel_done returns 0
            reel_done <= 1'b0;

            //IF REEL IS SPINNING, MOVE One

            if(busy) begin 
              if(spin_tick) begin   //only step on a spin tick
                case(active_reel)

                    2'd0: begin
                        if (reel_0 == 4'd9)
                            reel_0 <= 4'd0;
                        
                        else 
                            reel_0 <= reel_0 + 1'b1;
                    end

                    2'd1: begin
                        if (reel_1 == 4'd9)
                            reel_1 <= 4'd0;
                        
                        else 
                            reel_1 <= reel_1 + 1'b1;
                    end

                    2'd2: begin
                        if (reel_2 == 4'd9)
                            reel_2 <= 4'd0;
                        
                        else 
                            reel_2 <= reel_2 + 1'b1;
                    end

                     2'd3: begin
                        if (reel_3 == 4'd9)
                            reel_3 <= 4'd0;
                        
                        else 
                            reel_3 <= reel_3 + 1'b1;
                    end

                endcase 

                //This edge finishes one step
                if(step_count == target_count - 1'b1) begin

                    //The target number of steps is completed
                    busy <= 1'b0;
                    reel_done <= 1'b1;

                    step_count <= 6'd0;
                end
                else begin
                    step_count <= step_count + 1'b1;
                end 
              end
            end

            //Start Spinning A Reel When Board Is Idle

            else if(start_reel) begin

                active_reel <= reel_select;
                target_count <= step_target;
                step_count <= 6'd0;

                busy <= 1'b1;
            end

            //Allow Manual Setup While Reel Is Not Spinning 

            else if(setup_enable) begin
                
                if(setup_increment[0]) begin
                    if(reel_0 == 4'd9)
                        reel_0 <= 4'd0;
                    else
                        reel_0 <= reel_0 + 1'b1;
                end

                if(setup_increment[1]) begin
                    if(reel_1 == 4'd9)
                        reel_1 <= 4'd0;
                    else
                        reel_1 <= reel_1 + 1'b1;
                end

                if(setup_increment[2]) begin
                    if(reel_2 == 4'd9)
                        reel_2 <= 4'd0;
                    else
                        reel_2 <= reel_2 + 1'b1;
                end

                if(setup_increment[3]) begin
                    if(reel_3 == 4'd9)
                        reel_3 <= 4'd0;
                    else
                        reel_3 <= reel_3 + 1'b1;
                end
            end
        end
    end
endmodule
