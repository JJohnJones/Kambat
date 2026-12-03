module player_health (
    input  wire       clk,
    input  wire       rst,        // Active-high reset
    input  wire       frame_tick,
    input  wire       playing,
    input  wire       hit_taken,
    input  wire       blocking,
    input  wire [1:0] opp_atk,
    output reg  [6:0] hp
);
    reg [6:0] dmg;

    always @(*) begin
        case (opp_atk)
            2'd1:    dmg = 7'd10; // Punch
            2'd2:    dmg = 7'd15; // Kick
            2'd3:    dmg = 7'd30; // Special
            default: dmg = 7'd0;
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            hp <= 7'd100;
        end else if (frame_tick && playing && hit_taken && !blocking) begin
            hp <= (hp > dmg) ? (hp - dmg) : 7'd0;
        end
    end
endmodule