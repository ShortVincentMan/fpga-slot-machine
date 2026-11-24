// sync inputs; debounce controls; generate single activation pulses

module debounce #(parameter int N = 1_000_000) (
    input logic clk,
    input logic in,
    output logic out = 0
);
    logic s0 = 0,
    logic s1 = 0,
    always_ff @(posedge clk) begin
        s0 <= in;
        s1 <= s0;
        if (s1 == out)
        cnt <= 0;
        else if (cnt == N-1)
            begin
                out <= s1;
                cnt <= out;
            end
        else   
            cnt <= cnt + 1;
    end
endmodule

module input_handler #(parameter int DB = 1_000_000) (
    input logic clk,
    input logic btnC,
    input logic [5:0] sw,
    output logic spin_pulse,
    output logic [3:0] reel_step,
    output logic enable,
    output logic show_credit
);
    logic btn_db = 0;
    logic btn_prev = 0;
    logic [3:0] sw_db = 0;
    logic [3:0] sw_prev = 0;
    debounce #(DB) u_btn (.clk(clk), .in(btnC), .out(btn_db));
    for (genvar i = 0; i < 4; i++) begin : g_sw
        debounce #(DB) u_sw (.clk(clk), .in(sw[i+1]), .out(sw_db[i]));
    end

    logic [1:0] s0_sync = 0;
    logic [1:0] s5_sync = 0;

    always_ff @(posedge clk) begin
        s0_sync <= {s0_sync[0], sw[0]};
        s5_sync <= {s5_sync[0], sw[5]};
        btn_prev <= btn_db;
        sw_prev <= sw_db;
    end

    assign spin_pulse = btn_db & ~btn_prev;
    assign reel_step = sw_db & ~sw_prev;
    assign enable = s0_sync[1];
    assign show_credit = s5_sync[1];
endmodule