`timescale 1ns/1ps

module tb_cordic_pipelined;

    reg clk = 0;
    reg rst_n = 0;
    reg valid_in = 0;
    reg mode = 0;
    reg signed [15:0] x_in = 0, y_in = 0, z_in = 0;

    wire valid_out;
    wire signed [15:0] x_out, y_out, z_out;

    cordic_pipelined dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (valid_in),
        .mode      (mode),
        .x_in      (x_in),
        .y_in      (y_in),
        .z_in      (z_in),
        .valid_out (valid_out),
        .x_out     (x_out),
        .y_out     (y_out),
        .z_out     (z_out)
    );

    always #5 clk = ~clk;

    // Automatically print whenever a valid output leaves the pipeline
    always @(posedge clk) begin
        if (valid_out) begin
            $display("t=%0t | cos/mag = %f | sin/err = %f | angle = %f deg",
                     $time, x_out/16384.0, y_out/16384.0, (z_out/8192.0)*57.2958);
        end
    end

    initial begin
        // Release reset after 2 clock cycles
        #20 rst_n = 1;

        // Feed 4 inputs back-to-back (1 per clock cycle)
        @(posedge clk);
        valid_in <= 1'b1;
        mode     <= 1'b0; x_in <= 16'sd9949; y_in <= 16'sd0;    z_in <= 16'sd0;    // 0 deg

        @(posedge clk);
        mode     <= 1'b0; x_in <= 16'sd9949; y_in <= 16'sd0;    z_in <= 16'sd4289; // 30 deg

        @(posedge clk);
        mode     <= 1'b0; x_in <= 16'sd9949; y_in <= 16'sd0;    z_in <= 16'sd6434; // 45 deg

        @(posedge clk);
        mode     <= 1'b1; x_in <= 16'sd8192; y_in <= 16'sd8192; z_in <= 16'sd0;    // atan(1) = 45 deg

        // Stop feeding inputs
        @(posedge clk);
        valid_in <= 1'b0;

        // Wait for the pipeline to flush (15 cycles + margin)
        repeat (20) @(posedge clk);
        $finish;
    end

endmodule