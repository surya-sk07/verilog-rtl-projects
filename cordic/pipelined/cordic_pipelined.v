module cordic_pipelined (
    input clk,
    input rst_n,
    input valid_in,
    input mode,
    input signed [15:0] x_in,
    input signed [15:0] y_in,
    input signed [15:0] z_in,
    output valid_out,
    output signed [15:0] x_out,
    output signed [15:0] y_out,
    output signed [15:0] z_out
);
    
    // 15 register stages: index 0 = registered input, index 14 = final output
    reg signed [15:0] x_pipe     [0:14];
    reg signed [15:0] y_pipe     [0:14];
    reg signed [15:0] z_pipe     [0:14];
    reg               mode_pipe  [0:14];
    reg               valid_pipe [0:14];

    // Constant angle lookup function (Q3.13 radians)
    function signed [15:0] angle_lut;
        input [3:0] idx;
        begin
            case (idx)
                4'd0:  angle_lut = 16'sd6434; // atan(2^0)
                4'd1:  angle_lut = 16'sd3798; // atan(2^-1)
                4'd2:  angle_lut = 16'sd2007; // atan(2^-2)
                4'd3:  angle_lut = 16'sd1019; // atan(2^-3)
                4'd4:  angle_lut = 16'sd511;  // atan(2^-4)
                4'd5:  angle_lut = 16'sd256;  // atan(2^-5)
                4'd6:  angle_lut = 16'sd128;  // atan(2^-6)
                4'd7:  angle_lut = 16'sd64;   // atan(2^-7)
                4'd8:  angle_lut = 16'sd32;   // atan(2^-8)
                4'd9:  angle_lut = 16'sd16;   // atan(2^-9)
                4'd10: angle_lut = 16'sd8;    // atan(2^-10)
                4'd11: angle_lut = 16'sd4;    // atan(2^-11)
                4'd12: angle_lut = 16'sd2;    // atan(2^-12)
                4'd13: angle_lut = 16'sd1;    // atan(2^-13)
                default: angle_lut = 16'sd0;
            endcase
        end
    endfunction

    // Stage 0: Register the incoming inputs
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_pipe[0]     <= 16'sd0;
            y_pipe[0]     <= 16'sd0;
            z_pipe[0]     <= 16'sd0;
            mode_pipe[0]  <= 1'b0;
            valid_pipe[0] <= 1'b0;
        end else begin
            x_pipe[0]     <= x_in;
            y_pipe[0]     <= y_in;
            z_pipe[0]     <= z_in;
            mode_pipe[0]  <= mode;
            valid_pipe[0] <= valid_in;
        end
    end

    // Stages 0 -> 13: 14 unrolled CORDIC pipeline stages
    genvar k;
    generate
        for (k = 0; k < 14; k = k + 1) begin : cordic_stage
            wire dir_pos = mode_pipe[k] ? y_pipe[k][15] : ~z_pipe[k][15];
            wire signed [15:0] angle_k = angle_lut(k[3:0]);

            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    x_pipe[k+1]     <= 16'sd0;
                    y_pipe[k+1]     <= 16'sd0;
                    z_pipe[k+1]     <= 16'sd0;
                    mode_pipe[k+1]  <= 1'b0;
                    valid_pipe[k+1] <= 1'b0;
                end else begin
                    if (dir_pos) begin
                        x_pipe[k+1] <= x_pipe[k] - (y_pipe[k] >>> k);
                        y_pipe[k+1] <= y_pipe[k] + (x_pipe[k] >>> k);
                        z_pipe[k+1] <= z_pipe[k] - angle_k;
                    end else begin
                        x_pipe[k+1] <= x_pipe[k] + (y_pipe[k] >>> k);
                        y_pipe[k+1] <= y_pipe[k] - (x_pipe[k] >>> k);
                        z_pipe[k+1] <= z_pipe[k] + angle_k;
                    end
                    mode_pipe[k+1]  <= mode_pipe[k];
                    valid_pipe[k+1] <= valid_pipe[k];
                end
            end
        end
    endgenerate

    // Connect the end of the pipeline directly to the module outputs
    assign x_out     = x_pipe[14];
    assign y_out     = y_pipe[14];
    assign z_out     = z_pipe[14];
    assign valid_out = valid_pipe[14];
endmodule