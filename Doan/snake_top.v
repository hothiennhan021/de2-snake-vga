module snake_top #(
    parameter [19:0] DB_CNT_MAX = 20'd499_999
) (
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,
    input  wire [2:0]  SW,          // SW[0]=reset, SW[1]=start, SW[2]=pause
    input  wire [1:0]  SW_LEVEL,    // SW[17:16] = level select
    input  wire        PS2_CLK,
    input  wire        PS2_DAT,

    output wire [5:0]  o_head_x,
    output wire [4:0]  o_head_y,
    output wire [5:0]  o_food_x,
    output wire [4:0]  o_food_y,
    output wire [6:0]  o_snake_len,
    output wire [6*64-1:0] o_body_x_flat,
    output wire [5*64-1:0] o_body_y_flat,
    output wire [2:0]  o_state,
    output wire [1:0]  o_level,
    output wire [6:0]  o_score,
    output wire [6:0]  o_high_score,
    output wire        o_shield_active,
    output wire        o_slow_active,
    output wire        o_big_apple_active,
    output wire [5:0]  o_big_apple_x,
    output wire [4:0]  o_big_apple_y,
    output wire [71:0] o_trap_x_flat,
    output wire [59:0] o_trap_y_flat,
    output wire [3:0]  o_num_traps,

    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,
    output wire [6:0]  HEX2,
    output wire [6:0]  HEX3,
    output wire [6:0]  HEX4,
    output wire [6:0]  HEX5,
    output wire [6:0]  HEX6,
    output wire [6:0]  HEX7,
    output wire [17:0] LEDR
);

    reg        rst_s0, rst_sync;
    reg [1:0]  lvl_s0, lvl_sync;
    always @(posedge CLOCK_50) begin
        rst_s0   <= SW[0];
        rst_sync <= rst_s0;
        lvl_s0   <= SW_LEVEL;
        lvl_sync <= lvl_s0;
    end
    wire rst = rst_sync;

    // ---- PS/2 Keyboard ----
    wire ps2_up, ps2_down, ps2_left, ps2_right;
    wire ps2_enter, ps2_p, ps2_s, ps2_l;

    ps2_keyboard u_ps2 (
        .clk      (CLOCK_50),
        .rst      (rst),
        .ps2_clk  (PS2_CLK),
        .ps2_dat  (PS2_DAT),
        .key_up   (ps2_up),
        .key_down (ps2_down),
        .key_left (ps2_left),
        .key_right(ps2_right),
        .key_enter(ps2_enter),
        .key_p    (ps2_p),
        .key_s    (ps2_s),
        .key_l    (ps2_l)
    );

    // ---- KEY buttons & SW[2:1] switches (2-FF synced + debounced) ----
    wire btn_up_k, btn_down_k, btn_left_k, btn_right_k;
    wire sw_start_pulse, sw_pause_pulse;
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db0 (.clk(CLOCK_50), .rst(rst), .btn_in(~KEY[0]), .btn_pulse(btn_up_k));
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db1 (.clk(CLOCK_50), .rst(rst), .btn_in(~KEY[1]), .btn_pulse(btn_down_k));
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db2 (.clk(CLOCK_50), .rst(rst), .btn_in(~KEY[3]), .btn_pulse(btn_left_k));
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db3 (.clk(CLOCK_50), .rst(rst), .btn_in(~KEY[2]), .btn_pulse(btn_right_k));
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db_start (.clk(CLOCK_50), .rst(rst), .btn_in(SW[1]), .btn_pulse(sw_start_pulse));
    debounce #(.CNT_MAX(DB_CNT_MAX)) u_db_pause (.clk(CLOCK_50), .rst(rst), .btn_in(SW[2]), .btn_pulse(sw_pause_pulse));

    wire button_start  = sw_start_pulse | ps2_enter;
    wire button_pause  = sw_pause_pulse | ps2_p;
    wire button_shield = ps2_s;
    wire button_slow   = ps2_l;
    wire button_up     = btn_up_k    | ps2_up;
    wire button_down   = btn_down_k  | ps2_down;
    wire button_left   = btn_left_k  | ps2_left;
    wire button_right  = btn_right_k | ps2_right;

    // ---- FSM ----
    wire [2:0] state;
    wire [1:0] level;
    wire       collision, win;

    game_fsm u_fsm (
        .clk          (CLOCK_50),
        .rst          (rst),
        .button_start (button_start),
        .button_pause (button_pause),
        .collision    (collision),
        .win          (win),
        .sw_level     (lvl_sync),
        .state        (state),
        .level        (level)
    );

    // ---- Clock divider ----
    wire game_tick;
    wire [6:0] score;
    wire       slow_active;

    clock_divider u_clkdiv (
        .clk      (CLOCK_50),
        .rst      (rst),
        .enable   (state == 3'd1),
        .clear    (state == 3'd0),
        .score    (score),
        .slow     (slow_active),
        .game_tick(game_tick)
    );

    // ---- Game logic ----
    wire [5:0]       head_x, food_x, big_apple_x;
    wire [4:0]       head_y, food_y, big_apple_y;
    wire [6:0]       snake_len;
    wire [6*64-1:0]  body_x_flat;
    wire [5*64-1:0]  body_y_flat;
    wire [6:0]       high_score;
    wire             shield_active, big_apple_active;
    wire [71:0]      trap_x_flat;
    wire [59:0]      trap_y_flat;
    wire [3:0]       num_traps;

    game_logic u_game (
        .clk           (CLOCK_50),
        .rst           (rst),
        .state         (state),
        .game_tick     (game_tick),
        .button_up     (button_up),
        .button_down   (button_down),
        .button_left   (button_left),
        .button_right  (button_right),
        .button_shield (button_shield),
        .button_slow   (button_slow),
        .level         (level),
        .head_x        (head_x),
        .head_y        (head_y),
        .food_x        (food_x),
        .food_y        (food_y),
        .snake_len     (snake_len),
        .body_x_flat   (body_x_flat),
        .body_y_flat   (body_y_flat),
        .score         (score),
        .high_score    (high_score),
        .collision     (collision),
        .win           (win),
        .shield_active (shield_active),
        .slow_active   (slow_active),
        .big_apple_active(big_apple_active),
        .big_apple_x   (big_apple_x),
        .big_apple_y   (big_apple_y),
        .trap_x_flat   (trap_x_flat),
        .trap_y_flat   (trap_y_flat),
        .num_traps     (num_traps)
    );

    // ---- Assign top-level outputs ----
    assign o_head_x         = head_x;
    assign o_head_y         = head_y;
    assign o_food_x         = food_x;
    assign o_food_y         = food_y;
    assign o_snake_len      = snake_len;
    assign o_body_x_flat    = body_x_flat;
    assign o_body_y_flat    = body_y_flat;
    assign o_state          = state;
    assign o_level          = level;
    assign o_score          = score;
    assign o_high_score     = high_score;
    assign o_shield_active  = shield_active;
    assign o_slow_active    = slow_active;
    assign o_big_apple_active = big_apple_active;
    assign o_big_apple_x    = big_apple_x;
    assign o_big_apple_y    = big_apple_y;
    assign o_trap_x_flat    = trap_x_flat;
    assign o_trap_y_flat    = trap_y_flat;
    assign o_num_traps      = num_traps;

    // ---- BCD conversion for HEX displays ----
    reg [3:0] sc_tens;
    reg [6:0] sc_rem;
    always @(*) begin
        if      (score >= 7'd90) begin sc_tens=4'd9; sc_rem=score-7'd90; end
        else if (score >= 7'd80) begin sc_tens=4'd8; sc_rem=score-7'd80; end
        else if (score >= 7'd70) begin sc_tens=4'd7; sc_rem=score-7'd70; end
        else if (score >= 7'd60) begin sc_tens=4'd6; sc_rem=score-7'd60; end
        else if (score >= 7'd50) begin sc_tens=4'd5; sc_rem=score-7'd50; end
        else if (score >= 7'd40) begin sc_tens=4'd4; sc_rem=score-7'd40; end
        else if (score >= 7'd30) begin sc_tens=4'd3; sc_rem=score-7'd30; end
        else if (score >= 7'd20) begin sc_tens=4'd2; sc_rem=score-7'd20; end
        else if (score >= 7'd10) begin sc_tens=4'd1; sc_rem=score-7'd10; end
        else                     begin sc_tens=4'd0; sc_rem=score;       end
    end
    wire [3:0] sc_units = sc_rem[3:0];

    reg [3:0] hs_tens;
    reg [6:0] hs_rem;
    always @(*) begin
        if      (high_score >= 7'd90) begin hs_tens=4'd9; hs_rem=high_score-7'd90; end
        else if (high_score >= 7'd80) begin hs_tens=4'd8; hs_rem=high_score-7'd80; end
        else if (high_score >= 7'd70) begin hs_tens=4'd7; hs_rem=high_score-7'd70; end
        else if (high_score >= 7'd60) begin hs_tens=4'd6; hs_rem=high_score-7'd60; end
        else if (high_score >= 7'd50) begin hs_tens=4'd5; hs_rem=high_score-7'd50; end
        else if (high_score >= 7'd40) begin hs_tens=4'd4; hs_rem=high_score-7'd40; end
        else if (high_score >= 7'd30) begin hs_tens=4'd3; hs_rem=high_score-7'd30; end
        else if (high_score >= 7'd20) begin hs_tens=4'd2; hs_rem=high_score-7'd20; end
        else if (high_score >= 7'd10) begin hs_tens=4'd1; hs_rem=high_score-7'd10; end
        else                          begin hs_tens=4'd0; hs_rem=high_score;       end
    end
    wire [3:0] hs_units = hs_rem[3:0];

    wire [3:0] level_disp = {2'd0, level} + 4'd1;

    hex7seg u_hex7 (.digit(hs_tens),    .seg(HEX7));
    hex7seg u_hex6 (.digit(hs_units),   .seg(HEX6));
    hex7seg u_hex5 (.digit(sc_tens),    .seg(HEX5));
    hex7seg u_hex4 (.digit(sc_units),   .seg(HEX4));
    hex7seg u_hex2 (.digit(4'd0),       .seg(HEX2));
    hex7seg u_hex1 (.digit(level_disp), .seg(HEX1));
    assign HEX0 = 7'b0111111;
    assign HEX3 = 7'b0111111;

    // ---- LEDR status ----
    assign LEDR[0]     = (state == 3'd1);
    assign LEDR[1]     = (state == 3'd2);
    assign LEDR[2]     = (state == 3'd3);
    assign LEDR[3]     = (state == 3'd4);
    assign LEDR[4]     = shield_active;
    assign LEDR[5]     = slow_active;
    assign LEDR[6]     = big_apple_active;
    assign LEDR[7]     = (level == 2'd0);
    assign LEDR[8]     = (level == 2'd1);
    assign LEDR[9]     = (level == 2'd2);
    assign LEDR[10]    = (level == 2'd3);
    assign LEDR[17:11] = snake_len[6:0] > 7'd63 ? 7'h7F : snake_len[6:0];

endmodule