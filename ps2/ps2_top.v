module ps2_top (
    input clk,
    input rst_n,
    input ps2_clk,
    input ps2_data,
    output [7:0] ascii_code,
    output key_valid
);

    wire [7:0] scan_code;
    wire rx_valid;
    
    ps2_rx rx (clk, rst_n, ps2_clk, ps2_data, scan_code, rx_valid);
    ps2_decoder decoder (clk, rst_n, scan_code, rx_valid, ascii_code, key_valid);
    
endmodule