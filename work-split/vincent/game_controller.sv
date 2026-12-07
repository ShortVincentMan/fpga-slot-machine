`timescale 1ns / 1ps
// fsm, active reel, spin acceptance, result handling

module jackpot_detector (
    input logic [15:0] digits,
    output logic jackpot
);

    assign jackpot = (digits == 16'h7777);

endmodule

module game_controller #(parameter int BLINK_TICKS = 4) (
    input logic clk,
    input logic rst,
    input logic game_en,
    // from input_handler
    input logic spin_pulse,
    input logic check_pulse,   // btnD (demo mode): score the digits now, no spin
    // from win_checker
    input logic prize_win,     // a smaller win case (credits added)
    input logic push_win,      // one pair: no credits won or lost
    // from reel_engine
    input logic reel_done,
    input logic [15:0] reels,
    // from timing_enables
    input logic blink_tick,
    // from credit_tracker
    input logic credits_zero,
    // to reel_engine
    output logic spin_en,
    output logic [1:0] active_reel,
    output logic load_steps,
    // to seven_segment_display
    output logic [3:0] blink_mask,
    // to credit_tracker
    output logic win_pulse,    // jackpot: credits double
    output logic prize_pulse,  // smaller win: credits + prize
    output logic lose_pulse,
    // to led_controller
    output logic jackpot,
    // to input_handler/mux
    output logic busy,
    // debug
    output logic [2:0] state_out
);

typedef enum logic [2:0] {
    IDLE = 3'd0,
    SPINNING = 3'd1,
    STOPPING = 3'd2,
    CHECK_RESULT = 3'd3,
    WIN = 3'd4,
    LOSE = 3'd5
} state_t;

state_t state, next_state;

//Blink Counter
localparam int BW = (BLINK_TICKS > 1) ? $clog2(BLINK_TICKS + 1) : 1;
logic [BW-1:0] blink_cnt;
logic [1:0] reel_idx;
logic is_jackpot;
logic last_reel;
logic blink_finished;

assign is_jackpot = (reels == 16'h7777); // the other win cases come from win_checker
assign last_reel = (reel_idx == 2'd3);
assign blink_finished = blink_tick && (blink_cnt == BW'(BLINK_TICKS - 1));

always_comb begin
    next_state = state;
    unique case (state)
        IDLE: if (spin_pulse && !credits_zero) next_state = SPINNING;
              else if (check_pulse) next_state = CHECK_RESULT;
        SPINNING: if (reel_done && !load_steps) next_state = STOPPING;
        STOPPING: if (blink_finished) begin
            if (last_reel) next_state = CHECK_RESULT;
            else next_state = SPINNING;
        end
        CHECK_RESULT: if (is_jackpot) next_state = WIN;
        else next_state = LOSE; // any non-jackpot result (prize, push or loss): one cycle, then IDLE
        WIN: next_state = WIN; // reset to play again
        LOSE: next_state = IDLE;
        default: next_state = IDLE;
    endcase
end

always_ff @(posedge clk) begin
    if (rst || !game_en) begin
        state <= IDLE;
        reel_idx <= 2'd0;
        blink_cnt <= '0;
        load_steps <= 1'b0;
        win_pulse <= 1'b0;
        prize_pulse <= 1'b0;
        lose_pulse <= 1'b0;
    end else begin
        state <= next_state;
        load_steps <= 1'b0;
        win_pulse <= 1'b0;
        prize_pulse <= 1'b0;
        lose_pulse <= 1'b0;

        if (state == IDLE && next_state == SPINNING) begin
            reel_idx <= 2'd0;
            load_steps <= 1'b1;
        end
        
        if (state == STOPPING && next_state == SPINNING) begin
            reel_idx <= reel_idx + 2'd1;
            load_steps <= 1'b1;
        end

        if (state == STOPPING) begin
            if (blink_finished) blink_cnt <= '0;
            else if (blink_tick) blink_cnt <= blink_cnt + 1'b1;
        end else begin
            blink_cnt <= '0;
        end
        if (state == CHECK_RESULT) begin
            win_pulse <= is_jackpot;
            prize_pulse <= !is_jackpot && prize_win;
            lose_pulse <= !is_jackpot && !prize_win && !push_win;
        end
    end
end

always_comb begin
    spin_en = (state == SPINNING);
    blink_mask = (state == STOPPING) ? (4'b1000 >> reel_idx) : 4'b0000;
    jackpot = (state == WIN);
    busy = (state == SPINNING) || (state == STOPPING) || (state == CHECK_RESULT);
end

assign active_reel = reel_idx;
assign state_out = state;

endmodule