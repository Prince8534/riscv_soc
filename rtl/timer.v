module timer (
    input  wire        clk,
    input  wire        resetn,
    input  wire        valid,
    input  wire [3:0]  wstrb,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    reg [31:0] counter;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            counter <= 32'd0;
        end else begin
            counter <= counter + 1'b1;
            if (valid && |wstrb) begin
                counter <= wdata;
            end
        end
    end

    always @(*) begin
        rdata = counter;
    end
endmodule
