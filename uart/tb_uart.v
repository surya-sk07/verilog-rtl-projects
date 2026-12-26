`timescale 1ns/1ps

module tb_uart;
    
    reg clk;
    reg rst_n;
    reg tx_start;
    reg [7:0] tx_data;
    wire tx;
    wire tx_busy;
    wire [7:0] rx_data;
    wire rx_done;
    reg rx_inject;
    reg use_loopback;
    wire rx_line = use_loopback? tx: rx_inject;

    uart_tx dut1 (clk, rst_n, tx_start, tx_data, tx, tx_busy);
    uart_rx dut2 (clk, rst_n, rx_line, rx_data, rx_done);

    always #10 clk = ~clk;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_uart);

        clk = 1'b0;
        rst_n = 1'b0;
        tx_start = 1'b0;
        tx_data = 8'h00;
        use_loopback = 1'b1;
        rx_inject = 1'b1;

        #45 rst_n = 1'b1;

        #40
        send_and_check(8'h55);
        send_and_check(8'hA3);
        send_and_check(8'h00);
        send_and_check(8'hFF);

        // --- Corner Case 1: False Start Glitch ---
        use_loopback = 1'b0;
        rx_inject    = 1'b1;
        @(posedge clk);

        // Pull rx low for ~3 clock cycles (60 ns at 20 ns period), then return high
        rx_inject = 1'b0;
        #60;
        rx_inject = 1'b1;

        // Wait roughly 1.5 bit periods (~15,000 ns) to be sure RX doesn't finish a fake byte
        repeat (750) @(posedge clk);

        if (rx_done === 1'b0)
            $display("PASS: Glitch ignored, rx_done stayed 0 at t=%0t", $time);
        else
            $display("FAIL: Glitch falsely triggered rx_done at t=%0t", $time);

        // --- Corner Case 2: Bad Stop Bit (held 0 instead of 1) ---
        // 1 bit at 115,200 baud on 50 MHz clk = ~434 clocks * 20 ns = ~8680 ns
        // Let's send byte 8'h3C (binary: 0011_1100 -> LSB first: 0, 0, 1, 1, 1, 1, 0, 0)
        use_loopback = 1'b0;
        @(posedge clk);

        // Start bit (0)
        rx_inject = 1'b0;
        #8680;

        // 8 data bits (LSB first: bits [0] up to [7] of 8'h3C)
        begin : send_bad_stop_frame
            integer i;
            reg [7:0] test_byte;
            test_byte = 8'h3C;
            for (i = 0; i < 8; i = i + 1) begin
                rx_inject = test_byte[i];
                #8680;
            end
        end

        // Bad stop bit: drive 0 instead of 1 for 1 bit period
        rx_inject = 1'b0;
        #8680;

        // Return line to idle high (1) and wait a few cycles
        rx_inject = 1'b1;
        repeat (50) @(posedge clk);

        if (rx_done === 1'b0)
            $display("PASS: Bad stop bit rejected, rx_done stayed 0 at t=%0t", $time);
        else
            $display("FAIL: Bad stop bit accepted at t=%0t", $time);

        // Switch back to normal loopback for any later tests
        use_loopback = 1'b1;
        $finish;
    end

    task send_and_check;
        input [7:0] byte_to_send;
        begin
            @(posedge clk);
            while (tx_busy) @(posedge clk);

            tx_data = byte_to_send;
            tx_start = 1'b1;
            @(posedge clk);
            tx_start = 1'b0;

            @(posedge clk);
            while (!rx_done) @(posedge clk);

            if (rx_data === byte_to_send)
                $display("PASS: sent 8'h%h, got 8'h%h at t= %0t", byte_to_send, rx_data, $time);
            else
                $display("FAIL: sent 8'h%h, got 8'h%h at t= %0t", byte_to_send, rx_data, $time);

        end
    endtask

endmodule