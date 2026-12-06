module debounce #(
    parameter [19:0] CNT_MAX = 20'd499_999
) (
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output reg  btn_pulse
);
    reg [19:0] cnt;
    reg        sync0, sync1;
    reg        btn_stable;
    reg        btn_prev;

    always @(posedge clk) begin
        if (rst) begin
            sync0      <= 1'b0;
            sync1      <= 1'b0;
            cnt        <= 20'd0;
            btn_stable <= 1'b0;
            btn_prev   <= 1'b0;
            btn_pulse  <= 1'b0;
        end else begin
            sync0 <= btn_in;
            sync1 <= sync0;

            if (sync1 == btn_stable) begin
                cnt <= 20'd0;
            end else begin
                if (cnt == CNT_MAX) begin
                    btn_stable <= sync1;
                    cnt        <= 20'd0;
                end else begin
                    cnt <= cnt + 20'd1;
                end
            end

            btn_prev  <= btn_stable;
            btn_pulse <= btn_stable & ~btn_prev;
        end
    end
endmodule
