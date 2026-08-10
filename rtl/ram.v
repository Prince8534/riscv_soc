module ram (
    input  wire        clk,
    input  wire        valid,
    input  wire [3:0]  wstrb,
    input  wire [10:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    reg [31:0] mem [0:2047];

    initial begin
        $readmemh("firmware/firmware.hex", mem);
    end

    // Synchronous Write (Only updates on clock edge)
    always @(posedge clk) begin
        if (valid) begin
            if (wstrb[0]) mem[addr][ 7: 0] <= wdata[ 7: 0];
            if (wstrb[1]) mem[addr][15: 8] <= wdata[15: 8];
            if (wstrb[2]) mem[addr][23:16] <= wdata[23:16];
            if (wstrb[3]) mem[addr][31:24] <= wdata[31:24];
        end
    end

    // Asynchronous Read (Instantly outputs data when addr changes)
    always @(*) begin
        rdata = mem[addr];
    end
endmodule
