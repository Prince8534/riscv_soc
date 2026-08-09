module soc_top (
    input clk,
    input resetn,
    output [31:0] gpio_pins,
    output uart_tx_pin
);

    // CPU Bus Signals
    wire        cpu_mem_valid;
    wire        cpu_mem_instr;
    wire        cpu_mem_ready;
    wire [31:0] cpu_mem_addr;
    wire [31:0] cpu_mem_wdata;
    wire [3:0]  cpu_mem_wstrb;
    wire [31:0] cpu_mem_rdata;

    // RAM Bus Signals
    wire        ram_valid;
    wire        ram_ready;
    wire [31:0] ram_rdata;

    // GPIO Bus Signals
    wire        gpio_valid;
    wire        gpio_ready;
    wire [31:0] gpio_rdata;

    // UART Bus Signals
    wire        uart_valid;
    wire        uart_ready;
    wire [31:0] uart_rdata;

    //------------------------------------------------------------------
    // Address Decoder
    //------------------------------------------------------------------
    assign ram_valid  = cpu_mem_valid && (cpu_mem_addr < 32'h0000_2000);
    assign gpio_valid = cpu_mem_valid && (cpu_mem_addr == 32'h4000_0000);
    assign uart_valid = cpu_mem_valid && ((cpu_mem_addr == 32'h4000_0004) || (cpu_mem_addr == 32'h4000_0008));

    //------------------------------------------------------------------
    // Bus Multiplexer
    //------------------------------------------------------------------
    assign cpu_mem_ready = ram_ready | gpio_ready | uart_ready;

    assign cpu_mem_rdata = ram_ready  ? ram_rdata  :
                           gpio_ready ? gpio_rdata :
                           uart_ready ? uart_rdata : 32'h0;

    // 1. CPU Core
    picorv32 #(
        .ENABLE_COUNTERS(0), .ENABLE_COUNTERS64(0), .BARREL_SHIFTER(0),
        .COMPRESSED_ISA(0), .ENABLE_MUL(0), .ENABLE_DIV(0), .ENABLE_IRQ(0)
    ) cpu (
        .clk(clk), .resetn(resetn), .mem_valid(cpu_mem_valid),
        .mem_instr(cpu_mem_instr), .mem_ready(cpu_mem_ready),
        .mem_addr(cpu_mem_addr), .mem_wdata(cpu_mem_wdata),
        .mem_wstrb(cpu_mem_wstrb), .mem_rdata(cpu_mem_rdata)
    );

    // 2. RAM
    ram #(.MEM_SIZE_BYTES(8192)) ram_inst (
        .clk(clk), .mem_valid(ram_valid), .mem_addr(cpu_mem_addr),
        .mem_wdata(cpu_mem_wdata), .mem_wstrb(cpu_mem_wstrb),
        .mem_ready(ram_ready), .mem_rdata(ram_rdata)
    );

    // 3. GPIO Peripheral
    gpio gpio_inst (
        .clk(clk), .resetn(resetn), .mem_valid(gpio_valid),
        .mem_addr(cpu_mem_addr), .mem_wdata(cpu_mem_wdata),
        .mem_wstrb(cpu_mem_wstrb), .mem_ready(gpio_ready),
        .mem_rdata(gpio_rdata), .gpio_pins(gpio_pins)
    );

    // 4. UART Peripheral
    uart_tx #(.CLKS_PER_BIT(16)) uart_inst (
        .clk(clk), .resetn(resetn), .mem_valid(uart_valid),
        .mem_addr(cpu_mem_addr), .mem_wdata(cpu_mem_wdata),
        .mem_wstrb(cpu_mem_wstrb), .mem_ready(uart_ready),
        .mem_rdata(uart_rdata), .tx(uart_tx_pin)
    );

endmodule
