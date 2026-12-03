// connect modules and board ports
module slot_machine_top (
    input logic clk,
    input logic btnC,
    input logic btnU,
    input logic [5:0] sw,
    output logic [15:0] led,
    output logic [6:0] seg,
    output logic dp,
    output logic [3:0] an
);

// input_handler
logic game_en; // S0
logic spin_pulse; 
logic [3:0] inc_pulse; // S1-S4
logic show_credits //S5 and not busy

logic spin_tick, blink_tick, blink_phase;

logic spin_en, load_steps, win_pulse, lose_pulse, jackpot, busy;
logic [1:0] active_reel;
logic [3:0] blink_mask;
logic [2:0] state;

logic [5:0] steps;
logic [15:0] reels;
logic reel_done;
logic [15:0] credits_bcd;
logic credits_zero;


logic rst_meta, rst;
always_ff @(posedge clk) begin
        rst_meta <= btnU;
        rst <= rst_meta;
end

logic game_rest;
assign game_rest = rst | ~game_en;
logic [15:0] display_digits;
assign display_digits = show_credit ? credits_bcd : reels;

logic [3:0] blank;
assign blank = blink_phase ? blink_mask : 4'b0000;

input_handler u_input {
    .clk (clk),
    .rst (rst),
    .sw_raw (sw),
    .btnC_raw (btnC),
    .busy (busy),
    .game_en (game_en),
    .spin_pulse (spin_pulse),
    .inc_pulse (inc_pulse),
    .show_credits (show_credits)
};

game_controller #(.BLINK_TICKS(4)) u_fsm (
    .clk          (clk),
    .rst          (rst),
    .game_en      (game_en),
    .spin_pulse   (spin_pulse),
    .reel_done    (reel_done),
    .reels        (reels),
    .blink_tick   (blink_tick),
    .credits_zero (credits_zero),
    .spin_en      (spin_en),
    .active_reel  (active_reel),
    .load_steps   (load_steps),
    .blink_mask   (blink_mask),
    .win_pulse    (win_pulse),
    .lose_pulse   (lose_pulse),
    .jackpot      (jackpot),
    .busy         (busy),
    .state_out    (state)
);