`timescale 1ns/1ps

module tb_soc;
    reg clk;
    reg resetn;
    wire [31:0] gpio_pins;
    wire uart_tx_pin;

    // Instantiate Top-Level SoC
    soc_top uut (
        .clk(clk),
        .resetn(resetn),
        .gpio_pins(gpio_pins),
        .uart_tx_pin(uart_tx_pin)
    );

    always #5 clk = ~clk;

    // Testbench UART Line Monitor (Prints received UART characters to Linux terminal)
    parameter CLKS_PER_BIT = 16;
    reg [7:0] rx_byte;
    integer i;

    initial begin
        $dumpfile("sim/soc_waveform.vcd");
        $dumpvars(0, tb_soc);

        clk = 0;
        resetn = 0;
        #50 resetn = 1;

        // Monitor UART TX Pin
        forever begin
            @(negedge uart_tx_pin); // Wait for Start Bit (falling edge)
            #(10 * 1.5 * CLKS_PER_BIT); // Sample mid-point of first data bit

            rx_byte = 0;
            for (i = 0; i < 8; i = i + 1) begin
                rx_byte[i] = uart_tx_pin;
                #(10 * CLKS_PER_BIT);
            end

            $write("%c", rx_byte); // Print character directly to Linux Terminal
            $fflush();
        end
    end

    initial begin
        #100000; // Increase run time for string transmission
        $display("\nSimulation Finished. Final GPIO Value = %h", gpio_pins);
        $finish;
    end
endmodule
