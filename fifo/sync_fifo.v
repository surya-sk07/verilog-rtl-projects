module sync_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
) (
    input clk,
    input rst_n,
    input w_en,
    input [DATA_WIDTH-1:0] din,
    input r_en,
    output [DATA_WIDTH-1:0] dout,
    output full,
    output empty
);
    localparam DEPTH = 1 << ADDR_WIDTH;

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_WIDTH:0] w_ptr;
    reg [ADDR_WIDTH:0] r_ptr;

    wire w_fire = w_en && !full;
    wire r_fire = r_en && !empty;

    assign empty = (w_ptr == r_ptr);
    assign full = (w_ptr[ADDR_WIDTH] != r_ptr[ADDR_WIDTH]) && (w_ptr[ADDR_WIDTH-1:0] == r_ptr[ADDR_WIDTH-1:0]);
    assign dout = mem[r_ptr[ADDR_WIDTH-1:0]];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_ptr <= {(ADDR_WIDTH+1){1'b0}};
            r_ptr <= {(ADDR_WIDTH+1){1'b0}};
        end
        else begin
            if (w_fire) begin
                mem[w_ptr[ADDR_WIDTH-1:0]] <= din;
                w_ptr <= w_ptr + 1'b1;
            end
            if (r_fire) begin
                r_ptr <= r_ptr + 1'b1;
            end
        end
    end

endmodule