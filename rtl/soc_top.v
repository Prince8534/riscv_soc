module soc_top (
    input  wire        clk,
    input  wire        resetn,
    input  wire        uart_rx_pin,
    output wire [7:0]  gpio_pins,
    output wire        uart_tx_pin
);
    wire        mem_valid, mem_instr, mem_ready;
    wire [31:0] mem_addr, mem_wdata, mem_rdata;
    wire [3:0]  mem_wstrb;

    wire ram_sel     = (mem_addr < 32'h0000_2000);
    wire gpio_sel    = (mem_addr == 32'h4000_0000);
    wire uart_tx_sel = (mem_addr == 32'h4000_0004 || mem_addr == 32'h4000_0008);
    wire timer_sel   = (mem_addr == 32'h4000_000C);
    wire uart_rx_sel = (mem_addr == 32'h4000_0010);

    wire [31:0] ram_rdata, gpio_rdata, uart_tx_rdata, timer_rdata, uart_rx_rdata;
    wire uart_rx_irq; // The physical interrupt wire

    assign mem_rdata = ram_sel ? ram_rdata : gpio_sel ? gpio_rdata :
                       uart_tx_sel ? uart_tx_rdata : timer_sel ? timer_rdata : 
                       uart_rx_sel ? uart_rx_rdata : 32'h0000_0000;

    assign mem_ready = mem_valid;

    // CPU instantiated with ENABLE_IRQ = 1, and the RX wire mapped to IRQ Pin 4
    picorv32 #(.ENABLE_IRQ(1)) cpu (
        .clk(clk), .resetn(resetn), .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr), .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata),
        .irq({27'b0, uart_rx_irq, 4'b0}) 
    );

    ram ram_inst (.clk(clk), .valid(mem_valid && ram_sel), .wstrb(mem_wstrb), .addr(mem_addr[12:2]), .wdata(mem_wdata), .rdata(ram_rdata));
    gpio gpio_inst (.clk(clk), .resetn(resetn), .valid(mem_valid && gpio_sel), .wstrb(mem_wstrb), .wdata(mem_wdata), .rdata(gpio_rdata), .gpio_pins(gpio_pins));
    uart_tx uart_tx_inst (.clk(clk), .resetn(resetn), .valid(mem_valid && uart_tx_sel), .addr(mem_addr[3:0]), .wstrb(mem_wstrb), .wdata(mem_wdata), .rdata(uart_tx_rdata), .tx(uart_tx_pin));
    timer timer_inst (.clk(clk), .resetn(resetn), .valid(mem_valid && timer_sel), .wstrb(mem_wstrb), .wdata(mem_wdata), .rdata(timer_rdata));
    uart_rx uart_rx_inst (.clk(clk), .resetn(resetn), .valid(mem_valid && uart_rx_sel), .rx(uart_rx_pin), .rdata(uart_rx_rdata), .irq(uart_rx_irq));
endmodule
