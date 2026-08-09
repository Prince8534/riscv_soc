`timescale 1ns/1ps

module tb_test;
    reg clk;
    reg resetn;

    initial begin
        $dumpfile("sim/waveform.vcd");
        $dumpvars(0, tb_test);

        clk = 0;
        resetn = 0;
        #20 resetn = 1;
        #100 $finish;
    end

    always #5 clk = ~clk;
endmodule
