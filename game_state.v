module game_state (
    input  wire       clk,
    input  wire       rst,
    input  wire       frame_tick,
    input  wire       k_space,
    input  wire [6:0] p1_hp,
    input  wire [6:0] p2_hp,
    output reg  [1:0] state,
    output reg  [1:0] winner,
    output reg  [5:0] blink_cnt,
    output wire       playing,
    output wire       match_reset
);
    localparam STATE_MENU     = 2'd0;
    localparam STATE_PLAYING  = 2'd1;
    localparam STATE_GAMEOVER = 2'd2;

    reg [7:0] gameover_timer;

    assign playing     = (state == STATE_PLAYING);
    assign match_reset = (state == STATE_GAMEOVER) && k_space;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state          <= STATE_MENU;
            winner         <= 2'd0;
            gameover_timer <= 8'd0;
            blink_cnt      <= 6'd0;
        end else if (frame_tick) begin
            blink_cnt <= blink_cnt + 6'd1;
            case (state)
                STATE_MENU: begin
                    if (k_space) state <= STATE_PLAYING;
                end
                STATE_PLAYING: begin
                    if (p1_hp == 0 || p2_hp == 0) begin
                        winner <= (p1_hp == 0) ? 2'd2 : 2'd1;
                        if (gameover_timer >= 8'd120)
                            state <= STATE_GAMEOVER;
                        else
                            gameover_timer <= gameover_timer + 8'd1;
                    end
                end
                STATE_GAMEOVER: begin
                    if (k_space) begin
                        state          <= STATE_PLAYING;
                        gameover_timer <= 8'd0;
                        winner         <= 2'd0;
                    end
                end
                default: state <= STATE_MENU;
            endcase
        end
    end
endmodule