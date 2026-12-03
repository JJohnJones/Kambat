module Kambat (
    input  wire       CLOCK_50,
    input  wire [3:0] KEY,
    input  wire       PS2_CLK,
    input  wire       PS2_DAT,
    output wire       VGA_BLANK_N,
    output wire       VGA_CLK,
    output wire       VGA_HS,
    output wire       VGA_SYNC_N,
    output wire       VGA_VS,
    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B
);
    wire clk = CLOCK_50;
    wire rst = KEY[0]; // Active-low reset

    // 1. VGA Timing (640x480 @ 60Hz)
    wire       active_pixels, frame_done;
    wire [9:0] x, y;

    vga_driver u_vga (
        .clk(clk), .rst(rst),
        .vga_clk(VGA_CLK),
        .hsync(VGA_HS), .vsync(VGA_VS),
        .active_pixels(active_pixels),
        .frame_done(frame_done),
        .xPixel(x), .yPixel(y),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N)
    );

    reg frame_done_prev;
    always @(posedge clk or negedge rst) begin
        if (!rst) frame_done_prev <= 1'b0;
        else      frame_done_prev <= frame_done;
    end
    wire frame_tick = frame_done && !frame_done_prev;

    // 2. PS/2 Keyboard
    wire k_space;
    wire p1_w, p1_s, p1_a, p1_d, p1_punch, p1_kick, p1_spec, p1_blk;
    wire p2_u, p2_d, p2_l, p2_r, p2_punch, p2_kick, p2_spec, p2_blk;

    ps2_keyboard u_kbd (
        .clk(clk), .rst(rst),
        .ps2_clk(PS2_CLK), .ps2_dat(PS2_DAT),
        .k_space(k_space),
        .p1_w(p1_w), .p1_s(p1_s), .p1_a(p1_a), .p1_d(p1_d),
        .p1_punch(p1_punch), .p1_kick(p1_kick), .p1_spec(p1_spec), .p1_blk(p1_blk),
        .p2_u(p2_u), .p2_d(p2_d), .p2_l(p2_l), .p2_r(p2_r),
        .p2_punch(p2_punch), .p2_kick(p2_kick), .p2_spec(p2_spec), .p2_blk(p2_blk)
    );

    // 3. Game State
    wire [1:0] state, winner;
    wire [5:0] blink_cnt;
    wire       playing, match_reset;
    wire [6:0] p1_hp, p2_hp;

    game_state u_state (
        .clk(clk), .rst(rst), .frame_tick(frame_tick), .k_space(k_space),
        .p1_hp(p1_hp), .p2_hp(p2_hp),
        .state(state), .winner(winner), .blink_cnt(blink_cnt),
        .playing(playing), .match_reset(match_reset)
    );

    // Active-high reset for both players (hardware reset OR match restart)
    wire p_rst = !rst || (frame_tick && match_reset);

    // 4. Players
    wire [9:0] p1_x, p1_y, p1_top, p1_ax1, p1_ax2, p1_ay1, p1_ay2;
    wire [9:0] p2_x, p2_y, p2_top, p2_ax1, p2_ax2, p2_ay1, p2_ay2;
    wire [1:0] p1_atk_type, p2_atk_type;
    wire [5:0] p1_blk_cd, p2_blk_cd;
    wire       p1_blocking, p1_atk_hit;
    wire       p2_blocking, p2_atk_hit;
	 
	 wire p1_facing_r = (p1_x <= p2_x); 
	 wire p2_facing_r = (p2_x <= p1_x);
	 wire [4:0] p1_frame, p2_frame;

    // 5. Hit Detection (AABB overlap)
    wire p1_hits_p2 = (p1_atk_type != 2'd0) && !p1_atk_hit && (p2_hp > 0) &&
                      (p1_ax1 < p2_x + 10'd60) && (p1_ax2 > p2_x) &&
                      (p1_ay1 < p2_y + 10'd100) && (p1_ay2 > p2_top);

    wire p2_hits_p1 = (p2_atk_type != 2'd0) && !p2_atk_hit && (p1_hp > 0) &&
                      (p2_ax1 < p1_x + 10'd60) && (p2_ax2 > p1_x) &&
                      (p2_ay1 < p1_y + 10'd100) && (p2_ay2 > p1_top);

    player u_p1 (
	     .facing_r(p1_facing_r), .frame(p1_frame), 
        .clk(clk), .rst(p_rst), .frame_tick(frame_tick), .playing(playing),
        .is_p2(1'b0),
        .keys({p1_w, p1_s, p1_a, p1_d, p1_punch, p1_kick, p1_spec, p1_blk}),
        .hit_taken(p2_hits_p1), .opp_atk(p2_atk_type), .hit_landed(p1_hits_p2),
        .x(p1_x), .y(p1_y), .top_y(p1_top),
        .blocking(p1_blocking), .hp(p1_hp),
        .atk_type(p1_atk_type), .atk_hit(p1_atk_hit), .blk_cd(p1_blk_cd),
        .ax1(p1_ax1), .ax2(p1_ax2), .ay1(p1_ay1), .ay2(p1_ay2)
    );

    player u_p2 (
	     .facing_r(p2_facing_r), .frame(p2_frame), 
        .clk(clk), .rst(p_rst), .frame_tick(frame_tick), .playing(playing),
        .is_p2(1'b1),
        .keys({p2_u, p2_d, p2_l, p2_r, p2_punch, p2_kick, p2_spec, p2_blk}),
        .hit_taken(p1_hits_p2), .opp_atk(p1_atk_type), .hit_landed(p2_hits_p1),
        .x(p2_x), .y(p2_y), .top_y(p2_top),
        .blocking(p2_blocking), .hp(p2_hp),
        .atk_type(p2_atk_type), .atk_hit(p2_atk_hit), .blk_cd(p2_blk_cd),
        .ax1(p2_ax1), .ax2(p2_ax2), .ay1(p2_ay1), .ay2(p2_ay2)
    );

    // 6. Live RGB Renderer
    vga_renderer u_render (
	     .p1_facing_r(p1_facing_r), .p1_frame(p1_frame), 
	     .p2_facing_r(p2_facing_r), .p2_frame(p2_frame), 
		  .clk(clk), 
        .x(x), .y(y), .active_pixels(active_pixels),
        .state(state), .winner(winner), .blink_cnt(blink_cnt),
        .p1_x(p1_x), .p1_y(p1_y), .p1_top(p1_top),
        .p1_blocking(p1_blocking), .p1_hp(p1_hp),
        .p1_atk_type(p1_atk_type), .p1_blk_cd(p1_blk_cd),
        .p1_ax1(p1_ax1), .p1_ax2(p1_ax2), .p1_ay1(p1_ay1), .p1_ay2(p1_ay2),
        .p2_x(p2_x), .p2_y(p2_y), .p2_top(p2_top),
        .p2_blocking(p2_blocking), .p2_hp(p2_hp),
        .p2_atk_type(p2_atk_type), .p2_blk_cd(p2_blk_cd),
        .p2_ax1(p2_ax1), .p2_ax2(p2_ax2), .p2_ay1(p2_ay1), .p2_ay2(p2_ay2),
        .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B)
    );
endmodule