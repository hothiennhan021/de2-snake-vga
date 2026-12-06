module game_draw (
    input  wire        video_on,
    input  wire [9:0]  h_count,
    input  wire [9:0]  v_count,
    input  wire [2:0]  state,
    input  wire [1:0]  level,
    input  wire [5:0]  apple_x,
    input  wire [4:0]  apple_y,
    input  wire [5:0]  head_x,
    input  wire [4:0]  head_y,
    input  wire        is_body,
    input  wire        trap_on,
    input  wire        big_apple_on,
    input  wire        shield_active,
    output reg  [9:0]  vga_r,
    output reg  [9:0]  vga_g,
    output reg  [9:0]  vga_b
);
    localparam MENU      = 3'd0;
    localparam PLAYING   = 3'd1;
    localparam GAME_OVER = 3'd2;
    localparam WIN_ST    = 3'd3;
    localparam PAUSE     = 3'd4;

    // Màu cố định cho các game object
    localparam [9:0] COLOR_HEAD_R     = 10'h3FF, COLOR_HEAD_G     = 10'h3FF, COLOR_HEAD_B     = 10'h000;
    localparam [9:0] COLOR_FOOD_R     = 10'h3FF, COLOR_FOOD_G     = 10'h000, COLOR_FOOD_B     = 10'h000;
    localparam [9:0] COLOR_BIG_APL_R  = 10'h3FF, COLOR_BIG_APL_G  = 10'h1C0, COLOR_BIG_APL_B  = 10'h000;
    localparam [9:0] COLOR_TRAP_R     = 10'h280, COLOR_TRAP_G     = 10'h000, COLOR_TRAP_B     = 10'h280;
    localparam [9:0] COLOR_TRAP_EDG_R = 10'h3FF, COLOR_TRAP_EDG_G = 10'h3FF, COLOR_TRAP_EDG_B = 10'h3FF;

    wire [5:0] grid_x = h_count[9:4];
    wire [4:0] grid_y = v_count[8:4];

    wire hud_band  = (grid_y == 5'd0) || (grid_y == 5'd29) ||
                     (grid_x < 6'd6)  || (grid_x > 6'd33);
    wire wall_on   = !hud_band && ((grid_x == 6'd6) || (grid_x == 6'd33) ||
                                   (grid_y == 5'd1) || (grid_y == 5'd28));
    wire apple_on  = (grid_x == apple_x)  && (grid_y == apple_y);
    wire head_on   = (grid_x == head_x)   && (grid_y == head_y);
    wire head_edge = head_on && (
        (h_count[3:0] == 4'd0) || (h_count[3:0] == 4'd15) ||
        (v_count[3:0] == 4'd0) || (v_count[3:0] == 4'd15));
    wire trap_edge = trap_on && (
        (h_count[3:0] == 4'd0)  || (h_count[3:0] == 4'd15) ||
        (v_count[3:0] == 4'd0)  || (v_count[3:0] == 4'd15));

    wire stripe = h_count[4] ^ v_count[4];

    reg [9:0] wall_r, wall_g, wall_b;
    always @(*) begin
        case (level)
            2'd0: begin wall_r=10'h000; wall_g=10'h000; wall_b=10'h3FF; end 
            2'd1: begin wall_r=10'h000; wall_g=10'h3FF; wall_b=10'h3FF; end 
            2'd2: begin wall_r=10'h200; wall_g=10'h000; wall_b=10'h3FF; end 
            2'd3: begin wall_r=10'h3FF; wall_g=10'h000; wall_b=10'h000; end 
            default: begin wall_r=10'h000; wall_g=10'h000; wall_b=10'h3FF; end
        endcase
    end

    reg [9:0] body_r, body_g, body_b;
    always @(*) begin
        case (level)
            2'd0: begin body_r=10'h000; body_g=10'h3FF; body_b=10'h000; end 
            2'd1: begin body_r=10'h000; body_g=10'h3FF; body_b=10'h100; end 
            2'd2: begin body_r=10'h000; body_g=10'h200; body_b=10'h3FF; end 
            2'd3: begin body_r=10'h000; body_g=10'h3FF; body_b=10'h3FF; end 
            default: begin body_r=10'h000; body_g=10'h3FF; body_b=10'h000; end
        endcase
    end

    reg [9:0] bg_r, bg_g, bg_b;
    always @(*) begin
        case (level)
            2'd0: begin bg_r=10'h000; bg_g=10'h000; bg_b=10'h000; end
            2'd1: begin bg_r=10'h000; bg_g=10'h020; bg_b=10'h000; end
            2'd2: begin bg_r=10'h000; bg_g=10'h000; bg_b=10'h040; end
            2'd3: begin bg_r=10'h020; bg_g=10'h020; bg_b=10'h020; end
            default: begin bg_r=10'h000; bg_g=10'h000; bg_b=10'h000; end
        endcase
    end

    // ---- LOGIC VẼ KÝ HIỆU PAUSE ----
    wire draw_pause_left  = (grid_x == 6'd19) && (grid_y >= 5'd13 && grid_y <= 5'd16);
    wire draw_pause_right = (grid_x == 6'd21) && (grid_y >= 5'd13 && grid_y <= 5'd16);
    wire draw_pause       = draw_pause_left | draw_pause_right;

    reg [9:0] game_r, game_g, game_b;
    always @(*) begin
        if (hud_band) begin
            case (state)
                PLAYING:   begin game_r=10'h040; game_g=10'h040; game_b=10'h080; end
                GAME_OVER: begin game_r=10'h100; game_g=10'h010; game_b=10'h010; end
                WIN_ST:    begin game_r=10'h080; game_g=10'h0A0; game_b=10'h010; end
                PAUSE:     begin game_r=10'h050; game_g=10'h050; game_b=10'h050; end
                default:   begin game_r=10'h020; game_g=10'h060; game_b=10'h060; end
            endcase
        end else if (wall_on) begin
            game_r = wall_r; game_g = wall_g; game_b = wall_b;
        end else if (state == PAUSE && draw_pause) begin 
            game_r = 10'h3FF; game_g = 10'h3FF; game_b = 10'h3FF; 
        end else if (trap_edge) begin
            game_r = COLOR_TRAP_EDG_R; game_g = COLOR_TRAP_EDG_G; game_b = COLOR_TRAP_EDG_B;
        end else if (trap_on) begin
            game_r = COLOR_TRAP_R;    game_g = COLOR_TRAP_G;    game_b = COLOR_TRAP_B;
        end else if (big_apple_on) begin
            game_r = COLOR_BIG_APL_R; game_g = COLOR_BIG_APL_G; game_b = COLOR_BIG_APL_B;
        end else if (apple_on) begin
            game_r = COLOR_FOOD_R;    game_g = COLOR_FOOD_G;    game_b = COLOR_FOOD_B;
        end else if (head_on && shield_active && head_edge) begin
            game_r = 10'h000;         game_g = 10'h3FF;         game_b = 10'h3FF;
        end else if (head_on) begin
            game_r = COLOR_HEAD_R;    game_g = COLOR_HEAD_G;    game_b = COLOR_HEAD_B;
        end else if (is_body) begin
            game_r = body_r; game_g = body_g; game_b = body_b;
        end else begin
            game_r = bg_r; game_g = bg_g; game_b = bg_b;
        end
    end

    // ---- LOGIC VẼ CHỮ "SNAKE" CHO MENU ----
    wire draw_S = (h_count >= 200 && h_count <= 230 && v_count >= 220 && v_count <= 230) || 
                  (h_count >= 200 && h_count <= 210 && v_count >= 220 && v_count <= 245) || 
                  (h_count >= 200 && h_count <= 230 && v_count >= 240 && v_count <= 250) || 
                  (h_count >= 220 && h_count <= 230 && v_count >= 240 && v_count <= 270) || 
                  (h_count >= 200 && h_count <= 230 && v_count >= 260 && v_count <= 270);   
                  
    wire draw_N = (h_count >= 250 && h_count <= 260 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 270 && h_count <= 280 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 255 && h_count <= 265 && v_count >= 230 && v_count <= 245) || 
                  (h_count >= 265 && h_count <= 275 && v_count >= 245 && v_count <= 260);   

    wire draw_A = (h_count >= 300 && h_count <= 310 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 320 && h_count <= 330 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 300 && h_count <= 330 && v_count >= 220 && v_count <= 230) || 
                  (h_count >= 300 && h_count <= 330 && v_count >= 240 && v_count <= 250);   

    wire draw_K = (h_count >= 350 && h_count <= 360 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 360 && h_count <= 370 && v_count >= 235 && v_count <= 255) || 
                  (h_count >= 370 && h_count <= 380 && v_count >= 220 && v_count <= 240) || 
                  (h_count >= 370 && h_count <= 380 && v_count >= 250 && v_count <= 270);   

    wire draw_E = (h_count >= 400 && h_count <= 410 && v_count >= 220 && v_count <= 270) || 
                  (h_count >= 400 && h_count <= 430 && v_count >= 220 && v_count <= 230) || 
                  (h_count >= 400 && h_count <= 425 && v_count >= 240 && v_count <= 250) || 
                  (h_count >= 400 && h_count <= 430 && v_count >= 260 && v_count <= 270);   

    wire text_snake = draw_S | draw_N | draw_A | draw_K | draw_E;

    // ---- LOGIC VẼ CHỮ "WIN" CHO MÀN HÌNH CHIẾN THẮNG ----
    wire draw_W = (h_count >= 250 && h_count <= 260 && v_count >= 220 && v_count <= 270) || // Trái
                  (h_count >= 290 && h_count <= 300 && v_count >= 220 && v_count <= 270) || // Phải
                  (h_count >= 270 && h_count <= 280 && v_count >= 240 && v_count <= 270) || // Giữa
                  (h_count >= 250 && h_count <= 300 && v_count >= 260 && v_count <= 270);   // Đáy nối

    wire draw_I = (h_count >= 315 && h_count <= 325 && v_count >= 220 && v_count <= 270);

    wire draw_N_win = (h_count >= 340 && h_count <= 350 && v_count >= 220 && v_count <= 270) || // Trái
                      (h_count >= 370 && h_count <= 380 && v_count >= 220 && v_count <= 270) || // Phải
                      (h_count >= 350 && h_count <= 360 && v_count >= 230 && v_count <= 250) || // Chéo trên
                      (h_count >= 360 && h_count <= 370 && v_count >= 245 && v_count <= 265);   // Chéo dưới

    wire text_win = draw_W | draw_I | draw_N_win;

    // Final pixel selection with overlays
    always @(*) begin
        if (!video_on) begin
            vga_r = 10'd0; vga_g = 10'd0; vga_b = 10'd0;
        end else begin
            case (state)
                MENU: begin
                    if (((h_count >= 10'd160 && h_count <= 10'd479) &&
                         (v_count >= 10'd160 && v_count <= 10'd320)) &&
                        ((h_count <= 10'd163 || h_count >= 10'd476) ||
                         (v_count <= 10'd163 || v_count >= 10'd317))) begin
                        vga_r = 10'h000; vga_g = 10'h3FF; vga_b = 10'h3FF;
                    end else if (h_count >= 10'd164 && h_count <= 10'd475 &&
                                 v_count >= 10'd164 && v_count <= 10'd316) begin
                        if (text_snake) begin
                            vga_r = 10'h3FF; vga_g = 10'h3FF; vga_b = 10'h000;
                        end else begin
                            vga_r = stripe ? 10'h000 : 10'h010;
                            vga_g = stripe ? 10'h060 : 10'h020;
                            vga_b = stripe ? 10'h060 : 10'h020;
                        end
                    end else begin
                        vga_r = 10'h010; vga_g = 10'h010; vga_b = 10'h050;
                    end
                end

                GAME_OVER: begin
                    vga_r = {1'b0, game_r[9:1]};
                    vga_g = {1'b0, game_g[9:1]};
                    vga_b = {1'b0, game_b[9:1]};
                end

                WIN_ST: begin
                    // Hộp thoại chiến thắng ở giữa màn hình
                    if (((h_count >= 10'd230 && h_count <= 10'd410) &&
                         (v_count >= 10'd190 && v_count <= 10'd300)) &&
                        ((h_count <= 10'd233 || h_count >= 10'd407) ||
                         (v_count <= 10'd193 || v_count >= 10'd297))) begin
                        // Viền hộp màu Vàng rực (Gold)
                        vga_r = 10'h3FF; vga_g = 10'h3FF; vga_b = 10'h000;
                    end else if (h_count >= 10'd234 && h_count <= 10'd406 &&
                                 v_count >= 10'd194 && v_count <= 10'd296) begin
                        // Bên trong hộp
                        if (text_win) begin
                            // Chữ WIN màu Trắng để nổi bật
                            vga_r = 10'h3FF; vga_g = 10'h3FF; vga_b = 10'h3FF;
                        end else begin
                            // Nền sọc mờ tông Vàng đậm sang trọng
                            vga_r = stripe ? 10'h180 : 10'h000;
                            vga_g = stripe ? 10'h180 : 10'h000;
                            vga_b = 10'h000;
                        end
                    end else begin
                        // Làm tối khung cảnh game bên ngoài hộp thoại (Dim 50%)
                        vga_r = {1'b0, game_r[9:1]};
                        vga_g = {1'b0, game_g[9:1]};
                        vga_b = {1'b0, game_b[9:1]};
                    end
                end

                PAUSE: begin
                    if (h_count[0] ^ v_count[0]) begin
                        vga_r = game_r; vga_g = game_g; vga_b = game_b;
                    end else begin
                        vga_r = 10'h020; vga_g = 10'h020; vga_b = 10'h020;
                    end
                end

                default: begin 
                    vga_r = game_r; vga_g = game_g; vga_b = game_b;
                end
            endcase
        end
    end
endmodule