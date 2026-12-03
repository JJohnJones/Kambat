module vga_renderer (
    input  wire       clk,
    input  wire [9:0] x, y,
    input  wire       active_pixels,
    input  wire [1:0] state, winner,
    input  wire [5:0] blink_cnt,
    input  wire [9:0] p1_x, p1_y, p1_top, p1_ax1, p1_ax2, p1_ay1, p1_ay2,
    input  wire       p1_blocking, p1_facing_r,
    input  wire [4:0] p1_frame,
    input  wire [6:0] p1_hp,
    input  wire [1:0] p1_atk_type,
    input  wire [5:0] p1_blk_cd,
    input  wire [9:0] p2_x, p2_y, p2_top, p2_ax1, p2_ax2, p2_ay1, p2_ay2,
    input  wire       p2_blocking, p2_facing_r,
    input  wire [4:0] p2_frame,
    input  wire [6:0] p2_hp,
    input  wire [1:0] p2_atk_type,
    input  wire [5:0] p2_blk_cd,
    output reg  [7:0] vga_r, vga_g, vga_b
);
    localparam STATE_MENU     = 2'd0;
    localparam STATE_PLAYING  = 2'd1;
    localparam STATE_GAMEOVER = 2'd2;

    // --- Background ROM (320x240 RGB332, full brightness) ---
    wire [16:0] bg_addr = (y[9:1] * 17'd320) + x[9:1];
    wire [7:0]  bg_q;

    bg_rom u_bg (
        .address (bg_addr),
        .clock   (clk),
        .q       (bg_q)
    );

    wire [7:0] bg_r = {bg_q[7:5], bg_q[7:5], bg_q[7:6]};
    wire [7:0] bg_g = {bg_q[4:2], bg_q[4:2], bg_q[4:3]};
    wire [7:0] bg_b = {4{bg_q[1:0]}};

    // --- 192x192 Sprite Boxes (3x scale, centered on 60px hitbox, bottom-aligned to y+100) ---
    wire in_p1_spr = (p1_hp > 0) &&
                     (x + 10'd66 >= p1_x) && (x + 10'd66 < p1_x + 10'd192) &&
                     (y + 10'd92 >= p1_y) && (y + 10'd92 < p1_y + 10'd192);

    wire in_p2_spr = (p2_hp > 0) &&
                     (x + 10'd66 >= p2_x) && (x + 10'd66 < p2_x + 10'd192) &&
                     (y + 10'd92 >= p2_y) && (y + 10'd92 < p2_y + 10'd192);

    wire [7:0] p1_lx = (x + 10'd66) - p1_x;
    wire [7:0] p1_ly = (y + 10'd92) - p1_y;
    wire [15:0] p1_lx_div3 = p1_lx * 16'd171; // exact /3 for 0..191 via >> 9
    wire [15:0] p1_ly_div3 = p1_ly * 16'd171;
    wire [5:0] p1_sx = p1_facing_r ? p1_lx_div3[14:9] : (6'd63 - p1_lx_div3[14:9]);
    wire [5:0] p1_sy = p1_ly_div3[14:9];

    wire [7:0] p2_lx = (x + 10'd66) - p2_x;
    wire [7:0] p2_ly = (y + 10'd92) - p2_y;
    wire [15:0] p2_lx_div3 = p2_lx * 16'd171;
    wire [15:0] p2_ly_div3 = p2_ly * 16'd171;
    wire [5:0] p2_sx = p2_facing_r ? p2_lx_div3[14:9] : (6'd63 - p2_lx_div3[14:9]);
    wire [5:0] p2_sy = p2_ly_div3[14:9];


    wire [16:0] p1_rom_addr = in_p1_spr ? {p1_frame, p1_sy, p1_sx} : 17'd0;
    wire [16:0] p2_rom_addr = in_p2_spr ? {p2_frame, p2_sy, p2_sx} : 17'd0;
    wire [3:0]  p1_px, p2_px;

    ninja_rom u_ninja (
        .address_a (p1_rom_addr),
        .address_b (p2_rom_addr),
        .clock     (clk),
        .q_a       (p1_px),
        .q_b       (p2_px)
    );

    // --- Palettes ---
    function [23:0] subzero_pal(input [3:0] idx);
        case (idx)
            4'd1 : subzero_pal = 24'hFFEFC4;
            4'd2 : subzero_pal = 24'h6FDBFE;
            4'd3 : subzero_pal = 24'h2DB6FB;
            4'd4 : subzero_pal = 24'h8A9490;
            4'd5 : subzero_pal = 24'h1890CD;
            4'd6 : subzero_pal = 24'h796151;
            4'd7 : subzero_pal = 24'h255E75;
            4'd8 : subzero_pal = 24'h085374;
            4'd9 : subzero_pal = 24'h38281F;
            4'd10: subzero_pal = 24'h082036;
            4'd11: subzero_pal = 24'h190D0C;
            4'd12: subzero_pal = 24'h080808;
            4'd13: subzero_pal = 24'h08000A;
            4'd14: subzero_pal = 24'h080000;
            4'd15: subzero_pal = 24'h00000B;
            default: subzero_pal = 24'h000000;
        endcase
    endfunction

    function [23:0] scorpion_pal(input [3:0] idx);
        case (idx)
            4'd1 : scorpion_pal = 24'hFFEFC4;
            4'd2 : scorpion_pal = 24'hFFCB2C;
            4'd3 : scorpion_pal = 24'hFFC812;
            4'd4 : scorpion_pal = 24'h8A9490;
            4'd5 : scorpion_pal = 24'hD7A409;
            4'd6 : scorpion_pal = 24'h796151;
            4'd7 : scorpion_pal = 24'h7A5D0E;
            4'd8 : scorpion_pal = 24'h795C03;
            4'd9 : scorpion_pal = 24'h38281F;
            4'd10: scorpion_pal = 24'h382B03;
            4'd11: scorpion_pal = 24'h190D0C;
            4'd12: scorpion_pal = 24'h080808;
            4'd13: scorpion_pal = 24'h08000A;
            4'd14: scorpion_pal = 24'h080000;
            4'd15: scorpion_pal = 24'h00000B;
            default: scorpion_pal = 24'h000000;
        endcase
    endfunction

    // --- HUD & Special Attack Effects ---
    wire in_p1_spec = (p1_atk_type == 2'd3) && (x >= p1_ax1) && (x < p1_ax2) && (y >= p1_ay1) && (y < p1_ay2);
    wire in_p2_spec = (p2_atk_type == 2'd3) && (x >= p2_ax1) && (x < p2_ax2) && (y >= p2_ay1) && (y < p2_ay2);

	 
	 wire [9:0] p1_hp_w = {2'b0, p1_hp, 1'b0} + {4'b0, p1_hp[6:1]} + {5'b0, p1_hp[6:2]}; // p1_hp * 2.75 (0..275)
    wire [9:0] p2_hp_w = {2'b0, p2_hp, 1'b0} + {4'b0, p2_hp[6:1]} + {5'b0, p2_hp[6:2]}; // p2_hp * 2.75 (0..275)
	 
	 // health yellow border
	 wire in_p1_hp_border = (x >= 10'd18 && x < 10'd297 && y >= 10'd48 && y < 10'd72);
	 wire in_p2_hp_border = (x >= 10'd343 && x < 10'd622 && y >= 10'd48 && y < 10'd72);

    wire in_p1_hp_bg = (x >= 10'd20  && x < 10'd295 && y >= 10'd50 && y < 10'd70);
    wire in_p1_hp    = (x >= 10'd20  && x < 10'd20 + p1_hp_w && y >= 10'd50 && y < 10'd70);
    wire in_p2_hp_bg = (x >= 10'd345 && x < 10'd620 && y >= 10'd50 && y < 10'd70);
    wire in_p2_hp    = (x >= 10'd620 - p2_hp_w && x < 10'd620 && y >= 10'd50 && y < 10'd70);

    // block cooldowns
    wire in_p1_cd = (p1_blk_cd > 0) && (x >= 10'd20  && x < 10'd20 + {3'b0, p1_blk_cd, 1'b0} && y >= 10'd76 && y < 10'd82);
    wire in_p2_cd = (p2_blk_cd > 0) && (x >= 10'd620 - {3'b0, p2_blk_cd, 1'b0} && x < 10'd620 && y >= 10'd76 && y < 10'd82);


    always @(*) begin
        if (!active_pixels) begin
            {vga_r, vga_g, vga_b} = 24'h000000;
        end else if (state == STATE_MENU) begin
            if (blink_cnt[5] && x >= 10'd200 && x < 10'd440 && y >= 10'd220 && y < 10'd260)
                {vga_r, vga_g, vga_b} = 24'hFFD700;
            else
                {vga_r, vga_g, vga_b} = 24'h182038;
        end else if (state == STATE_GAMEOVER) begin
            if (x >= 10'd160 && x < 10'd480 && y >= 10'd160 && y < 10'd240)
                {vga_r, vga_g, vga_b} = (winner == 2'd1) ? 24'h2DB6FB : 24'hFFC812;
            else if (blink_cnt[5] && x >= 10'd220 && x < 10'd420 && y >= 10'd280 && y < 10'd310)
                {vga_r, vga_g, vga_b} = 24'hFFFFFF;
            else
                {vga_r, vga_g, vga_b} = 24'h101018;
        end else begin
            // drawn on screen in reverse order (highest priority at top)
            if (in_p1_hp)                        {vga_r, vga_g, vga_b} = 24'h20E040; // p1 green health
            else if (in_p1_hp_bg)                {vga_r, vga_g, vga_b} = 24'h501010; // p1 red health bg
				else if (in_p1_hp_border)            {vga_r, vga_g, vga_b} = 24'hFFFF00; // py yellow health bar border
            else if (in_p2_hp)                   {vga_r, vga_g, vga_b} = 24'h20E040; // same for p2, etc
            else if (in_p2_hp_bg)                {vga_r, vga_g, vga_b} = 24'h501010;
				else if (in_p2_hp_border)            {vga_r, vga_g, vga_b} = 24'hFFFF00;
            else if (in_p1_cd || in_p2_cd)       {vga_r, vga_g, vga_b} = 24'h00D0FF; // p1 and p2 block cooldowns
            else if (in_p1_spec)                 {vga_r, vga_g, vga_b} = 24'h6FDBFE; // p1 special
            else if (in_p2_spec)                 {vga_r, vga_g, vga_b} = 24'hFF8000; // p2 special
            else if (in_p1_spr && p1_px != 4'd0) {vga_r, vga_g, vga_b} = subzero_pal(p1_px); // draw p1 sprite starting at p1_x
            else if (in_p2_spr && p2_px != 4'd0) {vga_r, vga_g, vga_b} = scorpion_pal(p2_px); // same but for p2
            else                                 {vga_r, vga_g, vga_b} = {bg_r, bg_g, bg_b}; // background (lowest priority)
        end
    end
endmodule


