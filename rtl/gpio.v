module gpio (
    input clk,
    input resetn,
    input mem_valid,
    input [31:0] mem_addr,
    input [31:0] mem_wdata,
    input [3:0]  mem_wstrb,
    output reg        mem_ready,
    output reg [31:0] mem_rdata,
    output reg [31:0] gpio_pins   // Physical output wires
);

    // Address for GPIO Output Register
    parameter GPIO_ADDR = 32'h4000_0000;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            gpio_pins <= 32'h0;
            mem_ready <= 1'b0;
            mem_rdata <= 32'h0;
        end else begin
            mem_ready <= 1'b0;

            // Check if CPU is targeting GPIO address
            if (mem_valid && (mem_addr == GPIO_ADDR)) begin
                mem_ready <= 1'b1;

                // Write Operation: Update physical pins
                if (|mem_wstrb) begin
                    if (mem_wstrb[0]) gpio_pins[ 7: 0] <= mem_wdata[ 7: 0];
                    if (mem_wstrb[1]) gpio_pins[15: 8] <= mem_wdata[15: 8];
                    if (mem_wstrb[2]) gpio_pins[23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) gpio_pins[31:24] <= mem_wdata[31:24];
                end 
                // Read Operation: Return current pin states to CPU
                else begin
                    mem_rdata <= gpio_pins;
                end
            end
        end
    end

endmodule
