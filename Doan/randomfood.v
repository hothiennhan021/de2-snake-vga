module randomfood (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,
    output wire [5:0]  rand_x,
    output wire [4:0]  rand_y
);
    reg [15:0] lfsr;

    wire feedback = lfsr[15] ^ lfsr[14] ^ lfsr[12] ^ lfsr[3];

    always @(posedge clk) begin
        if (rst)
            lfsr <= 16'hACE1;
        else if (en)
            lfsr <= {lfsr[14:0], feedback};
    end

    assign rand_x = (lfsr[5:0]  >= 6'd40) ? lfsr[5:0]  - 6'd40 : lfsr[5:0];
    assign rand_y = (lfsr[12:8] >= 5'd30) ? lfsr[12:8] - 5'd30 : lfsr[12:8];
endmodule
