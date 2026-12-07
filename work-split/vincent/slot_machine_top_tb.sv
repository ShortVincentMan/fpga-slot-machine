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

    logic clk = 0, btnC = 0, btnU = 0, btnD = 0;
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

    int need, seen_on, seen_off, c_before, bad;

    // ---- reference scorer, written differently from win_checker (counts
    // how often each digit appears) so the two can be cross-checked ----
    // returns the tier (0 nothing ... 7 jackpot)
    function automatic int ref_tier(input logic [15:0] v);
        int cnt [10];
        int d [4];
        int pairs, maxc;
        for (int i = 0; i < 10; i++) cnt[i] = 0;
        for (int i = 0; i < 4; i++) begin d[i] = v[15 - 4*i -: 4]; cnt[d[i]]++; end
        pairs = 0; maxc = 0;
        for (int i = 0; i < 10; i++) begin
            if (cnt[i] == 2) pairs++;
            if (cnt[i] > maxc) maxc = cnt[i];
        end
        if (v == 16'h7777)                                      return 7;
        if (maxc == 4)                                          return 6;
        if ((d[1]-d[0] == 1 && d[2]-d[1] == 1 && d[3]-d[2] == 1) ||
            (d[0]-d[1] == 1 && d[1]-d[2] == 1 && d[2]-d[3] == 1)) return 5;
        if (maxc == 3)                                          return 4;
        if (d[0] == d[3] && d[1] == d[2])                       return 3;
        if (pairs == 2)                                         return 2;
        if (pairs == 1)                                         return 1;
        return 0;
    endfunction

    // credit change for a non-jackpot result of each tier
    function automatic int tier_delta(input int t);
        case (t)
            6: return 25;  5: return 10;  4: return 4;
            3: return 3;   2: return 2;   1: return 0;
            default: return (t == 7) ? 0 : -1;
        endcase
    endfunction

    // standalone win_checker for the exhaustive test
    logic [15:0] ref_reels = 0;
    logic r_jack, r_prize_win, r_push;
    logic [5:0] r_prize;
    logic [2:0] r_tier;
    win_checker u_ref (.reels(ref_reels), .jackpot(r_jack), .prize_win(r_prize_win),
                       .prize(r_prize), .push_win(r_push), .tier(r_tier));

    // set all four reels to v with S1-S4
    task automatic set_reels(input logic [15:0] v);
        for (int r = 0; r < 4; r++) begin
            need = (v[15 - 4*r -: 4] - dut.reels[15 - 4*r -: 4] + 10) % 10;
            repeat (need) flip(r + 1);
        end
        wait_clks(10);
    endtask

    task automatic press_check();
        btnD = 1; wait_clks(20);
        btnD = 0; wait_clks(20);
    endtask

    // demo: set v, press btnD, check credits and the LED bar
    task automatic check_case(input logic [15:0] v, input string name);
        int t, delta;
        t = ref_tier(v); delta = tier_delta(t);
        set_reels(v);
        c_before = dut.credits;
        press_check();
        // watch the LEDs for a while: only the bar or all off, and the
        // bar must show up and also go dark (flashing)
        seen_on = 0; seen_off = 0; bad = 0;
        repeat (3000) begin
            @(posedge clk); #1;
            if (led == 16'h0000) seen_off++;
            else if (led == ~(16'hFFFF << (2 * t))) seen_on++;
            else bad++;
        end
        check(dut.reels == v && dut.credits == c_before + delta && bad == 0 &&
              seen_off > 0 && (t == 0 ? seen_on == 0 : seen_on > 0),
              $sformatf("TC8 btnD on %h (%s): credits %0d -> %0d, %0d LEDs flashing",
                        v, name, c_before, dut.credits, 2 * t));
    endtask

    initial begin
        // ---- every possible 4-digit result against the reference scorer ----
        bad = 0;
        for (int v = 0; v < 10000; v++) begin
            int t, delta;
            ref_reels = {4'(v / 1000), 4'((v / 100) % 10), 4'((v / 10) % 10), 4'(v % 10)};
            #1;
            t = ref_tier(ref_reels); delta = tier_delta(t);
            if (r_tier != t || r_jack != (t == 7) || r_push != (t == 1) ||
                (t != 7 && delta > 0 && (!r_prize_win || r_prize != delta)) ||
                (delta <= 0 && r_prize_win)) begin
                if (bad < 5) $display("      mismatch on %h: tier %0d, expected %0d", ref_reels, r_tier, t);
                bad++;
            end
        end
        check(bad == 0, "TC0 win_checker matches the reference on all 10,000 results");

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
        begin
            int t, delta;
            t = ref_tier(dut.reels); delta = tier_delta(t);
            check(dut.credits == (t == 7 ? 20 : 10 + delta),
                  $sformatf("TC3 random spin landed on %h, credits 10 -> %0d", dut.reels, dut.credits));
            check(wins + loses + (delta >= 0 && t != 7 ? 1 : 0) == 1,
                  "TC3 exactly one result per spin (extra press ignored)");
        end

        // ---- S5 shows credits ----
        sw[5] = 1; wait_clks(20);
        check(shown(3) * 1000 + shown(2) * 100 + shown(1) * 10 + shown(0) == dut.credits,
              $sformatf("TC4 S5 shows the credits (%0d)", dut.credits));
        sw[5] = 0; wait_clks(20);

        // ---- demo mode: set 7777, spin, guaranteed jackpot ----
        for (int r = 0; r < 4; r++) begin
            need = (7 - dut.reels[15 - 4*r -: 4] + 10) % 10;
            repeat (need) flip(r + 1);
        end
        wait_clks(10);
        check(dut.reels == 16'h7777, "TC5 reels set to 7777 with S1-S4");
        press_check();
        check(dut.jackpot == 0, "TC5 btnD does nothing while demo mode is off");
        sw[15] = 1; wait_clks(10);
        c_before = dut.credits;
        press_spin();
        wait (dut.jackpot == 1);
        wait_clks(10);
        check(dut.reels == 16'h7777, "TC5 demo spin lands on 7777");
        check(dut.credits == 2 * c_before, $sformatf("TC5 jackpot doubles credits %0d -> %0d", c_before, dut.credits));
        // LEDs must fill LD0 -> LD15 one at a time, clear, and start again
        begin
            int last, steps_ok, wraps, bad_pat;
            last = $countones(led); steps_ok = 0; wraps = 0; bad_pat = 0;
            repeat (12000) begin
                @(posedge clk); #1;
                if (led != ~(16'hFFFF << $countones(led))) bad_pat++;
                if ($countones(led) != last) begin
                    if ($countones(led) == last + 1) steps_ok++;
                    else if (last == 16 && led == 16'h0000) wraps++;
                    else bad_pat++;
                    last = $countones(led);
                end
            end
            check(bad_pat == 0 && steps_ok >= 16 && wraps >= 1,
                  $sformatf("TC5 jackpot LEDs light up in sequence and loop (%0d steps, %0d loops)", steps_ok, wraps));
        end

        // ---- S0 = 0: reels and LEDs clear, credits kept ----
        sw[0] = 0; sw[15] = 0; wait_clks(20);
        check(led == 16'h0000, "TC6 S0=0 turns LEDs off");
        check(dut.reels == 16'h0000, "TC6 S0=0 resets reels to 0000");
        check(dut.credits == 2 * c_before, "TC6 S0=0 keeps credits");

        // ---- btnU: full reset ----
        btnU = 1; wait_clks(10); btnU = 0; wait_clks(10);
        check(dut.credits == 10, "TC7 btnU resets credits to 10");

        // ---- demo mode: btnD scores whatever S1-S4 set, no spin ----
        sw[0] = 1; sw[15] = 1; wait_clks(10);
        check_case(16'h1357, "nothing, -1");
        check_case(16'h1190, "one pair, push");
        check_case(16'h1122, "two pair, +2");
        check_case(16'h1212, "two pair, +2");
        check_case(16'h7337, "sandwich, +3");
        check_case(16'h5545, "three of a kind, +4");
        check_case(16'h1234, "straight, +10");
        check_case(16'h4321, "straight, +10");
        check_case(16'h3333, "four of a kind, +25");
        set_reels(16'h7777);
        c_before = dut.credits;
        press_check();
        wait_clks(10);
        check(dut.jackpot && dut.credits == 2 * c_before,
              $sformatf("TC8 btnD on 7777: jackpot, credits %0d -> %0d", c_before, dut.credits));

        $display("");
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

    initial begin
        #500ms;
        $display("TIMEOUT");
        $finish;
    end

endmodule
