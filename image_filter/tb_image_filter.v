`timescale 1ns / 1ps

module tb_image_filter;

    localparam IMG_W     = 200; // Must match input.pgm width
    localparam IMG_H     = 252; // Must match input.pgm height
    localparam THRESHOLD = 80;  // Tune edge sensitivity here
    localparam TOTAL     = IMG_W * IMG_H;

    reg        clk;
    reg        rst_n;
    reg        valid_in;
    reg  [7:0] pixel_in;
    wire       valid_out;
    wire [7:0] pixel_out;

    top_gauss_sobel #(
        .IMG_WIDTH (IMG_W),
        .IMG_HEIGHT(IMG_H),
        .DATA_WIDTH(8),
        .THRESHOLD (THRESHOLD)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (valid_in),
        .pixel_in (pixel_in),
        .valid_out(valid_out),
        .pixel_out(pixel_out)
    );

    // 100 MHz Clock
    initial clk = 0;
    always #5 clk = ~clk;

    integer fd_in, fd_out;
    integer i, ch;
    integer out_cnt = 0;

    // Helper task to skip the PGM header (3 lines: "P5", "W H", "255")
    task skip_pgm_header;
        input integer fd;
        integer newline_cnt;
        integer c;
        begin
            newline_cnt = 0;
            while (newline_cnt < 3) begin
                c = $fgetc(fd);
                if (c == "\n") newline_cnt = newline_cnt + 1;
            end
        end
    endtask

    initial begin
        // Open input and output binary files
        fd_in  = $fopen("input.pgm", "rb");
        fd_out = $fopen("output.pgm", "wb");

        if (fd_in == 0) begin
            $display("ERROR: Could not open input.pgm. Generate it first!");
            $finish;
        end

        // Write PGM header for output image
        $fwrite(fd_out, "P5\n%0d %0d\n255\n", IMG_W, IMG_H);

        // Skip header of input.pgm
        skip_pgm_header(fd_in);

        // Reset sequence
        rst_n    = 0;
        valid_in = 0;
        pixel_in = 0;
        #25;
        rst_n = 1;
        @(posedge clk);

        // Stream all pixels into the pipeline
        for (i = 0; i < TOTAL; i = i + 1) begin
            ch = $fgetc(fd_in);
            pixel_in <= (ch < 0) ? 8'd0 : ch[7:0];
            valid_in <= 1'b1;
            @(posedge clk);
        end

        // Flush both pipeline stages (~4*IMG_W cycles)
        valid_in <= 1'b0;
        for (i = 0; i < (4 * IMG_W + 40); i = i + 1) begin
            @(posedge clk);
        end

        // Pad remaining pixels with black (0) so total == IMG_W * IMG_H
        while (out_cnt < TOTAL) begin
            $fwrite(fd_out, "%c", 8'd0);
            out_cnt = out_cnt + 1;
        end

        $fclose(fd_in);
        $fclose(fd_out);
        $display("Done! Wrote %0d valid pixels to output.pgm.", out_cnt);
        $finish;
    end

    // Capture output pixels whenever valid_out is high
    always @(posedge clk) begin
        if (valid_out) begin
            $fwrite(fd_out, "%c", pixel_out);
            out_cnt = out_cnt + 1;
        end
    end

endmodule