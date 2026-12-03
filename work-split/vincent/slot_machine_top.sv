// connect modules and board ports
module slot_machine_top #(
    // Defaults are for the real board. The testbench shrinks these so a
    // full spin simulates in a few seconds.
    parameter int CLOCK_HZ = 100_000_000,
    parameter int DEBOUNCE = 1_000_000      // 10 ms at 100 MHz
) (
    input logic clk,
    input logic btnC,          // spin
    input logic btnU,          // full reset (credits back to 10)
    input logic [15:0] sw,     // S0-S5 = sw[5:0], sw[15] = demo mode
    output logic [15:0] led,
    output logic [6:0] seg,
    output logic dp,
    output logic [3:0] an
);

// input_handler
logic game_en; // S0
logic spin_pulse;
logic [3:0] inc_pulse; // S1-S4
logic show_credits; //S5 and not busy

logic spin_tick, blink_tick, display_tick;
logic blink_phase;

logic spin_en, load_steps, win_pulse, lose_pulse, jackpot, busy;
logic [1:0] active_reel;
logic [3:0] blink_mask;
logic [2:0] state;

logic [5:0] rand_steps, steps;
logic [3:0] reel_0, reel_1, reel_2, reel_3;   // reel 0 = leftmost digit
logic [15:0] reels;
logic reel_busy, reel_done;
logic [13:0] credits;
logic credits_zero;


// Reset: btnU through two flip-flops, plus a short power-on reset so the
// credits start at 10 right after programming without pressing btnU.
logic rst_meta = 0, rst = 1;
logic [3:0] por_cnt = 0;
always_ff @(posedge clk) begin
        rst_meta <= btnU;
        if (por_cnt != 4'hF) por_cnt <= por_cnt + 1'b1;
        rst <= rst_meta | (por_cnt != 4'hF);
end

// S0 = 0 also resets the reels, the FSM and the LEDs (but NOT the credits)
logic game_rst;
assign game_rst = rst | ~game_en;

// blink_phase flips on every blink_tick, so a blinking digit is
// on for one tick and off for the next
always_ff @(posedge clk) begin
    if (rst) blink_phase <= 1'b0;
    else if (blink_tick) blink_phase <= ~blink_phase;
end

logic [3:0] blank;
assign blank = blink_phase ? blink_mask : 4'b0000;

assign reels = {reel_0, reel_1, reel_2, reel_3};
assign credits_zero = (credits == 14'd0);

// Demo mode (sw[15] up): every reel moves exactly 30 steps, which is a
// whole number of trips around 0-9, so the reels land where S1-S4 set
// them. Set 7777 with S1-S4, flip sw[15] up, spin = guaranteed jackpot.
logic [1:0] demo_sync = 0;
always_ff @(posedge clk) demo_sync <= {demo_sync[0], sw[15]};
assign steps = demo_sync[1] ? 6'd30 : rand_steps;

input_handler #(.DB(DEBOUNCE)) u_input (
    .clk (clk),
    .sw_raw (sw[5:0]),
    .btnC_raw (btnC),
    .busy (busy),
    .game_en (game_en),
    .spin_pulse (spin_pulse),
    .inc_pulse (inc_pulse),
    .show_credits (show_credits)
);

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

// Malik's modules
timing_enables #(.CLOCK_HZ(CLOCK_HZ)) u_timing (
    .clk          (clk),
    .reset        (rst),
    .spin_tick    (spin_tick),
    .display_tick (display_tick),   // not used: the display has its own scan counter
    .blink_tick   (blink_tick)
);

random_steps u_random (
    .clk         (clk),
    .reset       (rst),
    .step_target (rand_steps)
);

reel_engine u_reels (
    .clk             (clk),
    .reset           (game_rst),
    .spin_tick       (spin_tick),
    .setup_enable    (~busy),
    .setup_increment (inc_pulse),
    .start_reel      (load_steps),
    .reel_select     (active_reel),
    .step_target     (steps),
    .reel_0          (reel_0),
    .reel_1          (reel_1),
    .reel_2          (reel_2),
    .reel_3          (reel_3),
    .busy            (reel_busy),       // not needed: the FSM's busy covers it
    .reel_done       (reel_done)
);

// Michael's modules
credit_tracker u_credits (
    .clk        (clk),
    .reset      (rst),          // btnU only, so S0 = 0 keeps the balance
    .win_pulse  (win_pulse),
    .loss_pulse (lose_pulse),
    .credits    (credits)
);

// Michael's display counts reel0 as the RIGHTMOST digit, but our reel 0 is
// the leftmost, so the order is reversed here.
seven_segment_display #(.CLOCK_FREQ(CLOCK_HZ)) u_display (
    .clk                 (clk),
    .reset               (rst),
    .reel0               (reel_3),
    .reel1               (reel_2),
    .reel2               (reel_1),
    .reel3               (reel_0),
    .credits             (credits),
    .show_credits_switch (show_credits),
    .spin_active         (busy),
    .blank_reels         (blank),   // bit 3 = leftmost in both modules
    .seg                 (seg),
    .an                  (an),
    .dp                  (dp)
);

led_controller #(.CLOCK_FREQ(CLOCK_HZ)) u_leds (
    .clk     (clk),
    .reset   (game_rst),   // LEDs stop when S0 goes low or btnU is pressed
    .jackpot (jackpot),
    .leds    (led)
);

endmodule
