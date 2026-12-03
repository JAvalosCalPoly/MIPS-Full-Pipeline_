`timescale 1ns / 1ps
// mips_pipeline_tb.v
module mips_pipeline_tb;
    reg clk;
    reg rst;
    integer i;

    mips_pipeline uut (
        .clk(clk),
        .rst(rst)
    );
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10ns clock period
    end
    initial begin
        $dumpfile("mips_pipeline_tb.vcd");
        $dumpvars(0, mips_pipeline_tb);
        for (i = 1; i < 4; i = i + 1) $dumpvars(0, uut.ID.rf0.registers[i]); // R1-R3
    end
    initial begin
        rst = 1;
        #10 rst = 0;
        #285 $finish;
    end


endmodule