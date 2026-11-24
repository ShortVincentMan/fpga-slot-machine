// fsm, active reel, spin acceptance, result handling

module jackpot_detector (
    input logic [15:0] digits,
    output logic jackpot
);

    assign jackpot = (digits == 16'h7777);

endmodule