module player_attack (
    input  wire       clk,
    input  wire       rst,        // Active-high reset
    input  wire       frame_tick,
    input  wire       playing,
    input  wire       alive,
    input  wire [9:0] x, y,
    input  wire       facing_r,
    input  wire       grounded,
    input  wire       crouch,
    input  wire       k_punch, k_kick, k_spec, k_block,
    input  wire       hit_landed,
    output reg        blocking,
    output reg  [1:0] atk_type,
    output reg        atk_hit,
    output reg  [5:0] blk_cd,
    output reg  [9:0] ax1, ax2, ay1, ay2
);
    localparam P_WIDTH    = 10'd60;
    localparam PROJ_W     = 10'd32;
    localparam PROJ_H     = 10'd24;
    localparam PROJ_SPEED = 10'd8;  // Pixels per frame
    localparam BLK_MAX    = 8'd180; // 3 seconds @ 60 Hz
    localparam BLK_CD_T   = 6'd60;  // 1 second cooldown
    localparam SPECIAL_CD = 8'd120; // 2 seconds cooldown
    localparam ATK_NONE   = 2'd0;
    localparam ATK_PUNCH  = 2'd1;
    localparam ATK_KICK   = 2'd2;
    localparam ATK_SPEC   = 2'd3;


    reg [7:0] atk_timer;
    reg [7:0] blk_dur;
    reg [9:0] proj_x, proj_y;
    reg       proj_dir;
    reg  [7:0] special_cd;
	reg special_visible;


    // Hitbox lookup
    always @(*) begin
        case (atk_type)
            ATK_PUNCH: begin
                ax1 = facing_r ? (x + P_WIDTH) : ((x > 10'd75) ? (x - 10'd75) : 10'd0);
                ax2 = facing_r ? (x + P_WIDTH + 10'd75) : x;
                ay1 = y + 10'd10; ay2 = y + 10'd45;
            end
            ATK_KICK: begin
                ax1 = facing_r ? (x + P_WIDTH) : ((x > 10'd75) ? (x - 10'd75) : 10'd0);
                ax2 = facing_r ? (x + P_WIDTH + 10'd75) : x;
                ay1 = y + 10'd50; ay2 = y + 10'd83;
            end
            ATK_SPEC: begin
					 if (special_visible) begin
						  ax1 = proj_x;
						  ax2 = proj_x + PROJ_W;
						  ay1 = proj_y;
						  ay2 = proj_y + PROJ_H + 10'd15;
					 end else begin
						  ax1 = 10'd0;
						  ax2 = 10'd0;
						  ay1 = 10'd0;
						  ay2 = 10'd0;
					 end
				end
            default: begin
                ax1 = 10'd0; ax2 = 10'd0; ay1 = 10'd0; ay2 = 10'd0;
            end
        endcase
    end


    always @(posedge clk) begin
        if (rst) begin
            blocking  <= 1'b0;
            atk_type  <= ATK_NONE;
            atk_timer <= 8'd0;
            atk_hit   <= 1'b0;
            blk_dur   <= 8'd0;
            blk_cd    <= 6'd0;
            special_cd   <= SPECIAL_CD;
            proj_x    <= 10'd0;
            proj_y    <= 10'd0;
            proj_dir  <= 1'b1;
            special_visible <= 1'b0;
        end else if (frame_tick && playing && alive) begin
            // 3-second block timer + 1-second cooldown
            if (blk_cd > 0) begin
                blk_cd   <= blk_cd - 6'd1;
                blocking <= 1'b0;
            end else if (k_block && grounded && (atk_type == ATK_NONE)) begin
                if (blocking) begin
                    if (blk_dur >= BLK_MAX) begin
                        blocking <= 1'b0; blk_dur <= 8'd0; blk_cd <= BLK_CD_T;
                    end else begin
                        blk_dur <= blk_dur + 8'd1;
                    end
                end else begin
                    blocking <= 1'b1; blk_dur <= 8'd1;
                end
            end else if (blocking) begin
                blocking <= 1'b0; blk_dur <= 8'd0; blk_cd <= BLK_CD_T;
            end

            // Special attack cooldown
            if (special_cd < SPECIAL_CD) begin
                special_cd <= special_cd + 8'd1;
            end

            // Attacks & flying special projectile
            if (atk_type == ATK_SPEC) begin
                if (atk_timer > 0)
                    atk_timer <= atk_timer - 8'd1;
						  
                if (special_visible) begin
						 if (hit_landed ||
							  (proj_dir  && proj_x >= 10'd640 - PROJ_W - PROJ_SPEED) ||
							  (!proj_dir && proj_x <= PROJ_SPEED)) begin
							  atk_timer <= 8'd0;
							  atk_type <= ATK_NONE;
							  atk_hit  <= 1'b0;
							  special_cd <= 8'd0;
							  special_visible <= 1'b0;
						 end else begin
								proj_x <= proj_dir ? (proj_x + PROJ_SPEED) : (proj_x - PROJ_SPEED);
						 end
					 end
					 if (!special_visible && atk_timer <= 8'd155) begin //special attack delay
								special_visible <= 1'b1;
                end
            end else if (atk_timer > 0) begin
                atk_timer <= atk_timer - 8'd1;
                if (atk_timer == 8'd1) begin
                    atk_type <= ATK_NONE;
                    atk_hit  <= 1'b0;
                end
            end else if (grounded && !crouch && !blocking) begin
                if (k_punch) begin
                    atk_type  <= ATK_PUNCH;
                    atk_timer <= 8'd30;
                    atk_hit   <= 1'b0;
                end else if (k_kick) begin
                    atk_type  <= ATK_KICK;
                    atk_timer <= 8'd30;
                    atk_hit   <= 1'b0;
                end else if (k_spec && special_cd == SPECIAL_CD) begin
                    atk_type  <= ATK_SPEC;
                    atk_timer <= 8'd180;
                    atk_hit   <= 1'b0;
						  special_visible <= 1'b0;
                    proj_dir  <= facing_r;
                    proj_x    <= facing_r ? (x + P_WIDTH + 10'd10) : ((x > PROJ_W) ? (x - PROJ_W - 10'd10) : 10'd0);
                    proj_y    <= y - 10'd30;
                end
            end

            if (hit_landed && atk_type != ATK_SPEC) atk_hit <= 1'b1;
        end
    end
endmodule