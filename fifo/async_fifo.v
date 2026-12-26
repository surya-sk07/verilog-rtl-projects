module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
)(
    input wclk, wrst_n, w_en,
    input [DATA_WIDTH-1:0] din,
    output full,
    input rclk, rrst_n, r_en,
    output [DATA_WIDTH-1:0] dout,
    output empty
);
    localparam DEPTH = 1 << ADDR_WIDTH;

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    reg  [ADDR_WIDTH:0] w_bin, w_gray;
    reg  [ADDR_WIDTH:0] r_bin, r_gray;
    reg  [ADDR_WIDTH:0] r_gray_s1, r_gray_wclk; // rclk -> wclk sync
    reg  [ADDR_WIDTH:0] w_gray_s1, w_gray_rclk; // wclk -> rclk sync

    wire [ADDR_WIDTH:0] w_bin_next  = w_bin + (w_en && !full);
    wire [ADDR_WIDTH:0] w_gray_next = (w_bin_next >> 1) ^ w_bin_next;

    wire [ADDR_WIDTH:0] r_bin_next  = r_bin + (r_en && !empty);
    wire [ADDR_WIDTH:0] r_gray_next = (r_bin_next >> 1) ^ r_bin_next;

    // Flags in their respective clock domains
    assign empty = (r_gray == w_gray_rclk);
    assign full  = (w_gray_next == {~r_gray_wclk[ADDR_WIDTH:ADDR_WIDTH-1], r_gray_wclk[ADDR_WIDTH-2:0]});

    // Write domain (wclk)
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            w_bin       <= {(ADDR_WIDTH+1){1'b0}};
            w_gray      <= {(ADDR_WIDTH+1){1'b0}};
            r_gray_s1   <= {(ADDR_WIDTH+1){1'b0}};
            r_gray_wclk <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            if (w_en && !full) begin
                mem[w_bin[ADDR_WIDTH-1:0]] <= din;
            end
            w_bin  <= w_bin_next;
            w_gray <= w_gray_next;

            // 2-FF synchronizer for read pointer
            r_gray_s1   <= r_gray;
            r_gray_wclk <= r_gray_s1;
        end
    end

    // Read domain (rclk)
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            r_bin       <= {(ADDR_WIDTH+1){1'b0}};
            r_gray      <= {(ADDR_WIDTH+1){1'b0}};
            w_gray_s1   <= {(ADDR_WIDTH+1){1'b0}};
            w_gray_rclk <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            r_bin  <= r_bin_next;
            r_gray <= r_gray_next;

            // 2-FF synchronizer for write pointer
            w_gray_s1   <= w_gray;
            w_gray_rclk <= w_gray_s1;
        end
    end

    // Combinational read port (zero-latency view of current read slot)
    assign dout = mem[r_bin[ADDR_WIDTH-1:0]];
    
endmodule