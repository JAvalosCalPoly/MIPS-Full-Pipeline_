`timescale 1ns/1ps

module fetch_tb;

    reg clk;
    reg rst;
    reg ex_mem_pc_src;
    reg [31:0] ex_mem_npc;

    wire [31:0] if_id_instr;
    wire [31:0] if_id_npc;

    fetch dut (
        .clk(clk),
        .rst(rst),
        .ex_mem_pc_src(ex_mem_pc_src),
        .ex_mem_npc(ex_mem_npc),
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("fetch.vcd");
        $dumpvars(0, fetch_tb);

        clk = 0;
        rst = 1;
        ex_mem_pc_src = 0;
        ex_mem_npc = 32'd0;

        #12;
        rst = 0;

        #50;

        ex_mem_npc = 32'd0;
        ex_mem_pc_src = 1;

        #10;

        ex_mem_pc_src = 0;

        #30;

        $finish;
    end

    initial begin
        $monitor(
            "time=%0t clk=%b rst=%b PCSrc=%b EX_NPC=%h IF_ID_NPC=%h IF_ID_INSTR=%h",
            $time,
            clk,
            rst,
            ex_mem_pc_src,
            ex_mem_npc,
            if_id_npc,
            if_id_instr
        );
    end

endmodule