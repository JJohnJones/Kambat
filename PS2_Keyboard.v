module ps2_keyboard (
    input  wire clk,
    input  wire rst,
    input  wire ps2_clk,
    input  wire ps2_dat,
    output reg  k_space,
    output reg  p1_w, p1_s, p1_a, p1_d, p1_punch, p1_kick, p1_spec, p1_blk,
    output reg  p2_u, p2_d, p2_l, p2_r, p2_punch, p2_kick, p2_spec, p2_blk
);
    // Synchronize PS2_CLK and detect falling edge
    reg [2:0] clk_sync;
    wire fall_edge = (clk_sync[2:1] == 2'b10);

    reg [10:0] shift_reg;
    reg [3:0]  bit_cnt;
    reg        key_release, key_ext;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            clk_sync <= 3'b111;
            bit_cnt  <= 4'd0;
            key_release <= 1'b0; key_ext <= 1'b0;
            k_space  <= 1'b0;
            {p1_w, p1_s, p1_a, p1_d, p1_punch, p1_kick, p1_spec, p1_blk} <= 8'd0;
            {p2_u, p2_d, p2_l, p2_r, p2_punch, p2_kick, p2_spec, p2_blk} <= 8'd0;
        end else begin
            clk_sync <= {clk_sync[1:0], ps2_clk};

            if (fall_edge) begin
                shift_reg <= {ps2_dat, shift_reg[10:1]};
                if (bit_cnt == 4'd10) begin
                    bit_cnt <= 4'd0;
                    // Byte is in shift_reg[9:2] after shifting (current bit is stop bit)
                    case (shift_reg[9:2])
                        8'hF0: key_release <= 1'b1;
                        8'hE0: key_ext     <= 1'b1;
                        default: begin
                            if (key_ext) begin
                                case (shift_reg[9:2])
                                    8'h75: p2_u <= ~key_release; // Up
                                    8'h72: p2_d <= ~key_release; // Down
                                    8'h6B: p2_l <= ~key_release; // Left
                                    8'h74: p2_r <= ~key_release; // Right
                                endcase
                            end else begin
                                case (shift_reg[9:2])
                                    8'h29: k_space  <= ~key_release; // Space
                                    8'h1D: p1_w     <= ~key_release; // W
                                    8'h1B: p1_s     <= ~key_release; // S
                                    8'h1C: p1_a     <= ~key_release; // A
                                    8'h23: p1_d     <= ~key_release; // D
                                    8'h33: p1_punch <= ~key_release; // H
                                    8'h3B: p1_kick  <= ~key_release; // J
                                    8'h42: p1_spec  <= ~key_release; // K
                                    8'h12: p1_blk   <= ~key_release; // L-Shift
                                    8'h69: p2_punch <= ~key_release; // num1
                                    8'h72: p2_kick  <= ~key_release; // num2
                                    8'h7A: p2_spec  <= ~key_release; // num3
                                    8'h70: p2_blk   <= ~key_release; // num0
                                endcase
                            end
                            key_release <= 1'b0;
                            key_ext     <= 1'b0;
                        end
                    endcase
                end else begin
                    bit_cnt <= bit_cnt + 4'd1;
                end
            end
        end
    end
endmodule