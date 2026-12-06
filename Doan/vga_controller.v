module vga_controller (
    input        clk_50mhz,
    input        reset,
    output reg   vga_hs,
    output reg   vga_vs,
    output       vga_blank_n,
    output       vga_sync_n,
    output       vga_clk,
    output [9:0] h_count,
    output [9:0] v_count,
    output       video_on
);

    reg       rst_s0, rst_sync;
    reg       pix_clk;
    reg [9:0] h_cnt;
    reg [9:0] v_cnt;

    wire [9:0] next_h = (h_cnt == 10'd799) ? 10'd0 : (h_cnt + 10'd1);
    wire [9:0] next_v = (h_cnt == 10'd799) ? ((v_cnt == 10'd524) ? 10'd0 : (v_cnt + 10'd1)) : v_cnt;

    always @(posedge clk_50mhz) begin
        rst_s0   <= reset;
        rst_sync <= rst_s0;

        if (rst_sync) begin
            pix_clk <= 1'b0;
            h_cnt   <= 10'd0;
            v_cnt   <= 10'd0;
            vga_hs  <= 1'b1;
            vga_vs  <= 1'b1;
        end else begin
            pix_clk <= ~pix_clk;
            // Update pixel coordinates & syncs on falling edge of vga_clk (1 -> 0)
            // so ADV7123 DAC samples stable RGB & BLANK on rising edge (0 -> 1) with 20ns setup/hold
            if (pix_clk) begin
                h_cnt  <= next_h;
                v_cnt  <= next_v;
                vga_hs <= ~((next_h >= 10'd656) && (next_h < 10'd752));
                vga_vs <= ~((next_v >= 10'd490) && (next_v < 10'd492));
            end
        end
    end

    assign vga_clk     = pix_clk;
    assign video_on    = (h_cnt < 10'd640) && (v_cnt < 10'd480);
    assign vga_blank_n = video_on;
    assign vga_sync_n  = 1'b0;
    assign h_count     = h_cnt;
    assign v_count     = v_cnt;

endmodule