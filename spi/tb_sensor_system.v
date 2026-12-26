`timescale 1ns/1ps

module tb_sensor_system;
    reg        clk = 0;
    reg        rst_n = 0;
    reg        cpol = 0;
    reg        cpha = 0;
    reg        read_req = 0;
    reg  [6:0] reg_addr = 7'h00;

    wire [7:0] read_data;
    wire       data_valid;
    wire       busy;
    wire       cs_n, sclk, mosi, miso;

    // 1. Sensor Controller (FSM + SPI Master)
    sensor_controller #(.CLKS_PER_HALF_BIT(2)) u_ctrl (
        .clk        (clk),
        .rst_n      (rst_n),
        .cpol       (cpol),
        .cpha       (cpha),
        .read_req   (read_req),
        .reg_addr   (reg_addr),
        .read_data  (read_data),
        .data_valid (data_valid),
        .busy       (busy),
        .cs_n       (cs_n),
        .sclk       (sclk),
        .mosi       (mosi),
        .miso       (miso)
    );

    // 2. Mock Sensor (SPI Slave)
    mock_sensor_slave u_sensor (
        .cpol (cpol),
        .cpha (cpha),
        .cs_n (cs_n),
        .sclk (sclk),
        .mosi (mosi),
        .miso (miso)
    );

    always #5 clk = ~clk; // 100 MHz system clock

    task test_read(input mode_cpol, input mode_cpha, input [6:0] addr, input [7:0] expected);
        begin
            cpol     = mode_cpol;
            cpha     = mode_cpha;
            reg_addr = addr;
            repeat (4) @(posedge clk); // Let SCLK settle to idle

            @(posedge clk) read_req <= 1'b1;
            @(posedge clk) read_req <= 1'b0;

            @(posedge data_valid);
            @(posedge clk);

            if (read_data === expected)
                $display("PASS | Mode(%0b,%0b) | Reg 0x%0h | Got=0x%0h (Expected=0x%0h)",
                         cpol, cpha, addr, read_data, expected);
            else
                $display("FAIL | Mode(%0b,%0b) | Reg 0x%0h | Got=0x%0h (Expected=0x%0h)",
                         cpol, cpha, addr, read_data, expected);
        end
    endtask

    initial begin
        $dumpfile("sensor_system.vcd");
        $dumpvars(0, tb_sensor_system);

        #20 rst_n = 1;

        // Read DEVID (0x00 -> 0xE5) in all 4 SPI modes
        test_read(0, 0, 7'h00, 8'hE5);
        test_read(0, 1, 7'h00, 8'hE5);
        test_read(1, 0, 7'h00, 8'hE5);
        test_read(1, 1, 7'h00, 8'hE5);

        // Read fake sensor data (0x01 -> 0x42) in Mode 0 and Mode 3
        test_read(0, 0, 7'h01, 8'h42);
        test_read(1, 1, 7'h01, 8'h42);

        #40 $finish;
    end
endmodule