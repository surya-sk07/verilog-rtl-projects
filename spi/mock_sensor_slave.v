module mock_sensor_slave (
    input  wire cpol,
    input  wire cpha,
    input  wire cs_n,
    input  wire sclk,
    input  wire mosi,
    output reg  miso
);
    reg [7:0] regs [0:1];
    initial begin
        regs[0] = 8'hE5; // DEVID
        regs[1] = 8'h42; // Fake sensor data
    end

    reg [7:0] rx_shift;
    reg [7:0] tx_shift;
    reg [3:0] bit_cnt;
    reg       byte_idx;

    wire sample_on_pos = (cpol == cpha);

    // Reset/deselect on CS_n edges
    always @(negedge cs_n or posedge cs_n) begin
        if (cs_n) begin
            miso     <= 1'bz;
            bit_cnt  <= 4'd0;
            byte_idx <= 1'b0;
        end else begin
            rx_shift <= 8'h00;
            tx_shift <= 8'h00;
            bit_cnt  <= 4'd0;
            byte_idx <= 1'b0;
            miso     <= 1'b0;
        end
    end

    // Combined single SCLK block (sampling + shifting)
    always @(posedge sclk or negedge sclk) begin
        if (!cs_n) begin
            if ((sample_on_pos && sclk) || (!sample_on_pos && !sclk)) begin
                // Sample edge
                rx_shift <= {rx_shift[6:0], mosi};

                if (bit_cnt == 4'd7) begin
                    bit_cnt <= 4'd0;
                    if (byte_idx == 1'b0) begin
                        if (rx_shift[6] == 1'b1) begin
                            tx_shift <= regs[mosi];
                            if (cpha == 1'b0)
                                miso <= regs[mosi][7];
                        end
                        byte_idx <= 1'b1;
                    end
                end else begin
                    bit_cnt <= bit_cnt + 4'd1;
                end
            end else begin
                // Shift edge
                miso     <= tx_shift[7];
                tx_shift <= {tx_shift[6:0], 1'b0};
            end
        end
    end
endmodule