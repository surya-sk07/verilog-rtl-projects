`timescale 1ns / 1ps

module image_filter_3x3 #(
    parameter IMG_WIDTH  = 256,
    parameter IMG_HEIGHT = 256,
    parameter DATA_WIDTH = 8,
    parameter MODE       = 1,    // 0 = Gaussian Blur, 1 = Sobel Edge Detector
    parameter THRESHOLD  = 80    // Edges weaker than this become pure black (0)
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  valid_in,
    input  wire [DATA_WIDTH-1:0] pixel_in,
    output reg                   valid_out,
    output reg  [DATA_WIDTH-1:0] pixel_out
);

    // ---------------------------------------------------------
    // 1. Line Buffers (BRAM-friendly Circular Buffer FIFOs)
    // ---------------------------------------------------------
    reg [DATA_WIDTH-1:0] line_buf1 [0:IMG_WIDTH-1];
    reg [DATA_WIDTH-1:0] line_buf2 [0:IMG_WIDTH-1];
    reg [$clog2(IMG_WIDTH)-1:0] ptr;

    wire [DATA_WIDTH-1:0] lb1_out = line_buf1[ptr];
    wire [DATA_WIDTH-1:0] lb2_out = line_buf2[ptr];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ptr <= 0;
        end else if (valid_in) begin
            // Write new pixel into line_buf1, push old line_buf1 pixel into line_buf2
            line_buf1[ptr] <= pixel_in;
            line_buf2[ptr] <= lb1_out;

            // Advance circular pointer
            if (ptr == IMG_WIDTH - 1)
                ptr <= 0;
            else
                ptr <= ptr + 1;
        end
    end

    // ---------------------------------------------------------
    // 2. 3x3 Sliding Window Registers
    // ---------------------------------------------------------
    // Row 0 = Top (oldest), Row 2 = Bottom (newest)
    reg [DATA_WIDTH-1:0] w00, w01, w02;
    reg [DATA_WIDTH-1:0] w10, w11, w12;
    reg [DATA_WIDTH-1:0] w20, w21, w22;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            {w00, w01, w02} <= 0;
            {w10, w11, w12} <= 0;
            {w20, w21, w22} <= 0;
        end else if (valid_in) begin
            // Bottom row (newest)
            w20 <= w21; w21 <= w22; w22 <= pixel_in;
            // Middle row (delayed by 1 line)
            w10 <= w11; w11 <= w12; w12 <= lb1_out;
            // Top row (delayed by 2 lines)
            w00 <= w01; w01 <= w02; w02 <= lb2_out;
        end
    end

    // ---------------------------------------------------------
    // 3. Coordinate Tracking for Valid Window Output
    // ---------------------------------------------------------
    localparam TOTAL_PIXELS = IMG_WIDTH * IMG_HEIGHT;
    reg [$clog2(TOTAL_PIXELS)-1:0] pixel_cnt;
    reg window_valid;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pixel_cnt    <= 0;
            window_valid <= 0;
        end else if (valid_in) begin
            // Wait until the first 2 rows + 2 columns have entered
            if (pixel_cnt >= (2 * IMG_WIDTH + 2))
                window_valid <= 1'b1;
            else
                window_valid <= 1'b0;

            if (pixel_cnt == TOTAL_PIXELS - 1)
                pixel_cnt <= 0;
            else
                pixel_cnt <= pixel_cnt + 1;
        end else begin
            window_valid <= 1'b0;
        end
    end

    // ---------------------------------------------------------
    // 4. Parallel Convolution Kernels
    // ---------------------------------------------------------
    // Gaussian 3x3 Kernel:
    //  [ 1  2  1 ]
    //  [ 2  4  2 ]  * (1/16)
    //  [ 1  2  1 ]
    wire [11:0] gauss_sum = (w00) + (w01 << 1) + (w02) +
                            (w10 << 1) + (w11 << 2) + (w12 << 1) +
                            (w20) + (w21 << 1) + (w22);
    wire [7:0] gauss_out = gauss_sum[11:4]; // Divide by 16 (right shift 4)

    // Sobel 3x3 Kernels:
    //  Gx = [ -1  0  1 ]      Gy = [ -1 -2 -1 ]
    //       [ -2  0  2 ]           [  0  0  0 ]
    //       [ -1  0  1 ]           [  1  2  1 ]
    wire signed [10:0] gx = ($signed({1'b0, w02}) + ($signed({1'b0, w12}) << 1) + $signed({1'b0, w22})) -
                            ($signed({1'b0, w00}) + ($signed({1'b0, w10}) << 1) + $signed({1'b0, w20}));

    wire signed [10:0] gy = ($signed({1'b0, w20}) + ($signed({1'b0, w21}) << 1) + $signed({1'b0, w22})) -
                            ($signed({1'b0, w00}) + ($signed({1'b0, w01}) << 1) + $signed({1'b0, w02}));

    // Absolute values (Manhattan approximation: |Gx| + |Gy| avoids expensive sqrt)
    wire [10:0] abs_gx = gx[10] ? -gx : gx;
    wire [10:0] abs_gy = gy[10] ? -gy : gy;
    wire [11:0] sobel_mag = abs_gx + abs_gy;
    wire [7:0]  sobel_out = (sobel_mag < THRESHOLD) ? 8'd0 :
                            (sobel_mag > 255)       ? 8'd255 : sobel_mag[7:0];

    // ---------------------------------------------------------
    // 5. Registered Output Stage
    // ---------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_out <= 1'b0;
            pixel_out <= 8'd0;
        end else begin
            valid_out <= window_valid;
            if (window_valid) begin
                pixel_out <= (MODE == 0) ? gauss_out : sobel_out;
            end else begin
                pixel_out <= 8'd0;
            end
        end
    end

endmodule