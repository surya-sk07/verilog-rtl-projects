`timescale 1ns/1ps

module tb_cordic_iterative;

    reg clk = 0;
    reg rst_n = 0;
    reg start = 0;
    reg mode = 0;
    reg signed [15:0] x_in = 0, y_in = 0, z_in = 0;
    wire signed [15:0] x_out, y_out, z_out;
    wire done;

    cordic_iterative dut (
        .clk   (clk),
        .rst_n (rst_n),
        .start (start),
        .mode  (mode),
        .x_in  (x_in),
        .y_in  (y_in),
        .z_in  (z_in),
        .x_out (x_out),
        .y_out (y_out),
        .z_out (z_out),
        .done  (done)
    );

    always #5 clk = ~clk;

    task run_test(input m, input signed [15:0] x, y, z);
        begin
            @(posedge clk);
            mode  <= m;
            x_in  <= x;
            y_in  <= y;
            z_in  <= z;
            start <= 1'b1;
            @(posedge clk);
            start <= 1'b0;
            @(posedge done);
            #1; // tiny delay so outputs settle cleanly before $display

            if (m == 1'b0)
                $display("cos(z) = %f | sin(z) = %f | z = %f deg",
                         x_out/16384.0, y_out/16384.0, (z_in/8192.0)*57.2958);
            else
                $display("arctan(y/x) = %f deg | y = %f | x = %f",
                         (z_out/8192.0)*57.2958, y_in/16384.0, x_in/16384.0);
        end
    endtask

    initial begin
        #20 rst_n = 1;

        run_test(1'b0, 16'sd9949, 16'sd0,    16'sd0);
        run_test(1'b0, 16'sd9949, 16'sd0,    16'sd4289);
        run_test(1'b0, 16'sd9949, 16'sd0,    16'sd6434);
        run_test(1'b1, 16'sd8192, 16'sd8192, 16'sd0);

        #20;
        $finish;
    end
endmodule