`timescale 1ns/1ps

module tb_spi_master;
    reg clk = 0;
    reg rst_n = 0;
    reg cpol, cpha;
    reg start = 0;
    reg [7:0] tx_data = 8'hA5;
    wire [7:0] rx_data;
    wire busy, done, sclk, mosi;

    wire miso = mosi;

    spi_master #(.CLKS_PER_HALF_BIT(2)) dut (
        .clk(clk), .rst_n(rst_n), 
        .cpol(cpol), .cpha(cpha), 
        .start(start), .tx_data(tx_data), .rx_data(rx_data), 
        .busy(busy), .done(done), 
        .sclk(sclk), .mosi(mosi), .miso(miso)
    ); 

    always #5 clk = ~clk;

    task test_mode;
        input mode_cpol;
        input mode_cpha;
        input [7:0] data;
        begin
            cpol = mode_cpol;
            cpha = mode_cpha;
            tx_data = data;
            repeat(4) @(posedge clk);

            @(posedge clk); start <= 1'b1;
            @(posedge clk); start <= 1'b0;

            @(posedge done);
            @(posedge clk);
            if (rx_data === data)
                $display("PASS | CPOL = %0b | CPHA = %0b | Sent = 0x%0h Received = 0x%0h", cpol, cpha, data, rx_data);
            else 
                $display("FAIL | CPOL = %0b | CPHA = %0b | Sent = 0x%0h Received = 0x%0h", cpol, cpha, data, rx_data);
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_spi_master);

        #20 rst_n = 1'b1;

        test_mode(0, 0, 8'hA5);
        test_mode(0, 1, 8'h3C);
        test_mode(1, 0, 8'hF0);
        test_mode(1, 1, 8'h5A);

        #40 $finish;
    end

endmodule