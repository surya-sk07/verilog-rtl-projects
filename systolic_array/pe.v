module pe #(
    parameter DATA_W = 8,
    parameter ACC_W  = 32
) (
    input clk,
    input rst,
    input clr,
    input en,
    input signed [DATA_W-1:0] a_in,
    input signed [DATA_W-1:0] b_in,
    output reg signed [DATA_W-1:0] a_out,
    output reg signed [DATA_W-1:0] b_out,
    output reg signed [ACC_W-1:0] acc
);
    
    always @(posedge clk) begin
        if (rst || clr) begin
            a_out <= 0;
            b_out <= 0;
            acc <= 0;
        end
        else if (en) begin
            acc <= acc + (a_in * b_in);
            a_out <= a_in;
            b_out <= b_in;
        end
    end
endmodule