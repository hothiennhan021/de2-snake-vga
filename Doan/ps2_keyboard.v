module ps2_keyboard (
    input  wire clk,
    input  wire rst,
    input  wire ps2_clk,
    input  wire ps2_dat,
    output reg  key_up,
    output reg  key_down,
    output reg  key_left,
    output reg  key_right,
    output reg  key_enter,
    output reg  key_p,
    output reg  key_s,
    output reg  key_l
);
    reg [2:0] clk_sync;
    reg [1:0] dat_sync;
    always @(posedge clk) begin
        if (rst) begin
            clk_sync <= 3'b111;
            dat_sync <= 2'b11;
        end else begin
            clk_sync <= {clk_sync[1:0], ps2_clk};
            dat_sync <= {dat_sync[0],   ps2_dat};
        end
    end
    wire clk_fall = clk_sync[2] & ~clk_sync[1];
    wire dat_in   = dat_sync[1];

    reg [3:0]  bit_cnt;
    reg [12:0] idle_cnt;
    reg [10:0] shift_reg;
    reg [10:0] frame;
    reg        frame_rdy;
    reg        extended;
    reg        release_f;

    wire [10:0] next_frame = {dat_in, shift_reg[10:1]};
    wire [7:0]  sc         = frame[8:1];

    // Shift register: collects 11 bits per PS/2 frame with start/stop/odd-parity & 100us idle recovery
    always @(posedge clk) begin
        frame_rdy <= 1'b0;
        if (rst) begin
            bit_cnt   <= 4'd0;
            idle_cnt  <= 13'd0;
            shift_reg <= 11'd0;
            frame     <= 11'd0;
        end else if (clk_fall) begin
            idle_cnt  <= 13'd0;
            shift_reg <= next_frame;
            if (bit_cnt == 4'd10) begin
                bit_cnt <= 4'd0;
                if ((next_frame[0] == 1'b0) && (next_frame[10] == 1'b1) && (^next_frame[9:1] == 1'b1)) begin
                    frame     <= next_frame;
                    frame_rdy <= 1'b1;
                end
            end else begin
                bit_cnt <= bit_cnt + 4'd1;
            end
        end else if (bit_cnt != 4'd0) begin
            if (clk_sync[2]) begin
                if (idle_cnt == 13'd5000) begin
                    bit_cnt  <= 4'd0;
                    idle_cnt <= 13'd0;
                end else begin
                    idle_cnt <= idle_cnt + 13'd1;
                end
            end else begin
                idle_cnt <= 13'd0;
            end
        end
    end

    // Decode scan codes and emit 1-cycle key pulses
    always @(posedge clk) begin
        key_up    <= 1'b0; key_down  <= 1'b0;
        key_left  <= 1'b0; key_right <= 1'b0;
        key_enter <= 1'b0; key_p     <= 1'b0;
        key_s     <= 1'b0; key_l     <= 1'b0;
        if (rst) begin
            extended  <= 1'b0;
            release_f <= 1'b0;
        end else if (frame_rdy) begin
            if (sc == 8'hE0) begin
                extended  <= 1'b1;
            end else if (sc == 8'hF0) begin
                release_f <= 1'b1;
            end else begin
                if (!release_f) begin
                    if (extended) begin
                        case (sc)
                            8'h75: key_up    <= 1'b1; // Up arrow
                            8'h72: key_down  <= 1'b1; // Down arrow
                            8'h6B: key_left  <= 1'b1; // Left arrow
                            8'h74: key_right <= 1'b1; // Right arrow
                            default: ;
                        endcase
                    end else begin
                        case (sc)
                            8'h5A: key_enter <= 1'b1; // Enter
                            8'h4D: key_p     <= 1'b1; // P = pause
                            8'h1B: key_s     <= 1'b1; // S = shield
                            8'h4B: key_l     <= 1'b1; // L = slow
                            default: ;
                        endcase
                    end
                end
                extended  <= 1'b0;
                release_f <= 1'b0;
            end
        end
    end
endmodule
