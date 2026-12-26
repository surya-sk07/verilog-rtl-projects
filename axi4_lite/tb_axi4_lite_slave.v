`timescale 1ns/1ps

module tb_axi4_lite_slave;
    reg         aclk = 0;
    reg         aresetn = 0;

    reg  [3:0]  awaddr = 0;
    reg         awvalid = 0;
    wire        awready;

    reg  [31:0] wdata = 0;
    reg  [3:0]  wstrb = 4'b1111;
    reg         wvalid = 0;
    wire        wready;

    wire [1:0]  bresp;
    wire        bvalid;
    reg         bready = 0;

    reg  [3:0]  araddr = 0;
    reg         arvalid = 0;
    wire        arready;

    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rvalid;
    reg         rready = 0;

    // 100 MHz clock
    always #5 aclk = ~aclk;

    axi4_lite_slave dut (
        .aclk(aclk),
        .aresetn(aresetn),
        .s_axi_awaddr(awaddr),   .s_axi_awprot(3'b000), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata),     .s_axi_wstrb(wstrb),     .s_axi_wvalid(wvalid),   .s_axi_wready(wready),
        .s_axi_bresp(bresp),     .s_axi_bvalid(bvalid),   .s_axi_bready(bready),
        .s_axi_araddr(araddr),   .s_axi_arprot(3'b000), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata),     .s_axi_rresp(rresp),     .s_axi_rvalid(rvalid),   .s_axi_rready(rready)
    );

    // Simple AXI Write Task
    task axi_write(input [3:0] addr, input [31:0] data, input [3:0] strb);
        begin
            @(posedge aclk);
            awaddr  <= addr;
            awvalid <= 1'b1;
            wdata   <= data;
            wstrb   <= strb;
            wvalid  <= 1'b1;
            bready  <= 1'b1;

            // Wait until both handshakes complete
            fork
                begin
                    wait(awready);
                    @(posedge aclk);
                    awvalid <= 1'b0;
                end
                begin
                    wait(wready);
                    @(posedge aclk);
                    wvalid <= 1'b0;
                end
            join

            // Wait for write response
            wait(bvalid);
            $display("WRITE [0x%0h] = 0x%08h (BRESP=%0b)", addr, data, bresp);
            @(posedge aclk);
            bready <= 1'b0;
        end
    endtask

    // Simple AXI Read Task
    task axi_read(input [3:0] addr);
        begin
            @(posedge aclk);
            araddr  <= addr;
            arvalid <= 1'b1;
            rready  <= 1'b1;

            wait(arready);
            @(posedge aclk);
            arvalid <= 1'b0;

            wait(rvalid);
            $display("READ  [0x%0h] = 0x%08h (RRESP=%0b)", addr, rdata, rresp);
            @(posedge aclk);
            rready <= 1'b0;
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_axi4_lite_slave);

        // Reset
        #20 aresetn = 1;

        // Full 32-bit write to Reg 0 (0x0)
        axi_write(4'h0, 32'hDEADBEEF, 4'b1111);
        axi_read(4'h0);

        // Partial byte write (only byte 1) to Reg 0
        axi_write(4'h0, 32'h0000AA00, 4'b0010);
        axi_read(4'h0); // Should print 0xdeadaaef

        // Test unaligned write and read (should return SLVERR = 10 in binary)
        axi_write(4'h1, 32'h12345678, 4'b1111);
        axi_read(4'h2);

        // Verify Reg 0 was NOT corrupted by the unaligned write to 0x1
        axi_read(4'h0); // Should still be 0xdeadaaef

        #40 $finish;
    end
endmodule