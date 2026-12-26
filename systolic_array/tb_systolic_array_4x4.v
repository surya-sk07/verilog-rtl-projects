`timescale 1ns / 1ps

module tb_systolic_array_4x4;

    localparam N      = 4;
    localparam DATA_W = 8;
    localparam ACC_W  = 32;

    reg clk;
    reg rst;
    reg clr;
    reg en;
    reg  [N*DATA_W-1:0] a_in;
    reg  [N*DATA_W-1:0] b_in;
    wire [N*N*ACC_W-1:0] c_out;

    // Instantiate the DUT
    systolic_array_4x4 #(
        .N(N),
        .DATA_W(DATA_W),
        .ACC_W(ACC_W)
    ) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .en    (en),
        .a_in  (a_in),
        .b_in  (b_in),
        .c_out (c_out)
    );

    // 100 MHz clock (10 ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Test matrices
    reg signed [DATA_W-1:0] mat_A [0:N-1][0:N-1];
    reg signed [DATA_W-1:0] mat_B [0:N-1][0:N-1];
    reg signed [ACC_W-1:0]  exp_C [0:N-1][0:N-1];

    integer t, r, c, k;
    integer errors;
    reg signed [ACC_W-1:0] actual_val;

    // Task to compute reference C = A * B
    task compute_expected;
        begin
            for (r = 0; r < N; r = r + 1) begin
                for (c = 0; c < N; c = c + 1) begin
                    exp_C[r][c] = 0;
                    for (k = 0; k < N; k = k + 1) begin
                        exp_C[r][c] = exp_C[r][c] + (mat_A[r][k] * mat_B[k][c]);
                    end
                end
            end
        end
    endtask

    // Task to drive skewed inputs, wait for drain, and check outputs
    task run_matmul(input [127:0] test_name);
        begin
            compute_expected();

            // Clear accumulators before starting
            @(negedge clk);
            clr = 1;
            en  = 0;
            a_in = 0;
            b_in = 0;
            @(posedge clk);
            @(negedge clk);
            clr = 0;
            en  = 1;

            // Total cycles for an N x N wavefront to enter and fully drain: 3*N - 2 = 10 cycles
            for (t = 0; t < (3*N - 2); t = t + 1) begin
                for (r = 0; r < N; r = r + 1) begin
                    // Row r starts at cycle t = r and ends at t = r + N - 1
                    if (t >= r && t < r + N)
                        a_in[r*DATA_W +: DATA_W] = mat_A[r][t - r];
                    else
                        a_in[r*DATA_W +: DATA_W] = 0;
                end

                for (c = 0; c < N; c = c + 1) begin
                    // Column c starts at cycle t = c and ends at t = c + N - 1
                    if (t >= c && t < c + N)
                        b_in[c*DATA_W +: DATA_W] = mat_B[t - c][c];
                    else
                        b_in[c*DATA_W +: DATA_W] = 0;
                end

                @(posedge clk);
                @(negedge clk);
            end

            en = 0;
            a_in = 0;
            b_in = 0;

            // Verify results
            errors = 0;
            $display("\n--- %0s ---", test_name);
            for (r = 0; r < N; r = r + 1) begin
                for (c = 0; c < N; c = c + 1) begin
                    actual_val = c_out[(r*N + c)*ACC_W +: ACC_W];
                    if (actual_val !== exp_C[r][c]) begin
                        $display("FAIL at C[%0d][%0d]: got %0d, expected %0d", r, c, actual_val, exp_C[r][c]);
                        errors = errors + 1;
                    end
                end
            end

            if (errors == 0)
                $display("PASS: All %0d elements match!", N*N);
            else
                $display("FAILED with %0d errors.", errors);
        end
    endtask

    initial begin
        // Reset
        rst  = 1;
        clr  = 0;
        en   = 0;
        a_in = 0;
        b_in = 0;
        repeat (2) @(posedge clk);
        rst = 0;

        // ---------------------------------------------------------
        // Test 1: Multiply by Identity Matrix (C should equal A)
        // ---------------------------------------------------------
        for (r = 0; r < N; r = r + 1) begin
            for (c = 0; c < N; c = c + 1) begin
                mat_A[r][c] = (r * N) + c + 1;          // 1..16
                mat_B[r][c] = (r == c) ? 1 : 0;         // Identity
            end
        end
        run_matmul("Test 1: Identity");

        // ---------------------------------------------------------
        // Test 2: Signed / Negative Values (back-to-back clear check)
        // ---------------------------------------------------------
        mat_A[0][0] =  1; mat_A[0][1] = -2; mat_A[0][2] =  3; mat_A[0][3] = -4;
        mat_A[1][0] = -5; mat_A[1][1] =  6; mat_A[1][2] = -7; mat_A[1][3] =  8;
        mat_A[2][0] =  9; mat_A[2][1] = 10; mat_A[2][2] = -1; mat_A[2][3] =  2;
        mat_A[3][0] = -3; mat_A[3][1] =  4; mat_A[3][2] =  5; mat_A[3][3] = -6;

        mat_B[0][0] =  2; mat_B[0][1] =  0; mat_B[0][2] = -1; mat_B[0][3] =  3;
        mat_B[1][0] = -4; mat_B[1][1] =  5; mat_B[1][2] =  2; mat_B[1][3] = -2;
        mat_B[2][0] =  1; mat_B[2][1] = -3; mat_B[2][2] =  4; mat_B[2][3] =  1;
        mat_B[3][0] =  6; mat_B[3][1] =  2; mat_B[3][2] = -5; mat_B[3][3] =  0;
        run_matmul("Test 2: Signed");

        $finish;
    end

endmodule