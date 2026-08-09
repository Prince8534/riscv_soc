module ram #(
    parameter MEM_SIZE_BYTES = 8192 // 8 KB RAM
)(
    input clk,
    input mem_valid,
    input [31:0] mem_addr,
    input [31:0] mem_wdata,
    input [3:0]  mem_wstrb,
    output reg        mem_ready,
    output reg [31:0] mem_rdata
);

    reg [31:0] memory [0:(MEM_SIZE_BYTES/4)-1];
    wire [10:0] word_addr = mem_addr[12:2];

    initial begin
        // Load compiled firmware hex into RAM array at boot
        $readmemh("firmware/firmware.hex", memory);
    end

    always @(posedge clk) begin
        mem_ready <= 1'b0;

        if (mem_valid && (mem_addr < MEM_SIZE_BYTES)) begin
            mem_ready <= 1'b1;

            if (mem_wstrb[0]) memory[word_addr][ 7: 0] <= mem_wdata[ 7: 0];
            if (mem_wstrb[1]) memory[word_addr][15: 8] <= mem_wdata[15: 8];
            if (mem_wstrb[2]) memory[word_addr][23:16] <= mem_wdata[23:16];
            if (mem_wstrb[3]) memory[word_addr][31:24] <= mem_wdata[31:24];

            mem_rdata <= memory[word_addr];
        end
    end

endmodule
