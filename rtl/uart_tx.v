module uart_tx (
    input  wire        clk,
    input  wire        resetn,
    input  wire        valid,
    input  wire [3:0]  addr,
    input  wire [3:0]  wstrb,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata,
    output reg         tx
);
    parameter CLK_FREQ = 10000000;
    parameter BAUD     = 115200;
    localparam BIT_PERIOD = CLK_FREQ / BAUD;

    reg [31:0] baud_cnt = 0;
    reg [3:0]  bit_index = 0;
    reg [9:0]  tx_shift = 10'b1111111111;
    reg        busy = 0;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            tx        <= 1'b1;
            busy      <= 1'b0;
            baud_cnt  <= 0;
            bit_index <= 0;
        end else begin
            if (busy) begin
                if (baud_cnt < BIT_PERIOD - 1) begin
                    baud_cnt <= baud_cnt + 1;
                end else begin
                    baud_cnt <= 0;
                    tx       <= tx_shift[0];
                    tx_shift <= {1'b1, tx_shift[9:1]};
                    if (bit_index < 9) begin
                        bit_index <= bit_index + 1;
                    end else begin
                        busy <= 0;
                    end
                end
            end else if (valid && (addr == 4'h4) && |wstrb) begin
                tx_shift  <= {1'b1, wdata[7:0], 1'b0};
                busy      <= 1'b1;
                baud_cnt  <= 0;
                bit_index <= 0;
            end
        end
    end

    always @(*) begin
        if (addr == 4'h8)
            rdata = {31'b0, busy};
        else
            rdata = 32'b0;
    end
endmodule
