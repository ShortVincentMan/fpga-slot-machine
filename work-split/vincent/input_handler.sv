`timescale 1ns / 1ps
// sync inputs; debounce controls; generate single activation pulses

module debounce #(parameter int N = 1_000_000) (
    input logic clk,
    input logic in,
    output logic out = 0
);
    logic s0 = 0;
    logic s1 = 0;
    logic [$clog2(N)-1:0] cnt = 0;
    always_ff @(posedge clk) begin
        s0 <= in;
        s1 <= s0;
        if (s1 == out)
        cnt <= 0;
        else if (cnt == N-1)
            begin
                out <= s1;
                cnt <= 0;
            end
        else
            cnt <= cnt + 1;
    end
endmodule

module input_handler #(parameter int DB = 1_000_000) (
    input logic clk,
    input logic [5:0] sw_raw,       // S0-S5 straight from the board
    input logic btnC_raw,           // center button straight from the board
    input logic btnD_raw,           // down button: check the digits (demo)
    input logic busy,               // from game_controller: spin in progress
    output logic game_en,           // S0 (synced)
    output logic spin_pulse,        // one clock pulse per center press
    output logic check_pulse,       // one clock pulse per down press
    output logic [3:0] inc_pulse,   // S1-S4: one pulse per flip up, blocked while busy
    output logic show_credits       // S5, blocked while busy
);
    logic btn_db;
    logic btn_prev = 0;
    logic chk_db;
    logic chk_prev = 0;
    logic [3:0] sw_db;
    logic [3:0] sw_prev = 0;
    debounce #(DB) u_btn (.clk(clk), .in(btnC_raw), .out(btn_db));
    debounce #(DB) u_chk (.clk(clk), .in(btnD_raw), .out(chk_db));
    for (genvar i = 0; i < 4; i++) begin : g_sw
        debounce #(DB) u_sw (.clk(clk), .in(sw_raw[i+1]), .out(sw_db[i]));
    end

    logic [1:0] s0_sync = 0;
    logic [1:0] s5_sync = 0;

    always_ff @(posedge clk) begin
        s0_sync <= {s0_sync[0], sw_raw[0]};
        s5_sync <= {s5_sync[0], sw_raw[5]};
        btn_prev <= btn_db;
        chk_prev <= chk_db;
        sw_prev <= sw_db;
    end

    assign spin_pulse = btn_db & ~btn_prev;
    assign check_pulse = chk_db & ~chk_prev;
    assign inc_pulse = (sw_db & ~sw_prev) & {4{~busy}};
    assign game_en = s0_sync[1];
    assign show_credits = s5_sync[1] & ~busy;
endmodule
