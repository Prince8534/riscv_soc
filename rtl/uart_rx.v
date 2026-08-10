module uart_rx (
    input  wire        clk,
    input  wire        resetn,
    input  wire        valid,
    input  wire        rx,
    output wire [31:0] rdata,
    output wire        irq      // NEW: Physical Interrupt Wire!
);
    parameter CLK_FREQ = 10000000;
    parameter BAUD     = 115200;
    localparam BIT_PERIOD = CLK_FREQ / BAUD;

    reg [3:0]  state;
    reg [31:0] baud_cnt;
    reg [2:0]  bit_index;
    reg [7:0]  rx_shift, rx_data;
    reg        rx_ready;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state <= 0; baud_cnt <= 0; rx_ready <= 0; rx_data <= 0;
        end else begin
            if (valid) rx_ready <= 0; // Clear IRQ when CPU reads data!

            case (state)
                0: if (rx == 0) begin state <= 1; baud_cnt <= BIT_PERIOD / 2; end
                1: if (baud_cnt == 0) begin
                       if (rx == 0) begin state <= 2; baud_cnt <= BIT_PERIOD; bit_index <= 0; end
                       else state <= 0;
                   end else baud_cnt <= baud_cnt - 1;
                2: if (baud_cnt == 0) begin
                       rx_shift <= {rx, rx_shift[7:1]};
                       if (bit_index == 7) begin state <= 3; baud_cnt <= BIT_PERIOD; end
                       else begin bit_index <= bit_index + 1; baud_cnt <= BIT_PERIOD; end
                   end else baud_cnt <= baud_cnt - 1;
                3: if (baud_cnt == 0) begin
                       rx_data <= rx_shift; rx_ready <= 1; state <= 0;
                   end else baud_cnt <= baud_cnt - 1;
            endcase
        end
    end

    assign irq = rx_ready; // Drive the IRQ pin HIGH when data is ready
    assign rdata = {23'b0, rx_ready, rx_data};
endmodule
