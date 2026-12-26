`timescale 1ns / 1ps

module top_gauss_sobel #(
    parameter IMG_WIDTH  = 256,
    parameter IMG_HEIGHT = 256,
    parameter DATA_WIDTH = 8,
    parameter THRESHOLD  = 80
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  valid_in,
    input  wire [DATA_WIDTH-1:0] pixel_in,
    output wire                  valid_out,
    output wire [DATA_WIDTH-1:0] pixel_out
);

    // Internal wires connecting Stage 1 to Stage 2
    wire                  blur_valid;
    wire [DATA_WIDTH-1:0] blur_pixel;

    // Stage 1: Gaussian Blur (cleans up the salt-and-pepper noise)
    image_filter_3x3 #(
        .IMG_WIDTH (IMG_WIDTH),
        .IMG_HEIGHT(IMG_HEIGHT),
        .DATA_WIDTH(DATA_WIDTH),
        .MODE      (0)
    ) u_gauss (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (valid_in),
        .pixel_in (pixel_in),
        .valid_out(blur_valid),
        .pixel_out(blur_pixel)
    );

    // Stage 2: Sobel Edge Detector (finds edges on the smoothed image)
    image_filter_3x3 #(
        .IMG_WIDTH (IMG_WIDTH),
        .IMG_HEIGHT(IMG_HEIGHT),
        .DATA_WIDTH(DATA_WIDTH),
        .MODE      (1),
        .THRESHOLD (THRESHOLD)
    ) u_sobel (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (blur_valid),
        .pixel_in (blur_pixel),
        .valid_out(valid_out),
        .pixel_out(pixel_out)
    );

endmodule