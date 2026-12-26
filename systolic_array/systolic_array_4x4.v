module systolic_array_4x4 #(
    parameter N = 4,
    parameter DATA_W = 8,
    parameter ACC_W = 32
) (
    input clk,
    input rst,
    input clr,
    input en,
    input signed [N*DATA_W-1:0] a_in,
    input signed [N*DATA_W-1:0] b_in,
    input signed [N*N*ACC_W-1:0] c_out
);

    // Extra index (0:N) gives each edge a clean place to connect
    wire signed [DATA_W-1:0] a_wire [0:N-1][0:N];
    wire signed [DATA_W-1:0] b_wire [0:N][0:N-1];

    genvar r, c;
    generate
        // Connect external inputs to the left edge (a_wire) and top edge (b_wire)
        for (r = 0; r < N; r = r + 1) begin : gen_row_in
            assign a_wire[r][0] = a_in[r*DATA_W +: DATA_W];
        end

        for (c = 0; c < N; c = c + 1) begin : gen_col_in
            assign b_wire[0][c] = b_in[c*DATA_W +: DATA_W];
        end

        // Instantiate the N x N grid of PEs
        for (r = 0; r < N; r = r + 1) begin : gen_row
            for (c = 0; c < N; c = c + 1) begin : gen_col
                pe #(
                    .DATA_W(DATA_W),
                    .ACC_W(ACC_W)
                ) u_pe (
                    .clk   (clk),
                    .rst   (rst),
                    .clr   (clr),
                    .en    (en),
                    .a_in  (a_wire[r][c]),
                    .b_in  (b_wire[r][c]),
                    .a_out (a_wire[r][c+1]),
                    .b_out (b_wire[r+1][c]),
                    .acc   (c_out[(r*N + c)*ACC_W +: ACC_W])
                );
            end
        end
    endgenerate
    
endmodule