module uart_tx #(
    parameter CLKS_PER_BIT = 16 // Set clock divider for simulation speed
)(
    input clk,
    input resetn,
    input mem_valid,
    input [31:0] mem_addr,
    input [31:0] mem_wdata,
    input [3:0]  mem_wstrb,
    output reg        mem_ready,
    output reg [31:0] mem_rdata,
    output reg        tx
);

    parameter UART_DATA_ADDR   = 32'h4000_0004;
    parameter UART_STATUS_ADDR = 32'h4000_0008;

    // FSM States
    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0]  state;
    reg [15:0] clk_cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  tx_shift_reg;
    reg        tx_busy;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state        <= IDLE;
            tx           <= 1'b1; // Idle state for UART TX line is HIGH
            tx_busy      <= 1'b0;
            clk_cnt      <= 0;
            bit_idx      <= 0;
            tx_shift_reg <= 8'h0;
            mem_ready    <= 1'b0;
            mem_rdata    <= 32'h0;
        end else begin
            mem_ready <= 1'b0;

            // Bus Read/Write Access
            if (mem_valid) begin
                // Handle UART DATA Write (0x4000_0004)
                if ((mem_addr == UART_DATA_ADDR) && (|mem_wstrb) && !tx_busy) begin
                    mem_ready    <= 1'b1;
                    tx_shift_reg <= mem_wdata[7:0];
                    tx_busy      <= 1'b1;
                    state        <= START;
                    clk_cnt      <= 0;
                end
                // Handle UART STATUS Read (0x4000_0008)
                else if ((mem_addr == UART_STATUS_ADDR) && (mem_wstrb == 0)) begin
                    mem_ready    <= 1'b1;
                    mem_rdata    <= {31'b0, tx_busy}; // Bit 0 = 1 if transmitter busy
                end
            end

            // UART Transmitter State Machine
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                end

                START: begin
                    tx <= 1'b0; // Send Start Bit (LOW)
                    if (clk_cnt < CLKS_PER_BIT - 1) begin
                        clk_cnt <= clk_cnt + 1;
                    end else begin
                        clk_cnt <= 0;
                        state   <= DATA;
                        bit_idx <= 0;
                    end
                end

                DATA: begin
                    tx <= tx_shift_reg[bit_idx]; // Send 8 Data Bits LSB first
                    if (clk_cnt < CLKS_PER_BIT - 1) begin
                        clk_cnt <= clk_cnt + 1;
                    end else begin
                        clk_cnt <= 0;
                        if (bit_idx < 7) begin
                            bit_idx <= bit_idx + 1;
                        end else begin
                            state   <= STOP;
                        end
                    end
                end

                STOP: begin
                    tx <= 1'b1; // Send Stop Bit (HIGH)
                    if (clk_cnt < CLKS_PER_BIT - 1) begin
                        clk_cnt <= clk_cnt + 1;
                    end else begin
                        clk_cnt <= 0;
                        tx_busy <= 1'b0; // Transmission Complete!
                        state   <= IDLE;
                    end
                end
            endcase
        end
    end

endmodule
