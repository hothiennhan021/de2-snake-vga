module de2_top (
    input         CLOCK_50,
    input  [3:0]  KEY,
    input  [17:0] SW,
    input         PS2_CLK,
    input         PS2_DAT,
    output [6:0]  HEX0,
    output [6:0]  HEX1,
    output [6:0]  HEX2,
    output [6:0]  HEX3,
    output [6:0]  HEX4,
    output [6:0]  HEX5,
    output [6:0]  HEX6,
    output [6:0]  HEX7,
    output [17:0] LEDR,
    output [9:0]  VGA_R,
    output [9:0]  VGA_G,
    output [9:0]  VGA_B,
    output        VGA_HS,
    output        VGA_VS,
    output        VGA_CLK,
    output        VGA_BLANK,
    output        VGA_SYNC
);
    wire [5:0]       head_x, food_x, big_apple_x;
    wire [4:0]       head_y, food_y, big_apple_y;
    wire [6:0]       snake_len;
    wire [6*64-1:0]  body_x_flat;
    wire [5*64-1:0]  body_y_flat;
    wire [2:0]       state;
    wire [1:0]       level;
    wire [6:0]       score, high_score;
    wire             shield_active, slow_active, big_apple_active;
    wire [71:0]      trap_x_flat;
    wire [59:0]      trap_y_flat;
    wire [3:0]       num_traps;

    snake_top u_snake (
        .CLOCK_50        (CLOCK_50),
        .KEY             (KEY),
        .SW              (SW[2:0]),   // SW[0]=rst, SW[1]=start, SW[2]=pause
        .SW_LEVEL        (SW[17:16]),
        .PS2_CLK         (PS2_CLK),
        .PS2_DAT         (PS2_DAT),
        .o_head_x        (head_x),
        .o_head_y        (head_y),
        .o_food_x        (food_x),
        .o_food_y        (food_y),
        .o_snake_len     (snake_len),
        .o_body_x_flat   (body_x_flat),
        .o_body_y_flat   (body_y_flat),
        .o_state         (state),
        .o_level         (level),
        .o_score         (score),
        .o_high_score    (high_score),
        .o_shield_active (shield_active),
        .o_slow_active   (slow_active),
        .o_big_apple_active(big_apple_active),
        .o_big_apple_x   (big_apple_x),
        .o_big_apple_y   (big_apple_y),
        .o_trap_x_flat   (trap_x_flat),
        .o_trap_y_flat   (trap_y_flat),
        .o_num_traps     (num_traps),
        .HEX0            (HEX0),
        .HEX1            (HEX1),
        .HEX2            (HEX2),
        .HEX3            (HEX3),
        .HEX4            (HEX4),
        .HEX5            (HEX5),
        .HEX6            (HEX6),
        .HEX7            (HEX7),
        .LEDR            (LEDR)
    );

    // ---- VGA controller ----
    wire [9:0] h_count, v_count;
    wire       video_on, vga_blank_n, vga_sync_n;

    vga_controller u_vga (
        .clk_50mhz  (CLOCK_50),
        .reset      (SW[0]),
        .vga_hs     (VGA_HS),
        .vga_vs     (VGA_VS),
        .vga_blank_n(vga_blank_n),
        .vga_sync_n (vga_sync_n),
        .vga_clk    (VGA_CLK),
        .h_count    (h_count),
        .v_count    (v_count),
        .video_on   (video_on)
    );

    assign VGA_BLANK = vga_blank_n;
    assign VGA_SYNC  = vga_sync_n;

    wire [5:0] grid_x = h_count[9:4];
    wire [4:0] grid_y = v_count[8:4];

    // ---- is_body computation ----
    reg       is_body;
    reg [6:0] bi;
    always @(*) begin
        is_body = 1'b0;
        for (bi = 7'd1; bi <= 7'd63; bi = bi + 7'd1) begin
            if (bi < snake_len) begin
                if ((grid_x == body_x_flat[bi*6+:6]) &&
                    (grid_y == body_y_flat[bi*5+:5]))
                    is_body = 1'b1;
            end
        end
    end

    // ---- trap_on computation ----
    reg       trap_on;
    reg [3:0] ti;
    always @(*) begin
        trap_on = 1'b0;
        for (ti = 4'd0; ti <= 4'd11; ti = ti + 4'd1) begin
            if (ti < num_traps) begin
                if ((grid_x == trap_x_flat[ti*6+:6]) &&
                    (grid_y == trap_y_flat[ti*5+:5]))
                    trap_on = 1'b1;
            end
        end
    end

    // ---- big_apple_on ----
    wire big_apple_on = big_apple_active &&
                        (grid_x == big_apple_x) && (grid_y == big_apple_y);

    // ---- Draw ----
    game_draw u_draw (
        .video_on    (video_on),
        .h_count     (h_count),
        .v_count     (v_count),
        .state       (state),
        .level       (level),
        .apple_x     (food_x),
        .apple_y     (food_y),
        .head_x      (head_x),
        .head_y      (head_y),
        .is_body      (is_body),
        .trap_on      (trap_on),
        .big_apple_on (big_apple_on),
        .shield_active(shield_active),
        .vga_r        (VGA_R),
        .vga_g        (VGA_G),
        .vga_b        (VGA_B)
    );

endmodule
