`timescale 1ns / 1ps
// IF
`include "fetch.v"
`include "pc.v"
`include "mux.v"
`include "incrementer.v"
`include "InstrMem.v"
`include "ifIdLatch.v"
// ID (decode.v includes its src/)
`include "decode/decode.v"
// EX
`include "execute/src/execute.v"
`include "execute/src/adder.v"
`include "execute/src/bottom_mux.v"
`include "execute/src/top_mux.v"
`include "execute/src/alu_control.v"
`include "execute/src/alu.v"
`include "execute/src/Ex_Mem_latch.v"
// MEM/WB (Memory.v includes its src/)
`include "Memory_Writeback/Memory.v"

module mips_pipeline (
    input wire clk,
    input wire rst
);

    // IF/ID
    wire [31:0] if_id_instr, if_id_npc;

    // ID/EX
    wire [1:0]  id_ex_wb;
    wire [2:0]  id_ex_mem;          // {branch, memread, memwrite}
    wire [3:0]  id_ex_ex;           // {regdst, aluop1, aluop0, alusrc}
    wire [31:0] id_ex_npc, id_ex_rdata1, id_ex_rdata2, id_ex_sign_ext;
    wire [4:0]  id_ex_instr_2016, id_ex_instr_1511;

    // EX/MEM
    wire [1:0]  ex_mem_wb;
    wire [2:0]  ex_mem_m;           // {branch, memread, memwrite}
    wire [31:0] ex_mem_npc;         // branch target
    wire        ex_mem_zero;
    wire [31:0] ex_mem_alu_result, ex_mem_rdata2;
    wire [4:0]  ex_mem_write_reg;

    // MEM/WB + write back
    wire        mem_pc_src;         // branch & zero
    wire        mem_wb_regwrite, mem_wb_memtoreg;
    wire [31:0] mem_wb_read_data, mem_wb_alu_result;
    wire [4:0]  mem_wb_write_reg;
    wire [31:0] wb_write_data;      // WB mux out

    // ---------- IF ----------
    fetch IF (
        .clk(clk),
        .rst(rst),
        .ex_mem_pc_src(mem_pc_src),
        .ex_mem_npc(ex_mem_npc),
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc)
    );

    // ---------- ID ----------
    decode ID (
        .clk(clk),
        .rst(rst),
        .wb_reg_write(mem_wb_regwrite),
        .wb_write_reg_location(mem_wb_write_reg),
        .mem_wb_write_data(wb_write_data),
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc),
        .id_ex_wb(id_ex_wb),
        .id_ex_mem(id_ex_mem),
        .id_ex_execute(id_ex_ex),
        .id_ex_npc(id_ex_npc),
        .id_ex_readdat1(id_ex_rdata1),
        .id_ex_readdat2(id_ex_rdata2),
        .id_ex_sign_ext(id_ex_sign_ext),
        .id_ex_instr_bits_20_16(id_ex_instr_2016),
        .id_ex_instr_bits_15_11(id_ex_instr_1511)
    );

    // ---------- EX ----------
    execute EX (
        .clk(clk),
        .ctlwb_in(id_ex_wb),
        .ctlm_in(id_ex_mem),
        .npc(id_ex_npc),
        .rdata1(id_ex_rdata1),
        .rdata2(id_ex_rdata2),
        .s_extend(id_ex_sign_ext),
        .instr_2016(id_ex_instr_2016),
        .instr_1511(id_ex_instr_1511),
        .alu_op(id_ex_ex[2:1]),
        .funct(id_ex_sign_ext[5:0]),    // funct = imm[5:0]
        .alusrc(id_ex_ex[0]),
        .regdst(id_ex_ex[3]),
        .ctlwb_out(ex_mem_wb),
        .ctlm_out(ex_mem_m),
        .adder_out(ex_mem_npc),
        .zero_out(ex_mem_zero),
        .alu_result_out(ex_mem_alu_result),
        .rdata2_out(ex_mem_rdata2),
        .muxout_out(ex_mem_write_reg)
    );

    // ---------- MEM + WB ----------
    MEMORY MEM (
        .clk(clk),
        .wb_ctlout(ex_mem_wb),
        .branch(ex_mem_m[2]),
        .memread(ex_mem_m[1]),
        .memwrite(ex_mem_m[0]),
        .zero(ex_mem_zero),
        .alu_result(ex_mem_alu_result),
        .rdata2out(ex_mem_rdata2),
        .five_bit_muxout(ex_mem_write_reg),
        .MEM_PCSrc(mem_pc_src),
        .MEM_WB_regwrite(mem_wb_regwrite),
        .MEM_WB_memtoreg(mem_wb_memtoreg),
        .read_data(mem_wb_read_data),
        .mem_alu_result(mem_wb_alu_result),
        .mem_write_reg(mem_wb_write_reg),
        .wb_write_data(wb_write_data)
    );

endmodule