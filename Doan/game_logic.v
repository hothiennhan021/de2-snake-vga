module game_logic (
    input  wire        clk,
    input  wire        rst,
    input  wire [2:0]  state,
    input  wire        game_tick,
    input  wire        button_up,
    input  wire        button_down,
    input  wire        button_left,
    input  wire        button_right,
    input  wire        button_shield,
    input  wire        button_slow,
    input  wire [1:0]  level,

    output reg  [5:0]  head_x,
    output reg  [4:0]  head_y,
    output reg  [5:0]  food_x,
    output reg  [4:0]  food_y,
    output reg  [6:0]  snake_len,

    output reg  [6*64-1:0] body_x_flat,
    output reg  [5*64-1:0] body_y_flat,

    output reg  [6:0]  score,
    output reg  [6:0]  high_score,
    output reg         collision,
    output reg         win,

    output reg         shield_active,
    output wire        slow_active,
    output wire        big_apple_active,
    output reg  [5:0]  big_apple_x,
    output reg  [4:0]  big_apple_y,

    output reg  [71:0] trap_x_flat,
    output reg  [59:0] trap_y_flat,
    output reg  [3:0]  num_traps
);

    localparam MENU      = 3'd0;
    localparam PLAYING   = 3'd1;
    localparam GAME_OVER = 3'd2;
    localparam WIN_ST    = 3'd3;

    localparam DIR_RIGHT = 2'd0;
    localparam DIR_LEFT  = 2'd1;
    localparam DIR_UP    = 2'd2;
    localparam DIR_DOWN  = 2'd3;

    localparam INIT_HEAD_X = 6'd20;
    localparam INIT_HEAD_Y = 5'd15;

    reg [1:0] curr_dir;
    reg [1:0] next_dir;
    reg [5:0] new_head_x;
    reg [4:0] new_head_y;
    reg [6:0] i, j, k, kb;
    reg        finding_food;
    reg [5:0]  candidate_x;
    reg [4:0]  candidate_y;
    reg        finding_big;
    reg [5:0]  big_cand_x;
    reg [4:0]  big_cand_y;
    reg [5:0]  big_apple_timer;
    reg [2:0]  food_since_big;
    reg        shield_has_charge;
    reg [6:0]  slow_timer;

    wire [5:0] rand_x;
    wire [4:0] rand_y;

    randomfood u_rng (
        .clk   (clk),
        .rst   (rst),
        .en    (1'b1),
        .rand_x(rand_x),
        .rand_y(rand_y)
    );

    assign slow_active      = (slow_timer > 7'd0);
    assign big_apple_active = (big_apple_timer > 6'd0);

    always @(*) begin
        case (level)
            2'd0: num_traps = 4'd0;
            2'd1: num_traps = 4'd4;
            2'd2: num_traps = 4'd8;
            2'd3: num_traps = 4'd12;
            default: num_traps = 4'd0;
        endcase
        trap_x_flat[ 0*6+:6] = 6'd10; trap_y_flat[ 0*5+:5] = 5'd10;
        trap_x_flat[ 1*6+:6] = 6'd30; trap_y_flat[ 1*5+:5] = 5'd10;
        trap_x_flat[ 2*6+:6] = 6'd10; trap_y_flat[ 2*5+:5] = 5'd20;
        trap_x_flat[ 3*6+:6] = 6'd30; trap_y_flat[ 3*5+:5] = 5'd20;
        trap_x_flat[ 4*6+:6] = 6'd20; trap_y_flat[ 4*5+:5] = 5'd7;
        trap_x_flat[ 5*6+:6] = 6'd20; trap_y_flat[ 5*5+:5] = 5'd23;
        trap_x_flat[ 6*6+:6] = 6'd14; trap_y_flat[ 6*5+:5] = 5'd14;
        trap_x_flat[ 7*6+:6] = 6'd26; trap_y_flat[ 7*5+:5] = 5'd14;
        trap_x_flat[ 8*6+:6] = 6'd8;  trap_y_flat[ 8*5+:5] = 5'd15;
        trap_x_flat[ 9*6+:6] = 6'd31; trap_y_flat[ 9*5+:5] = 5'd15;
        trap_x_flat[10*6+:6] = 6'd20; trap_y_flat[10*5+:5] = 5'd4;
        trap_x_flat[11*6+:6] = 6'd20; trap_y_flat[11*5+:5] = 5'd26;
    end

    always @(posedge clk) begin
        if (rst || state == MENU) begin
            next_dir <= DIR_RIGHT;
        end else if (state == PLAYING) begin
            if      (button_up    && curr_dir != DIR_DOWN)  next_dir <= DIR_UP;
            else if (button_down  && curr_dir != DIR_UP)    next_dir <= DIR_DOWN;
            else if (button_left  && curr_dir != DIR_RIGHT) next_dir <= DIR_LEFT;
            else if (button_right && curr_dir != DIR_LEFT)  next_dir <= DIR_RIGHT;
        end
    end

    always @(*) begin
        new_head_x = head_x;
        new_head_y = head_y;
        case (next_dir)
            DIR_RIGHT: new_head_x = head_x + 6'd1;
            DIR_LEFT:  new_head_x = head_x - 6'd1;
            DIR_UP:    new_head_y = head_y - 5'd1;
            DIR_DOWN:  new_head_y = head_y + 5'd1;
            default:   begin new_head_x = head_x; new_head_y = head_y; end
        endcase
    end

    wire wall_hit = (new_head_x <= 6'd6) || (new_head_x >= 6'd33) ||
                    (new_head_y <= 5'd1) || (new_head_y >= 5'd28);

    wire eat_food = !finding_food && (new_head_x == food_x) && (new_head_y == food_y);
    wire eat_big  = big_apple_active && (new_head_x == big_apple_x) && (new_head_y == big_apple_y);
    wire any_eat  = eat_food || eat_big;
    wire [6:0] eat_pts = (eat_big ? 7'd3 : 7'd0) + (eat_food ? 7'd1 : 7'd0);

    reg self_hit;
    always @(*) begin
        self_hit = 1'b0;
        for (j = 7'd1; j <= 7'd63; j = j + 7'd1) begin
            if (j < snake_len) begin
                if ((any_eat && snake_len < 7'd64) || (j < (snake_len - 7'd1))) begin
                    if ((new_head_x == body_x_flat[j*6+:6]) && (new_head_y == body_y_flat[j*5+:5]))
                        self_hit = 1'b1;
                end
            end
        end
    end

    reg trap_hit;
    reg [3:0] ti;
    always @(*) begin
        trap_hit = 1'b0;
        for (ti = 4'd0; ti <= 4'd11; ti = ti + 4'd1) begin
            if (ti < num_traps) begin
                if ((new_head_x == trap_x_flat[ti*6+:6]) && (new_head_y == trap_y_flat[ti*5+:5]))
                    trap_hit = 1'b1;
            end
        end
    end

    wire would_die = wall_hit || self_hit || trap_hit;

    reg food_on_body;
    always @(*) begin
        food_on_body = 1'b0;
        for (k = 7'd0; k <= 7'd63; k = k + 7'd1) begin
            if (k < snake_len) begin
                if ((candidate_x == body_x_flat[k*6+:6]) && (candidate_y == body_y_flat[k*5+:5]))
                    food_on_body = 1'b1;
            end
        end
    end

    reg food_on_trap;
    reg [3:0] tfi;
    always @(*) begin
        food_on_trap = 1'b0;
        for (tfi = 4'd0; tfi <= 4'd11; tfi = tfi + 4'd1) begin
            if (tfi < num_traps) begin
                if ((candidate_x == trap_x_flat[tfi*6+:6]) && (candidate_y == trap_y_flat[tfi*5+:5]))
                    food_on_trap = 1'b1;
            end
        end
    end

    reg big_on_body;
    always @(*) begin
        big_on_body = 1'b0;
        for (kb = 7'd0; kb <= 7'd63; kb = kb + 7'd1) begin
            if (kb < snake_len) begin
                if ((big_cand_x == body_x_flat[kb*6+:6]) && (big_cand_y == body_y_flat[kb*5+:5]))
                    big_on_body = 1'b1;
            end
        end
    end

    reg big_on_trap;
    reg [3:0] tbi;
    always @(*) begin
        big_on_trap = 1'b0;
        for (tbi = 4'd0; tbi <= 4'd11; tbi = tbi + 4'd1) begin
            if (tbi < num_traps) begin
                if ((big_cand_x == trap_x_flat[tbi*6+:6]) && (big_cand_y == trap_y_flat[tbi*5+:5]))
                    big_on_trap = 1'b1;
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            curr_dir        <= DIR_RIGHT;
            head_x          <= INIT_HEAD_X;
            head_y          <= INIT_HEAD_Y;
            snake_len       <= 7'd3;
            score           <= 7'd0;
            high_score      <= 7'd0;
            collision       <= 1'b0;
            win             <= 1'b0;
            food_x          <= 6'd10;
            food_y          <= 5'd15;
            finding_food    <= 1'b0;
            candidate_x     <= 6'd0;
            candidate_y     <= 5'd0;
            finding_big     <= 1'b0;
            big_cand_x      <= 6'd0;
            big_cand_y      <= 5'd0;
            big_apple_timer <= 6'd0;
            big_apple_x     <= 6'd0;
            big_apple_y     <= 5'd0;
            food_since_big  <= 3'd0;
            shield_active   <= 1'b0;
            shield_has_charge <= 1'b1;
            slow_timer      <= 7'd0;

            body_x_flat[0*6+:6] <= INIT_HEAD_X;
            body_y_flat[0*5+:5] <= INIT_HEAD_Y;
            body_x_flat[1*6+:6] <= INIT_HEAD_X - 6'd1; body_y_flat[1*5+:5] <= INIT_HEAD_Y;
            body_x_flat[2*6+:6] <= INIT_HEAD_X - 6'd2; body_y_flat[2*5+:5] <= INIT_HEAD_Y;
            for (i = 7'd3; i <= 7'd63; i = i + 7'd1) begin
                body_x_flat[i*6+:6] <= 6'd0;
                body_y_flat[i*5+:5] <= 5'd0;
            end

        end else begin
            if (score > high_score) high_score <= score;

            if (state == MENU) begin
                curr_dir        <= DIR_RIGHT;
                head_x          <= INIT_HEAD_X;
                head_y          <= INIT_HEAD_Y;
                snake_len       <= 7'd3;
                score           <= 7'd0;
                collision       <= 1'b0;
                win             <= 1'b0;
                food_x          <= 6'd10;
                food_y          <= 5'd15;
                finding_food    <= 1'b0;
                candidate_x     <= 6'd0;
                candidate_y     <= 5'd0;
                finding_big     <= 1'b0;
                big_cand_x      <= 6'd0;
                big_cand_y      <= 5'd0;
                big_apple_timer <= 6'd0;
                big_apple_x     <= 6'd0;
                big_apple_y     <= 5'd0;
                food_since_big  <= 3'd0;
                shield_active   <= 1'b0;
                shield_has_charge <= 1'b1;
                slow_timer      <= 7'd0;

                body_x_flat[0*6+:6] <= INIT_HEAD_X;
                body_y_flat[0*5+:5] <= INIT_HEAD_Y;
                body_x_flat[1*6+:6] <= INIT_HEAD_X - 6'd1; body_y_flat[1*5+:5] <= INIT_HEAD_Y;
                body_x_flat[2*6+:6] <= INIT_HEAD_X - 6'd2; body_y_flat[2*5+:5] <= INIT_HEAD_Y;
                for (i = 7'd3; i <= 7'd63; i = i + 7'd1) begin
                    body_x_flat[i*6+:6] <= 6'd0;
                    body_y_flat[i*5+:5] <= 5'd0;
                end

            end else if (state == PLAYING) begin
                if (button_shield && shield_has_charge && !shield_active) begin
                    shield_active     <= 1'b1;
                    shield_has_charge <= 1'b0;
                end
                if (button_slow && slow_timer == 7'd0) begin
                    slow_timer <= 7'd100;
                end

                if (game_tick) begin
                    if (slow_timer > 7'd0)
                        slow_timer <= slow_timer - 7'd1;
                    if (big_apple_timer > 6'd0)
                        big_apple_timer <= big_apple_timer - 6'd1;

                    if (would_die) begin
                        if (shield_active) begin
                            shield_active <= 1'b0;
                        end else begin
                            collision <= 1'b1;
                        end
                    end else begin
                        collision <= 1'b0;
                        curr_dir  <= next_dir;
                        for (i = 7'd63; i >= 7'd1; i = i - 7'd1) begin
                            if (any_eat ? (i <= snake_len && i < 7'd64) : (i < snake_len)) begin
                                body_x_flat[i*6+:6] <= body_x_flat[(i-7'd1)*6+:6];
                                body_y_flat[i*5+:5] <= body_y_flat[(i-7'd1)*5+:5];
                            end
                        end
                        body_x_flat[0*6+:6] <= new_head_x;
                        body_y_flat[0*5+:5] <= new_head_y;
                        head_x <= new_head_x;
                        head_y <= new_head_y;

                        if (any_eat && snake_len < 7'd64)
                            snake_len <= snake_len + 7'd1;

                        if (any_eat) begin
                            if (score + eat_pts >= 7'd99) score <= 7'd99;
                            else                          score <= score + eat_pts;

                            if (level == 2'd0 && (score + eat_pts >= 7'd10))
                                win <= 1'b1;
                        end

                        if (eat_big) begin
                            big_apple_timer <= 6'd0;
                            finding_big     <= 1'b0;
                        end

                        if (eat_food) begin
                            if (food_since_big == 3'd4) begin
                                food_since_big  <= 3'd0;
                                big_apple_timer <= 6'd0;
                                finding_big     <= 1'b1;
                                big_cand_x      <= rand_x ^ 6'd7;
                                big_cand_y      <= rand_y ^ 5'd5;
                            end else begin
                                food_since_big <= food_since_big + 3'd1;
                            end

                            finding_food <= 1'b1;
                            candidate_x  <= rand_x;
                            candidate_y  <= rand_y;

                            food_x <= 6'd0;
                            food_y <= 5'd0;
                        end
                    end
                end else if (finding_food) begin
                    if (!food_on_body && !food_on_trap &&
                        !(big_apple_active && candidate_x == big_apple_x && candidate_y == big_apple_y) &&
                        candidate_x >= 6'd7 && candidate_x <= 6'd32 &&
                        candidate_y >= 5'd2 && candidate_y <= 5'd27) begin
                        food_x       <= candidate_x;
                        food_y       <= candidate_y;
                        finding_food <= 1'b0;
                    end else begin
                        candidate_x <= rand_x;
                        candidate_y <= rand_y;
                    end
                end else if (finding_big) begin
                    if (!big_on_body && !big_on_trap &&
                        !(big_cand_x == food_x && big_cand_y == food_y) &&
                        big_cand_x >= 6'd7 && big_cand_x <= 6'd32 &&
                        big_cand_y >= 5'd2 && big_cand_y <= 5'd27) begin
                        big_apple_x     <= big_cand_x;
                        big_apple_y     <= big_cand_y;
                        big_apple_timer <= 6'd50;
                        finding_big     <= 1'b0;
                    end else begin
                        big_cand_x <= rand_x;
                        big_cand_y <= rand_y;
                    end
                end

            end else if (state == GAME_OVER || state == WIN_ST) begin
                collision <= 1'b0;
            end
        end
    end
endmodule