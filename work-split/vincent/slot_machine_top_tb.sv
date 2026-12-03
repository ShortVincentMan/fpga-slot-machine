//=============================================================================
// slot_machine_top_tb.sv
// Whole-system testbench: all 8 modules wired together by slot_machine_top.
// CLOCK_HZ is shrunk to 4000 so a full 4-reel spin takes ~70k clocks
// instead of ~16 seconds of real time. Every 10 Hz / 4 Hz rate scales with it.
//
// Run:  iverilog -g2012 -o tb work-split/*/*.sv && vvp tb
//=============================================================================
`timescale 1ns/1ps

module slot_machine_top_tb;

    logic clk = 0, btnC = 0, btnU = 0;
    logic [15:0] sw = 0;
    logic [15:0] led;
    logic [6:0] seg;
    logic dp;
    logic [3:0] an;

    slot_machine_top #(.CLOCK_HZ(4000), .DEBOUNCE(4)) dut (.*);

    always #5 clk = ~clk;

    int errors = 0;
    task automatic check(input bit ok, input string msg);
        if (ok) $display("PASS  %s", msg);
        else begin $display("FAIL  %s", msg); errors++; end
    endtask

    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // flip a switch up then down (one increment for S1-S4)
    task automatic flip(input int i);
        sw[i] = 1; wait_clks(20);
        sw[i] = 0; wait_clks(20);
    endtask

    task automatic press_spin();
        btnC = 1; wait_clks(20);
        btnC = 0; wait_clks(20);
    endtask

    // wait for the spin to finish (FSM leaves SPINNING/STOPPING/CHECK)
    task automatic wait_spin_done();
        wait (dut.busy == 1);
        wait (dut.busy == 0);
        wait_clks(5);
    endtask

    // decode what the display shows on one digit position (3 = leftmost)
    function automatic int seg_to_int(input logic [6:0] s);
        case (s)
            7'b1000000: return 0; 7'b1111001: return 1; 7'b0100100: return 2;
            7'b0110000: return 3; 7'b0011001: return 4; 7'b0010010: return 5;
            7'b0000010: return 6; 7'b1111000: return 7; 7'b0000000: return 8;
            7'b0010000: return 9; default:    return -1;
        endcase
    endfunction

    function automatic int shown(input int pos);
        // the display scans every clock at this CLOCK_HZ; read the cached value
        return shown_digit[pos];
    endfunction

    int shown_digit [4];
    always @(posedge clk) begin
        #1;
        case (an)
            4'b1110: shown_digit[0] = seg_to_int(seg);
            4'b1101: shown_digit[1] = seg_to_int(seg);
            4'b1011: shown_digit[2] = seg_to_int(seg);
            4'b0111: shown_digit[3] = seg_to_int(seg);
            default: ;
        endcase
    end

    // record the order the reels are started in, and blanking per digit
    int start_order [$];
    int blanked_left = 0;
    always @(posedge clk) begin
        if (dut.load_steps) start_order.push_back(dut.active_reel);
        if (dut.blank[3]) blanked_left++;
    end

    // count win/lose pulses
    int wins = 0, loses = 0;
    always @(posedge clk) begin
        if (dut.win_pulse) wins++;
        if (dut.lose_pulse) loses++;
    end

    int need, seen_on, seen_off;

    initial begin
        // ---- power on, S0 = 0 ----
        wait_clks(50);
        check(dut.credits == 10, "TC1 power-on reset: credits = 10 without pressing btnU");
        check(dut.reels == 16'h0000, "TC1 S0=0: reels 0000");

        // ---- S0 = 1, set reel 0 (leftmost) to 7 with S1 ----
        sw[0] = 1; wait_clks(10);
        repeat (7) flip(1);
        flip(4);                              // reel 3 -> 1
        wait_clks(10);
        check(dut.reels == 16'h7001, "TC2 S1 x7 and S4 x1 give 7001");
        check(shown(3) == 7 && shown(0) == 1, "TC2 display: 7 on the LEFT digit, 1 on the right");

        // ---- normal spin ----
        start_order.delete();
        press_spin();
        btnC = 1; wait_clks(20); btnC = 0;    // extra press mid-spin
        flip(2);                              // S2 during the spin must be ignored
        wait_spin_done();
        check(start_order.size() == 4 && start_order[0] == 0 && start_order[1] == 1
              && start_order[2] == 2 && start_order[3] == 3,
              "TC3 reels start left to right, once each (start pulse not missed)");
        check(blanked_left > 0, "TC3 stopped leftmost reel blinks");
        check(loses + wins == 1, "TC3 exactly one result per spin (extra press ignored)");
        check(dut.credits == (wins ? 20 : 9), $sformatf("TC3 credits after spin = %0d", dut.credits));
        $display("      reels after random spin: %h", dut.reels);

        // ---- S5 shows credits ----
        sw[5] = 1; wait_clks(20);
        check(shown(3) == 0 && shown(2) == 0 && shown(1) == 0 && shown(0) == 9,
              "TC4 S5 shows credits 0009");
        sw[5] = 0; wait_clks(20);

        // ---- demo mode: set 7777, spin, guaranteed jackpot ----
        for (int r = 0; r < 4; r++) begin
            need = (7 - dut.reels[15 - 4*r -: 4] + 10) % 10;
            repeat (need) flip(r + 1);
        end
        wait_clks(10);
        check(dut.reels == 16'h7777, "TC5 reels set to 7777 with S1-S4");
        sw[15] = 1; wait_clks(10);
        press_spin();
        wait (dut.jackpot == 1);
        wait_clks(10);
        check(dut.reels == 16'h7777, "TC5 demo spin lands on 7777");
        check(dut.credits == 18, "TC5 win doubles credits 9 -> 18");
        wait_clks(3000);
        check(led == 16'hFFFF || led == 16'h0000, "TC5 LEDs all together");
        begin
            seen_on = 0; seen_off = 0;
            repeat (5000) begin @(posedge clk); if (led == 16'hFFFF) seen_on++; else seen_off++; end
            check(seen_on > 0 && seen_off > 0, "TC5 LEDs blink after jackpot");
        end

        // ---- S0 = 0: reels and LEDs clear, credits kept ----
        sw[0] = 0; sw[15] = 0; wait_clks(20);
        check(led == 16'h0000, "TC6 S0=0 turns LEDs off");
        check(dut.reels == 16'h0000, "TC6 S0=0 resets reels to 0000");
        check(dut.credits == 18, "TC6 S0=0 keeps credits (18)");

        // ---- btnU: full reset ----
        btnU = 1; wait_clks(10); btnU = 0; wait_clks(10);
        check(dut.credits == 10, "TC7 btnU resets credits to 10");

        $display("");
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

    initial begin
        #200ms;
        $display("TIMEOUT");
        $finish;
    end

endmodule
