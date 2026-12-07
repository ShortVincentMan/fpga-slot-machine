`timescale 1ns / 1ps
module credit_tracker (
    input  logic        clk,
    input  logic        reset,

    // Each signal should be high for one clock cycle per result.
    input  logic        win_pulse,
    input  logic        loss_pulse,

    // Smaller wins (added for the extra win cases): add prize_amount credits.
    input  logic        prize_pulse,
    input  logic [5:0]  prize_amount,

    // Current credit balance, from 0 through 9999.
    output logic [13:0] credits
);

    always_ff @(posedge clk) begin
        if (reset) begin
            credits <= 14'd10;
        end
        else if (win_pulse) begin
            // Cap the balance at 9999 if doubling would overflow.
            if (credits > 14'd4999)
                credits <= 14'd9999;
            else
                credits <= credits * 2;
        end
        else if (prize_pulse) begin
            // Cap the balance at 9999.
            if (credits > 14'd9999 - prize_amount)
                credits <= 14'd9999;
            else
                credits <= credits + prize_amount;
        end
        else if (loss_pulse) begin
            // Do not let the balance go below zero.
            if (credits > 14'd0)
                credits <= credits - 14'd1;
        end
    end

endmodule