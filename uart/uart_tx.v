module uart_tx #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD_RATE = 115_200
) (
    input clk,
    input rst_n,
    input tx_start,
    input [7:0] tx_data,
    output reg tx,
    output reg tx_busy
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [8:0] tx_div;
    reg baud_tick;

    reg [1:0] state, next_state;

    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;

    // Next-State Logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: next_state = tx_start? START: IDLE;
            START: next_state = baud_tick? DATA: START;
            DATA: next_state = (baud_tick && bit_cnt == 3'd7)? STOP: DATA;
            STOP: next_state = baud_tick? IDLE: STOP;
            default: next_state = IDLE;
        endcase
    end

    // Sequential State and Datapath
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            bit_cnt <= 3'd0;
            shift_reg <= 8'b0;
        end 
        else begin
            state <= next_state;
            if (state == IDLE && tx_start) begin
                bit_cnt <= 3'd0;
                shift_reg <= tx_data;
            end
            else if (state == DATA && baud_tick) begin
                shift_reg <= shift_reg >> 1;
                if (bit_cnt == 3'd7)
                    bit_cnt <= 3'd0;
                else 
                    bit_cnt <= bit_cnt + 3'd1;
            end
        end
    end

    // Output Logic
    always @(*) begin
        case (state)
            IDLE: begin
                tx = 1'b1;
                tx_busy = 1'b0;
            end
            START: begin
                tx = 1'b0;
                tx_busy = 1'b1;
            end
            DATA: begin
                tx = shift_reg[0];
                tx_busy = 1'b1;
            end
            STOP: begin
                tx = 1'b1;
                tx_busy = 1'b1;
            end
            default: begin
                tx = 1'b1;
                tx_busy = 1'b0;
            end
        endcase
    end


    // Counter Logic with baud tick
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_div <= 9'b0;
            baud_tick <= 1'b0;
        end
        else begin 
            if (tx_div == 9'd433) begin
                tx_div <= 9'b0;
                baud_tick <= 1'b1;
            end
            else begin
                tx_div <= tx_div + 9'b1;
                baud_tick <= 1'b0;
            end
        end
    end
    
endmodule


module uart_rx #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD_RATE = 115_200

) (
    input clk,
    input rst_n,
    input rx,
    output reg [7:0] rx_data,
    output reg rx_done
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
    reg [1:0] state, next_state;

    reg [4:0] rx_ovs_div;
    reg ovs_tick;

    reg rx_ff1, rx_ff2, rx_sync_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_ff1 <= 1'b1;
            rx_ff2 <= 1'b1;
            rx_sync_d <= 1'b1;
        end else begin
            rx_ff1 <= rx;
            rx_ff2 <= rx_ff1;
            rx_sync_d <= rx_ff2;
        end
    end

    wire rx_sync = rx_ff2;
    wire falling_edge = rx_sync_d && !rx_sync;

    reg [7:0] rx_shift;
    reg [2:0] bit_cnt;
    reg [3:0] ovs_cnt;

    // Next-State Logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: next_state = falling_edge? START: IDLE;
            START: begin
                if (ovs_tick && ovs_cnt == 4'd7)
                    next_state = (!rx_sync)? DATA: IDLE;
            end
            DATA: begin
                if (ovs_tick && ovs_cnt == 4'd15 && bit_cnt == 3'd7)
                    next_state = STOP;
            end 
            STOP: begin
                if (ovs_tick && ovs_cnt == 4'd15)
                    next_state = IDLE;
            end
            default: next_state = IDLE;
        endcase
    end

    // Sequential State and Datapath
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            bit_cnt <= 3'd0;
            rx_shift <= 8'b0;
            rx_done <= 1'b0; 
            ovs_cnt <= 4'd0;
            rx_data <= 8'b0;
        end
        else begin
            state <= next_state;
            rx_done <= 1'b0;
            if (state == IDLE && falling_edge) begin
                ovs_cnt <= 4'd0;
                bit_cnt <= 3'd0;
            end
            else if (state == START && ovs_tick) begin
                if (ovs_cnt == 4'd7)
                    ovs_cnt <= 4'd0;
                else
                    ovs_cnt <= ovs_cnt + 4'd1;
            end
            else if (state == DATA && ovs_tick) begin
                if (ovs_cnt == 4'd15) begin
                    ovs_cnt <= 4'd0;
                    rx_shift <= {rx_sync, rx_shift[7:1]};
                    if (bit_cnt == 3'd7)
                        bit_cnt <= 3'd0;
                    else
                        bit_cnt <= bit_cnt + 3'd1;
                end
                else begin
                    ovs_cnt <= ovs_cnt + 4'd1;
                end
            end
            else if (state == STOP && ovs_tick) begin
                if (ovs_cnt == 4'd15) begin
                    ovs_cnt <= 4'd0;
                    rx_data <= rx_shift;
                    if (rx_sync)
                        rx_done <= 1'b1;
                end
                else begin
                    ovs_cnt <= ovs_cnt + 4'd1;
                end
            end
        end
    end

    // Counter Logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_ovs_div <= 5'b0;
            ovs_tick <= 1'b0;
        end
        else begin
            if (state == IDLE && falling_edge) begin
                rx_ovs_div <= 5'd0;
                ovs_tick <= 1'b0;
            end
            else if (rx_ovs_div == 5'd26) begin
                rx_ovs_div <= 5'b0;
                ovs_tick <= 1'b1;
            end
            else begin
                rx_ovs_div <= rx_ovs_div + 5'b1;
                ovs_tick <= 1'b0;
            end
        end
    end 

endmodule