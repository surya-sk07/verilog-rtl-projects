module spi_master #(
    parameter CLKS_PER_HALF_BIT = 4
) (
    input clk, 
    input rst_n,

    // Mode config
    input cpol, 
    input cpha,
    
    // Control interface (to Sensor FSM)
    input start,
    input [7:0] tx_data,
    output reg [7:0] rx_data,
    output reg busy,
    output reg done,

    // SPI Physical Pins (CS in Sensor FSM)
    output reg sclk,
    output reg mosi,
    input miso
);

    reg [4:0] edge_count;
    reg [7:0] tx_shift;
    reg [7:0] rx_shift;

    reg [$clog2(CLKS_PER_HALF_BIT)-1:0] clk_cnt;
    wire half_tick = (clk_cnt == CLKS_PER_HALF_BIT - 1);

    wire is_leading_edge = (sclk == cpol);
    wire is_trailing_edge = (sclk != cpol);

    wire sample_en = (cpha == 1'b0)? is_leading_edge: is_trailing_edge;
    wire shift_en = (cpha == 1'b0)? is_trailing_edge: is_leading_edge;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk <= 1'b0;
            mosi <= 1'b0;
            busy <= 1'b0;
            done <= 1'b0;
            rx_data <= 8'h00;
            tx_shift <= 8'h00;
            rx_shift <= 8'h00;
            edge_count <= 5'd0;
            clk_cnt <= 0;
        end
        else begin
            done <= 1'b0;

            if (!busy) begin
                sclk <= cpol;
                clk_cnt <= 1'b0;

                if (start) begin
                    busy <= 1'b1;
                    tx_shift <= tx_data;
                    edge_count <= 5'd0;

                    // Crucial CPHA=0 rule: Bit 7 must be on MOSI BEFORE the 1st clock edge!
                    if (cpha == 1'b0) begin
                        mosi <= tx_data[7];
                        tx_shift <= {tx_data[6:0], 1'b0};
                    end
                end
            end
            else begin
                if (half_tick) begin
                    clk_cnt <= 1'b0;
                    sclk <= ~sclk;
                    edge_count <= edge_count+ 5'd1;

                    if (sample_en) begin
                        rx_shift <= {rx_shift[6:0], miso};
                    end

                    if (shift_en) begin
                        mosi <= tx_shift[7];
                        tx_shift <= {tx_shift[6:0], 1'b0};
                    end

                    if (edge_count == 5'd15) begin
                        busy <= 1'b0;
                        done <= 1'b1;
                        sclk <= cpol;
                        rx_data <= sample_en? {rx_shift[6:0], miso} : rx_shift;
                    end
                end
                else begin
                    clk_cnt <= clk_cnt + 1'b1;
                end
            end
        end
    end
    
endmodule