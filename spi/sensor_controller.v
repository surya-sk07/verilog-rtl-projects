module sensor_controller #(
    parameter CLKS_PER_HALF_BIT = 4
)(
    input  wire       clk,
    input  wire       rst_n,

    // SPI Mode configuration (passed straight to spi_master)
    input  wire       cpol,
    input  wire       cpha,

    // User interface (high-level read request)
    input  wire       read_req,      // Pulse high for 1 clk to read a register
    input  wire [6:0] reg_addr,      // 7-bit register address (e.g., 7'h00 or 7'h01)
    output reg  [7:0] read_data,     // Data returned by the sensor
    output reg        data_valid,    // Pulses high for 1 clk when read_data is ready
    output reg        busy,          // High while a sensor transaction is running

    // SPI physical pins
    output reg        cs_n,
    output wire       sclk,
    output wire       mosi,
    input  wire       miso
);

    // State encoding (5 clean states)
    localparam IDLE        = 3'd0;
    localparam ASSERT_CS   = 3'd1;
    localparam SEND_CMD    = 3'd2;
    localparam READ_DATA   = 3'd3;
    localparam DEASSERT_CS = 3'd4;

    reg [2:0] state;

    // Signals connecting FSM <-> spi_master
    reg        spi_start;
    reg  [7:0] spi_tx_data;
    wire [7:0] spi_rx_data;
    wire       spi_busy;
    wire       spi_done;

    // Instantiate the SPI Master Core you already built and verified!
    spi_master #(
        .CLKS_PER_HALF_BIT(CLKS_PER_HALF_BIT)
    ) u_spi_master (
        .clk     (clk),
        .rst_n   (rst_n),
        .cpol    (cpol),
        .cpha    (cpha),
        .start   (spi_start),
        .tx_data (spi_tx_data),
        .rx_data (spi_rx_data),
        .busy    (spi_busy),
        .done    (spi_done),
        .sclk    (sclk),
        .mosi    (mosi),
        .miso    (miso)
    );

    // Latch the requested address in case the user changes reg_addr mid-transfer
    reg [6:0] addr_latch;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= IDLE;
            cs_n        <= 1'b1;      // Chip select is active-low (1 = deselected)
            spi_start   <= 1'b0;
            spi_tx_data <= 8'h00;
            read_data   <= 8'h00;
            data_valid  <= 1'b0;
            busy        <= 1'b0;
            addr_latch  <= 7'd0;
        end else begin
            // Default 1-cycle pulse signals
            spi_start  <= 1'b0;
            data_valid <= 1'b0;

            case (state)
                IDLE: begin
                    cs_n <= 1'b1;
                    busy <= 1'b0;
                    if (read_req) begin
                        addr_latch <= reg_addr;
                        busy       <= 1'b1;
                        state      <= ASSERT_CS;
                    end
                end

                ASSERT_CS: begin
                    // Pull CS low, load Read command (MSB=1 + 7-bit address), and kick off Byte 1
                    cs_n        <= 1'b0;
                    spi_tx_data <= {1'b1, addr_latch};
                    spi_start   <= 1'b1;
                    state       <= SEND_CMD;
                end

                SEND_CMD: begin
                    // Wait for Byte 1 (Command) to finish
                    if (spi_done) begin
                        // Immediately kick off Byte 2 (Dummy byte 0x00) to clock out the sensor data
                        spi_tx_data <= 8'h00;
                        spi_start   <= 1'b1;
                        state       <= READ_DATA;
                    end
                end

                READ_DATA: begin
                    // Wait for Byte 2 (Data) to finish
                    if (spi_done) begin
                        read_data <= spi_rx_data;
                        state     <= DEASSERT_CS;
                    end
                end

                DEASSERT_CS: begin
                    // End the SPI transaction cleanly
                    cs_n       <= 1'b1;
                    data_valid <= 1'b1;
                    busy       <= 1'b0;
                    state      <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule