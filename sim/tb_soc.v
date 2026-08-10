`timescale 1ns / 1ps
module tb_soc;
    reg clk = 0, resetn = 0;
    reg uart_rx_pin = 1;
    wire [7:0] gpio_pins;
    wire uart_tx_pin;

    soc_top uut (.clk(clk), .resetn(resetn), .uart_rx_pin(uart_rx_pin), .gpio_pins(gpio_pins), .uart_tx_pin(uart_tx_pin));

    always #50 clk = ~clk;
    localparam BIT_PERIOD = 8680;
    reg [7:0] char_buf;
    integer i;

    initial begin
        $dumpfile("sim/soc_waveform.vcd");
        $dumpvars(0, tb_soc);
        #500; resetn = 1;
        forever begin
            @(negedge uart_tx_pin);
            #(BIT_PERIOD / 2);
            char_buf = 0;
            for (i = 0; i < 8; i = i + 1) begin
                #BIT_PERIOD;
                char_buf[i] = uart_tx_pin;
            end
            #BIT_PERIOD;
            if (char_buf != 0) begin
                $write("%c", char_buf);
                $fflush();
            end
        end
    end

    initial begin
        #150000000; 
        $display("\n\nRTOS Simulation Finished Successfully!");
        $finish;
    end
endmodule
