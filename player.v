module player (
    input  wire       clk,
    input  wire       rst,        // Active-high reset
    input  wire       frame_tick,
    input  wire       playing,
    input  wire       is_p2,
    input  wire       facing_r,   // Auto-facing from Kambat
    input  wire [7:0] keys,       // {up, down, left, right, punch, kick, spec, block}
    input  wire       hit_taken,
    input  wire [1:0] opp_atk,
    input  wire       hit_landed,
    output wire [9:0] x, y, top_y,
    output wire       blocking,
    output wire [6:0] hp,
    output wire [1:0] atk_type,
    output wire       atk_hit,
    output wire [5:0] blk_cd,
    output wire [9:0] ax1, ax2, ay1, ay2,
    output reg  [4:0] frame       // 0..30 sprite frame ID for ninja_rom
);
    localparam [3:0] S_IDLE   = 4'd0;
    localparam [3:0] S_WFWD   = 4'd1;
    localparam [3:0] S_WBACK  = 4'd2;
    localparam [3:0] S_JUMP   = 4'd3;
    localparam [3:0] S_PUNCH  = 4'd4;
    localparam [3:0] S_KICK   = 4'd5;
    localparam [3:0] S_CROUCH = 4'd6;
    localparam [3:0] S_BLOCK  = 4'd7;
    localparam [3:0] S_HURT   = 4'd8;
    localparam [3:0] S_CHURT  = 4'd9;
    localparam [3:0] S_SPEC   = 4'd10;

    wire grounded, crouch;
    wire alive = (hp > 0);

    player_movement u_move (
        .clk(clk), .rst(rst), .frame_tick(frame_tick),
        .playing(playing), .alive(alive), .blocking(blocking),
		  .atk_type(atk_type),
        .is_p2(is_p2),
        .k_up(keys[7]), .k_down(keys[6]), .k_left(keys[5]), .k_right(keys[4]),
        .x(x), .y(y), .top_y(top_y),
        .facing_r(), .grounded(grounded), .crouch(crouch)
    );

    player_attack u_attack (
        .clk(clk), .rst(rst), .frame_tick(frame_tick),
        .playing(playing), .alive(alive),
        .x(x), .y(y), .facing_r(facing_r),
        .grounded(grounded), .crouch(crouch),
        .k_punch(keys[3]), .k_kick(keys[2]), .k_spec(keys[1]), .k_block(keys[0]),
        .hit_landed(hit_landed),
        .blocking(blocking), .atk_type(atk_type),
        .atk_hit(atk_hit), .blk_cd(blk_cd),
        .ax1(ax1), .ax2(ax2), .ay1(ay1), .ay2(ay2)
    );

    player_health u_health (
        .clk(clk), .rst(rst), .frame_tick(frame_tick), .playing(playing),
        .hit_taken(hit_taken), .blocking(blocking), .opp_atk(opp_atk),
        .hp(hp)
    );

    // --- Animation Timing, State Reset & Hurt Recoil Timer ---
    reg [3:0] anim_state, prev_state;
    reg [3:0] anim_div;   // Advances animation every 12 frames
    reg [1:0] step4;      // 0..3 for 4-frame loops
    reg [1:0] step3;      // 0..2 for 3-frame loops
    reg       step2;      // 0..1 for 2-frame loops
    reg [4:0] hurt_timer; // Holds hurt pose for ~0.25s on unblocked hit
    reg [2:0] spec_div;
    reg [1:0] spec_step;  // 0 -> 1 -> 2 (holds at 2 until atk_type == 2'd0)

    // Directional walk detection relative to opponent
    wire moving_lr = keys[5] ^ keys[4];
    wire walk_fwd  = playing && alive && moving_lr && ((facing_r && keys[4]) || (!facing_r && keys[5]));
    wire walk_back = playing && alive && moving_lr && ((facing_r && keys[5]) || (!facing_r && keys[4]));

    always @(*) begin
        if (hurt_timer > 5'd0)     anim_state = crouch ? S_CHURT : S_HURT;
        else if (blocking)         anim_state = S_BLOCK;
        else if (atk_type == 2'd3) anim_state = S_SPEC;
        else if (atk_type == 2'd2) anim_state = S_KICK;
        else if (atk_type == 2'd1) anim_state = S_PUNCH;
        else if (!grounded)        anim_state = S_JUMP;
        else if (crouch)           anim_state = S_CROUCH;
        else if (walk_fwd)         anim_state = S_WFWD;
        else if (walk_back)        anim_state = S_WBACK;
        else                       anim_state = S_IDLE;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_state <= S_IDLE;
            anim_div   <= 4'd0;
            step4      <= 2'd0;
            step3      <= 2'd0;
            step2      <= 1'b0;
            hurt_timer <= 5'd0;
            spec_div   <= 3'd0;
            spec_step  <= 2'd0;
        end else if (frame_tick) begin
            prev_state <= anim_state;

            // Hurt timer
            if (playing && alive && hit_taken && !blocking)
                hurt_timer <= 5'd16;
            else if (hurt_timer > 5'd0)
                hurt_timer <= hurt_timer - 5'd1;

            if (anim_state != prev_state) begin
                // Reset counters when entering a new animation state
                anim_div  <= 4'd0;
                step4     <= 2'd0;
                step3     <= 2'd0;
                step2     <= 1'b0;
                spec_div  <= 3'd0;
                spec_step <= 2'd0;
            end else begin
                // Animation step divider
                if (anim_div == 4'd11) begin
                    anim_div <= 4'd0;
                    step4    <= step4 + 2'd1;
                    step3    <= (step3 == 2'd2) ? 2'd0 : (step3 + 2'd1);
                    step2    <= ~step2;
                end else begin
                    anim_div <= anim_div + 4'd1;
                end

                // One-shot special animation: plays 28 -> 29 -> 30, then holds 30
                if (anim_state == S_SPEC && spec_step < 2'd2) begin
                    if (spec_div == 3'd5) begin
                        spec_div  <= 3'd0;
                        spec_step <= spec_step + 2'd1;
                    end else begin
                        spec_div <= spec_div + 3'd1;
                    end
                end
            end
        end
    end

    // --- Animation Selector ---
    always @(*) begin
        case (anim_state)
            S_CHURT:  frame = 5'd24 + {4'b0, step2}; // CROUCH_HURT (24..25)
            S_HURT:   frame = 5'd26 + {4'b0, step2}; // HURT (26..27)
            S_BLOCK:  frame = 5'd23;                 // BLOCK (23)
            S_SPEC:   frame = 5'd28 + {3'b0, spec_step}; // SPECIAL (28..29, holds 30)
            S_KICK:   frame = 5'd18 + {3'b0, step3}; // KICK (18..20)
            S_PUNCH:  frame = 5'd15 + {3'b0, step3}; // PUNCH (15..17)
            S_JUMP:   frame = 5'd12 + {3'b0, step3}; // JUMP (12..14)
            S_CROUCH: frame = 5'd21 + {4'b0, step2}; // CROUCH (21..22)
            S_WFWD:   frame = 5'd4  + {3'b0, step4}; // WALK_FWD (4..7)
            S_WBACK:  frame = 5'd8  + {3'b0, step4}; // WALK_BACK (8..11)
            default:  frame = 5'd0  + {3'b0, step4}; // IDLE (0..3)
        endcase
    end
endmodule


