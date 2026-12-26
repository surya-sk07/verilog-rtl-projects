module axi4_lite_slave #(
    parameter ADDR_WIDTH = 4,   // 4 bits -> 16 bytes (four 32-bit registers)
    parameter DATA_WIDTH = 32   // 32-bit data bus
)(
    input  wire                     aclk,
    input  wire                     aresetn,

    // Write Address Channel (AW)
    input  wire [ADDR_WIDTH-1:0]    s_axi_awaddr,
    input  wire [2:0]               s_axi_awprot,
    input  wire                     s_axi_awvalid,
    output reg                      s_axi_awready,

    // Write Data Channel (W)
    input  wire [DATA_WIDTH-1:0]    s_axi_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] s_axi_wstrb,
    input  wire                     s_axi_wvalid,
    output reg                      s_axi_wready,

    // Write Response Channel (B)
    output reg  [1:0]               s_axi_bresp,
    output reg                      s_axi_bvalid,
    input  wire                     s_axi_bready,

    // Read Address Channel (AR)
    input  wire [ADDR_WIDTH-1:0]    s_axi_araddr,
    input  wire [2:0]               s_axi_arprot,
    input  wire                     s_axi_arvalid,
    output reg                      s_axi_arready,

    // Read Data Channel (R)
    output reg  [DATA_WIDTH-1:0]    s_axi_rdata,
    output reg  [1:0]               s_axi_rresp,
    output reg                      s_axi_rvalid,
    input  wire                     s_axi_rready
);

    // 4 internal 32-bit registers (addresses 0x0, 0x4, 0x8, 0xC)
    reg [DATA_WIDTH-1:0] slv_reg [0:3];

    // Internal latching signals for Write
    reg [ADDR_WIDTH-1:0]     awaddr_latched;
    reg [DATA_WIDTH-1:0]     wdata_latched;
    reg [(DATA_WIDTH/8)-1:0] wstrb_latched;
    reg                      aw_captured;
    reg                      w_captured;

    integer i;

    // =========================================================
    // 1. Write Address & Write Data Capture + Register Write
    // =========================================================
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_awready  <= 1'b0;
            s_axi_wready   <= 1'b0;
            s_axi_bvalid   <= 1'b0;
            s_axi_bresp    <= 2'b00;
            aw_captured    <= 1'b0;
            w_captured     <= 1'b0;
            awaddr_latched <= 0;
            wdata_latched  <= 0;
            wstrb_latched  <= 0;

            for (i = 0; i < 4; i = i + 1)
                slv_reg[i] <= 32'd0;
        end else begin
            s_axi_awready <= 1'b0;
            s_axi_wready  <= 1'b0;

            // Accept AW if valid and not already captured
            if (s_axi_awvalid && !aw_captured && !s_axi_bvalid) begin
                s_axi_awready  <= 1'b1;
                awaddr_latched <= s_axi_awaddr;
                aw_captured    <= 1'b1;
            end

            // Accept W if valid and not already captured
            if (s_axi_wvalid && !w_captured && !s_axi_bvalid) begin
                s_axi_wready  <= 1'b1;
                wdata_latched <= s_axi_wdata;
                wstrb_latched <= s_axi_wstrb;
                w_captured    <= 1'b1;
            end

            // Perform register write once BOTH AW and W are captured
            if (aw_captured && w_captured && !s_axi_bvalid) begin
                if (awaddr_latched[1:0] != 2'b00) begin
                    // Unaligned address -> SLVERR, do NOT modify any register
                    s_axi_bresp <= 2'b10;
                end else begin
                    for (i = 0; i < (DATA_WIDTH/8); i = i + 1) begin
                        if (wstrb_latched[i]) begin
                            slv_reg[awaddr_latched[3:2]][i*8 +: 8] <= wdata_latched[i*8 +: 8];
                        end
                    end
                    s_axi_bresp <= 2'b00; // OKAY
                end
                // Trigger Write Response
                s_axi_bvalid <= 1'b1;
                aw_captured  <= 1'b0;
                w_captured   <= 1'b0;
            end

            // Clear Write Response once master accepts it
            if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // =========================================================
    // 2. Read Address & Read Data Logic
    // =========================================================
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_arready <= 1'b0;
            s_axi_rvalid  <= 1'b0;
            s_axi_rresp   <= 2'b00;
            s_axi_rdata   <= 32'd0;
        end else begin
            s_axi_arready <= 1'b0;

            // Accept AR if valid and no read response is currently pending
            if (s_axi_arvalid && !s_axi_rvalid && !s_axi_arready) begin
                s_axi_arready <= 1'b1;
                if (s_axi_araddr[1:0] != 2'b00) begin
                    // Unaligned address -> SLVERR, return 0
                    s_axi_rdata <= 32'd0;
                    s_axi_rresp <= 2'b10;
                end else begin
                    s_axi_rdata <= slv_reg[s_axi_araddr[3:2]];
                    s_axi_rresp <= 2'b00; // OKAY
                end
                s_axi_rvalid <= 1'b1;
            end

            // Clear Read Response once master accepts it
            if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

endmodule