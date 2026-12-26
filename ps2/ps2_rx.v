module ps2_rx (
    input clk,
    input rst_n,
    input ps2_clk,
    input ps2_data,
    output reg [7:0] scan_code,
    output reg rx_valid
);
    
    reg [1:0] ps2_clk_ff;
    reg ps2_clk_sync;
    reg ps2_data_ff;
    reg ps2_data_sync;

    wire ps2_clk_negedge = (ps2_clk_sync && !ps2_clk_ff[1])? 1'b1: 1'b0;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ps2_clk_ff <= 2'b11;
            ps2_clk_sync <= 1'b1;
            ps2_data_ff <= 1'b1;
            ps2_data_sync <= 1'b1;
        end
        else begin
            ps2_clk_ff[0] <= ps2_clk;
            ps2_clk_ff[1] <= ps2_clk_ff[0];
            ps2_clk_sync <= ps2_clk_ff[1];

            ps2_data_ff <= ps2_data;
            ps2_data_sync <= ps2_data_ff;
        end
    end

    reg [10:0] shift_reg;
    reg [3:0] bit_cnt;

    wire [10:0] next_shift = {ps2_data_sync, shift_reg[10:1]};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_valid <= 1'b0;
            shift_reg <= 11'b0;
            bit_cnt <= 4'b0;
            scan_code <= 8'b0;
        end
        else begin
            rx_valid <= 1'b0;
            if (ps2_clk_negedge) begin
                shift_reg <= next_shift;
                if (bit_cnt == 4'd10) begin
                    bit_cnt <= 4'd0;
                    if (!next_shift[0] && next_shift[10] && ^next_shift[9:1]) begin
                        scan_code <= next_shift[8:1];
                        rx_valid <= 1'b1;
                    end
                end
                else if (bit_cnt != 4'd0 || ps2_data_sync == 1'b0)
                    bit_cnt <= bit_cnt + 1'b1;
            end

        end
    end
endmodule