module player_movement (
    input  wire       clk,
    input  wire       rst,        // Active-high reset
    input  wire       frame_tick,
    input  wire       playing,
    input  wire       alive,
    input  wire       blocking,
	 input  wire [1:0] atk_type,
    input  wire       is_p2,
    input  wire       k_up, k_down, k_left, k_right,
    output reg  [9:0] x,
    output reg  [9:0] y,
    output wire [9:0] top_y,
    output reg        facing_r,
    output reg        grounded,
    output reg        crouch
);
    localparam FLOOR_Y  = 10'd430;
    localparam P_WIDTH  = 10'd60;
    localparam P_HEIGHT = 10'd100;
    localparam CROUCH_H = 10'd50;
    localparam MOVE_SPD = 10'd4;
    localparam JUMP_VEL = -7'sd15;

    reg signed [6:0] vy;
    wire signed [10:0] next_y = $signed({1'b0, y}) + vy;

    assign top_y = crouch ? (y + CROUCH_H) : y;

    always @(posedge clk) begin
        if (rst) begin
            x        <= is_p2 ? 10'd530 : 10'd50;
            y        <= FLOOR_Y - P_HEIGHT;
            vy       <= 7'sd0;
            grounded <= 1'b1;
            crouch   <= 1'b0;
            facing_r <= ~is_p2;
        end else if (frame_tick && playing && alive) begin
            // Walk left / right
            if (!blocking && !crouch) begin
                if (k_left && !k_right) begin
                    facing_r <= 1'b0;
                    x <= (x > MOVE_SPD) ? (x - MOVE_SPD) : 10'd0;
                end else if (k_right && !k_left) begin
                    facing_r <= 1'b1;
                    x <= (x + P_WIDTH + MOVE_SPD < 10'd640) ? (x + MOVE_SPD) : (10'd640 - P_WIDTH);
                end
            end

            // Crouch
            crouch <= (k_down && grounded && !blocking && atk_type == 2'd0);

            // Jump & gravity
            if (k_up && grounded && !blocking) begin
                vy       <= JUMP_VEL;
                grounded <= 1'b0;
            end else if (next_y + $signed({1'b0, P_HEIGHT}) >= $signed({1'b0, FLOOR_Y})) begin
                y        <= FLOOR_Y - P_HEIGHT;
                vy       <= 7'sd0;
                grounded <= 1'b1;
            end else begin
                y  <= next_y[9:0];
                vy <= vy + 7'sd1;
            end
        end
    end
endmodule