module ps2_decoder (
    input clk,
    input rst_n,
    input [7:0] scan_code,
    input rx_valid,
    output reg [7:0] ascii_code,
    output reg key_valid
);
    
    reg [7:0] out_scan_code;
    reg is_break;
    reg shift_held;
    reg [7:0] next_ascii;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            is_break <= 1'b0;
            out_scan_code <= 8'b0;
            ascii_code <= 8'b0;
            key_valid <= 1'b0;
            shift_held <= 1'b0;
        end
        else begin
            key_valid <= 1'b0;
            if (rx_valid) begin
                if (scan_code == 8'hF0)
                    is_break <= 1'b1;
                else if (is_break == 1'b1) begin
                    is_break <= 1'b0;
                    if (scan_code == 8'h12 || scan_code == 8'h59)
                        shift_held <= 1'b0;
                end
                else if (!is_break && (scan_code == 8'h12 || scan_code == 8'h59))
                    shift_held <= 1'b1;
                else begin
                    out_scan_code <= scan_code;
                    ascii_code <= next_ascii;
                    key_valid <= 1'b1;
                end
            end
        end
    end

    always @(*) begin
        case (scan_code)
            8'h1C: next_ascii = shift_held? "A": "a";
            8'h32: next_ascii = shift_held? "B": "b";
            8'h21: next_ascii = shift_held? "C": "c";
            8'h16: next_ascii = shift_held? "!": "1";
            8'h29: next_ascii = " ";
            8'h5A: next_ascii = 8'h0D;
            default: next_ascii = 8'h00;
        endcase
    end

endmodule