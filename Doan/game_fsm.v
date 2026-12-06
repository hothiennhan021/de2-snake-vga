module game_fsm (
    input  wire        clk,
    input  wire        rst,
    input  wire        button_start,
    input  wire        button_pause,
    input  wire        collision,
    input  wire        win,
    input  wire [1:0]  sw_level,
    output reg  [2:0]  state,
    output reg  [1:0]  level
);
    localparam MENU      = 3'd0;
    localparam PLAYING   = 3'd1;
    localparam GAME_OVER = 3'd2;
    localparam WIN_ST    = 3'd3;
    localparam PAUSE     = 3'd4;

    always @(posedge clk) begin
        if (rst) begin
            state <= MENU;
            level <= 2'd0;
        end else begin
            case (state)
                MENU:
                    if (button_start) begin
                        state <= PLAYING;
                        level <= sw_level;
                    end
                PLAYING:
                    if (win)
                        state <= WIN_ST;
                    else if (collision)
                        state <= GAME_OVER;
                    else if (button_pause)
                        state <= PAUSE;
                PAUSE:
                    if (win)
                        state <= WIN_ST;
                    else if (collision)
                        state <= GAME_OVER;
                    else if (button_pause || button_start)
                        state <= PLAYING;
                GAME_OVER:
                    if (button_start)
                        state <= MENU;
                WIN_ST:
                    if (button_start)
                        state <= MENU;
                default:
                    state <= MENU;
            endcase
        end
    end
endmodule
