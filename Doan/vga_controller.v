module vga_controller (
    input clk_50mhz,
    input reset,
    output reg vga_hs,
    output reg vga_vs,
    output vga_blank_n,
    output vga_sync_n,
    output vga_clk,
    output [9:0] h_count,
    output [9:0] v_count,
    output video_on
);

reg clk_25mhz;

always @(posedge clk_50mhz or posedge reset) begin
    if (reset)
        clk_25mhz <= 0;
    else
        clk_25mhz <= ~clk_25mhz;
end

assign vga_clk = clk_25mhz;

reg [9:0] h_cnt;
reg [9:0] v_cnt;

always @(posedge clk_25mhz or posedge reset) begin
    if (reset) begin
        h_cnt <= 0;
        v_cnt <= 0;
    end else begin
        if (h_cnt == 799) begin
            h_cnt <= 0;
            if (v_cnt == 524)
                v_cnt <= 0;
            else
                v_cnt <= v_cnt + 1;
        end else begin
            h_cnt <= h_cnt + 1;
        end
    end
end

always @(posedge clk_25mhz or posedge reset) begin
    if (reset) begin
        vga_hs <= 1;
        vga_vs <= 1;
    end else begin
        vga_hs <= ~(h_cnt >= 656 && h_cnt < 752);
        vga_vs <= ~(v_cnt >= 490 && v_cnt < 492);
    end
end

assign video_on = (h_cnt < 640) && (v_cnt < 480);
assign vga_blank_n = video_on;
assign vga_sync_n = 1'b0;
assign h_count = h_cnt;
assign v_count = v_cnt;

endmodule