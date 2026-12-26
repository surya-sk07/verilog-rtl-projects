module cordic_iterative (
    input clk,
    input rst_n,
    input start,
    input mode,                 // 0: Rotation, 1: Vectoring
    input signed [15:0] x_in, 
    input signed [15:0] y_in,
    input signed [15:0] z_in, 
    output reg signed [15:0] x_out, 
    output reg signed [15:0] y_out, 
    output reg signed [15:0] z_out,
    output reg done
);

    localparam signed K_CONST = 16'sd9949, HALF_PI = 16'sd12868;
    
    reg [3:0] i;
    reg signed [15:0] angle_lut;

    always @(*) begin
        case (i)
            4'd0:  angle_lut = 16'sd6434; // atan(2^0)   = 0.785398 rad
            4'd1:  angle_lut = 16'sd3798; // atan(2^-1)  = 0.463648 rad
            4'd2:  angle_lut = 16'sd2007; // atan(2^-2)  = 0.244979 rad
            4'd3:  angle_lut = 16'sd1019; // atan(2^-3)  = 0.124355 rad
            4'd4:  angle_lut = 16'sd511;  // atan(2^-4)  = 0.062419 rad
            4'd5:  angle_lut = 16'sd256;  // atan(2^-5)  = 0.031240 rad
            4'd6:  angle_lut = 16'sd128;  // atan(2^-6)  = 0.015624 rad
            4'd7:  angle_lut = 16'sd64;   // atan(2^-7)  = 0.007812 rad
            4'd8:  angle_lut = 16'sd32;   // atan(2^-8)  = 0.003906 rad
            4'd9:  angle_lut = 16'sd16;   // atan(2^-9)  = 0.001953 rad
            4'd10: angle_lut = 16'sd8;    // atan(2^-10) = 0.000977 rad
            4'd11: angle_lut = 16'sd4;    // atan(2^-11) = 0.000488 rad
            4'd12: angle_lut = 16'sd2;    // atan(2^-12) = 0.000244 rad
            4'd13: angle_lut = 16'sd1;    // atan(2^-13) = 0.000122 rad
            default: angle_lut = 16'sd0;
        endcase
    end

    reg signed [15:0] x, y, z;
    reg busy;
    reg mode_reg;

    wire dir_pos = mode_reg? y[15]: ~z[15];

    wire signed [15:0] x_shift = x >>> i;
    wire signed [15:0] y_shift = y >>> i;

    wire signed [15:0] x_next = dir_pos ? (x - y_shift) : (x + y_shift);
    wire signed [15:0] y_next = dir_pos ? (y + x_shift) : (y - x_shift);
    wire signed [15:0] z_next = dir_pos ? (z - angle_lut) : (z + angle_lut);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x <= 16'b0;
            y <= 16'b0;
            z <= 16'b0;
            x_out <= 16'b0;
            y_out <= 16'b0;
            z_out <= 16'b0;
            i <= 4'b0;
            done <= 1'b0;
            busy <= 1'b0;
            mode_reg <= 1'b0;
        end
        else begin
            if (!busy) begin
                done <= 1'b0;
                if (start) begin
                    mode_reg <= mode;
                    i <= 4'd0;
                    busy <= 1'b1;
                    x <= x_in;
                    y <= y_in;
                    z <= z_in;
                end
            end
            else begin
                if (dir_pos) begin
                    x <= x_next;
                    y <= y_next;
                    z <= z_next;
                end
                else begin
                    x <= x_next;
                    y <= y_next;
                    z <= z_next;
                end

                if (i == 4'd13) begin
                    x_out <= x_next;
                    y_out <= y_next;
                    z_out <= z_next;
                    busy <= 1'b0;
                    done <= 1'b1;
                end
                else 
                    i <= i + 4'd1;
            end
        end
    end
endmodule