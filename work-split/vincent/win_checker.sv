`timescale 1ns / 1ps
// score the four reels: which win case it is and how many credits it pays
//
//   case             example   credits
//   JACKPOT          7777      x2, LEDs blink until reset
//   four of a kind   3333      +25
//   straight         1234/4321 +10
//   three of a kind  5545      +4
//   sandwich         7337      +3
//   two pair         1122/1212 +2
//   one pair         1190      0 (push: money back)
//   nothing          1357      -1
// Only the highest case counts (3333 is four of a kind, not also two pair).

module win_checker (
    input  logic [15:0] reels,      // reel 0 (leftmost) in [15:12]
    output logic jackpot,           // 7777
    output logic prize_win,         // one of the + cases above
    output logic [5:0] prize,       // credits added for that case
    output logic push_win,          // one pair
    output logic [2:0] tier         // 0 nothing ... 7 jackpot (for the LED bar)
);
    logic [3:0] a, b, c, d;         // a = leftmost
    assign {a, b, c, d} = reels;

    logic four, three, straight, sandwich, two_pair, pair;

    always_comb begin
        four     = (a == b) && (b == c) && (c == d);
        three    = !four && (((a == b) && (b == c)) || ((a == b) && (b == d)) ||
                             ((a == c) && (c == d)) || ((b == c) && (c == d)));
        straight = ((b == a + 4'd1) && (c == b + 4'd1) && (d == c + 4'd1)) ||
                   ((a == b + 4'd1) && (b == c + 4'd1) && (c == d + 4'd1));
        sandwich = (a == d) && (b == c) && (a != b);
        two_pair = ((a == b) && (c == d) && (a != c)) ||
                   ((a == c) && (b == d) && (a != b));
        pair     = (a == b) || (a == c) || (a == d) || (b == c) || (b == d) || (c == d);

        jackpot = (reels == 16'h7777);
        if      (jackpot)  begin tier = 3'd7; prize = 6'd0;  end
        else if (four)     begin tier = 3'd6; prize = 6'd25; end
        else if (straight) begin tier = 3'd5; prize = 6'd10; end
        else if (three)    begin tier = 3'd4; prize = 6'd4;  end
        else if (sandwich) begin tier = 3'd3; prize = 6'd3;  end
        else if (two_pair) begin tier = 3'd2; prize = 6'd2;  end
        else if (pair)     begin tier = 3'd1; prize = 6'd0;  end
        else               begin tier = 3'd0; prize = 6'd0;  end

        prize_win = (prize != 6'd0);
        push_win  = (tier == 3'd1);
    end
endmodule
