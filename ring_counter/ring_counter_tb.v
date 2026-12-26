
`timescale 1ns/1ps

module ring_counter_tb;

    reg clk;
    reg init;
    wire [7:0] count;

    // DUT instantiation
    ring uut (
        .clk(clk),
        .init(init),
        .count(count)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, ring_counter_tb);

        // Initialize signals
        clk = 0;
        init = 1;

        // Apply initialization
        #10;
        init = 0;

        // Observe 16 clock cycles
        repeat (16) begin
            @(posedge clk);
            #1;
            $display("Time = %0t | Count = %b",
                     $time, count);
        end

        $finish;
    end

endmodule
