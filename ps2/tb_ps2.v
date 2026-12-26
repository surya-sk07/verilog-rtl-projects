`timescale 1ns/1ps

module tb_ps2;

    reg clk;
    reg rst_n;
    reg ps2_clk;
    reg ps2_data;
    wire [7:0] ascii_code;
    wire key_valid;

    ps2_top dut (clk, rst_n, ps2_clk, ps2_data, ascii_code, key_valid);

    reg parity;
    reg [10:0] frame;
    integer i;

    task send_byte;
        input [7:0] data;
        begin
            parity = ~(^data);
            frame = {1'b1, parity, data, 1'b0};

            for (i=0; i<11; i=i+1) begin
                ps2_data = frame[i];
                #200 ps2_clk = 0;
                #500 ps2_clk = 1;
                #500;
            end
        end
    endtask

    always #5 clk = ~clk;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_ps2);
        
        clk = 0;
        rst_n = 0;
        ps2_clk = 1;
        ps2_data = 1;

        #100 rst_n = 1;
        send_byte(8'h1C); send_byte(8'hF0); send_byte(8'h1C);
        send_byte(8'h12); send_byte (8'h1C); send_byte(8'hF0); send_byte(8'h1C); send_byte(8'hF0); send_byte(8'h12);

        rst_n = 0;

        #200 $finish;
    end

    always @(posedge clk) begin
        if (key_valid)
            $display("ASCII: %c (0x%h) at time %0t", ascii_code, ascii_code, $time);
    end

endmodule