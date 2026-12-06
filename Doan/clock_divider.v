module clock_divider (
    input  wire        clk,
    input  wire        rst,
    input  wire        enable,
    input  wire        clear,
    input  wire [6:0]  score,
    input  wire        slow,
    output reg         game_tick
);
    reg [23:0] base_count;
    reg [23:0] max_count;
    reg [23:0] counter;

    always @(*) begin
        case (score)
            7'd0:  base_count = 24'd10_000_000;
            7'd1:  base_count = 24'd9_500_000;
            7'd2:  base_count = 24'd9_000_000;
            7'd3:  base_count = 24'd8_500_000;
            7'd4:  base_count = 24'd8_000_000;
            7'd5:  base_count = 24'd7_500_000;
            7'd6:  base_count = 24'd7_000_000;
            7'd7:  base_count = 24'd6_500_000;
            7'd8:  base_count = 24'd6_000_000;
            7'd9:  base_count = 24'd5_500_000;
            7'd10: base_count = 24'd5_000_000;
            7'd11: base_count = 24'd4_700_000;
            7'd12: base_count = 24'd4_400_000;
            7'd13: base_count = 24'd4_100_000;
            7'd14: base_count = 24'd3_800_000;
            7'd15: base_count = 24'd3_500_000;
            7'd16: base_count = 24'd3_200_000;
            7'd17: base_count = 24'd2_900_000;
            7'd18: base_count = 24'd2_600_000;
            7'd19: base_count = 24'd2_300_000;
            default: base_count = 24'd2_000_000;
        endcase
        // slow = 1 extends period by 50% (1.5x), max 15M < 2^24
        max_count = slow ? (base_count + {1'b0, base_count[23:1]}) : base_count;
    end

    always @(posedge clk) begin
        if (rst || clear) begin
            counter   <= 24'd0;
            game_tick <= 1'b0;
        end else if (enable) begin
            if (counter >= max_count - 24'd1) begin
                counter   <= 24'd0;
                game_tick <= 1'b1;
            end else begin
                counter   <= counter + 24'd1;
                game_tick <= 1'b0;
            end
        end else begin
            game_tick <= 1'b0;
        end
    end
endmodule
