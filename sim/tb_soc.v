`timescale 1ns / 1ps

module tb_soc;
    reg clk = 0, resetn = 0;
    reg uart_rx_pin = 1;
    wire [7:0] gpio_pins;
    wire uart_tx_pin;

    soc_top uut (
        .clk(clk),
        .resetn(resetn),
        .uart_rx_pin(uart_rx_pin),
        .gpio_pins(gpio_pins),
        .uart_tx_pin(uart_tx_pin)
    );

    always #50 clk = ~clk;

    localparam BIT_PERIOD = 8680; // 10 MHz / 115200 baud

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

    task send_string(input [1024:0] str);
        integer k, j;
        reg [7:0] ch;
        begin
            for (j = 0; j < 128; j = j + 1) begin
                ch = str[(127 - j) * 8 +: 8];
                if (ch != 8'h00) begin
                    uart_rx_pin = 0;
                    #BIT_PERIOD;
                    for (k = 0; k < 8; k = k + 1) begin
                        uart_rx_pin = ch[k];
                        #BIT_PERIOD;
                    end
                    uart_rx_pin = 1;
                    #BIT_PERIOD;
                    #100000;
                end
            end
        end
    endtask;

    initial begin
        #15000000; // Boot delay

        send_string("help\n");
        #20000000; // Allow 20ms for 6-line menu output to finish printing

        send_string("time\n");
        #10000000;

        send_string("gpio A5\n");
        #10000000;

        send_string("peek 40000000\n");
        #10000000;

        send_string("exit\n");
    end

    always @(gpio_pins) begin
        if (gpio_pins == 8'hFF) begin
            #1000;
            $display("\n\nInterrupt-Driven CLI Simulation Finished Successfully!");
            $finish;
        end
    end

    initial begin
        #120000000;
        $display("\nSimulation Timed Out!");
        $finish;
    end
endmodule
