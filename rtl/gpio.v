module gpio (
    input  wire        clk,
    input  wire        resetn,
    input  wire        valid,
    input  wire [3:0]  wstrb,
    input  wire [31:0] wdata,
    output wire [31:0] rdata,
    output reg  [7:0]  gpio_pins
);
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            gpio_pins <= 8'h00;
        end else if (valid && |wstrb) begin
            gpio_pins <= wdata[7:0];
        end
    end

    assign rdata = {24'h0, gpio_pins};
endmodule
