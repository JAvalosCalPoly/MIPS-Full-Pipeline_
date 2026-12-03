# MIPS Full Pipeline — Integrated 5-Stage Processor

ECE 4300, Fall 2026, Cal Poly Pomona.

## Design Scope and Assumptions

- **In scope:** A top-level module, `mips_pipeline`, that connects the IF, ID, EX and MEM/WB stages from the earlier coding assignments into one 5-stage MIPS pipeline, plus a test program that runs on it.
- **Out of scope:** Hazard handling. The pipeline has no forwarding, no hazard-detection unit, no stalls and no branch flushing. Data hazards are avoided in software by placing NOPs between dependent instructions.
- **Assumptions:**
  - The control unit supports four instruction types: R-format (`add`, `sub`, `and`, `or`, `slt`), LW, SW and BEQ.
  - The PC and both memories are word-addressed: the PC increments by 1, and LW/SW addresses index words, not bytes.
  - A NOP is encoded as `0x80000000`. Its opcode (`100000`) is not recognized by the control unit, so every control bit is 0 and nothing is written.
  - Reset is active-high and synchronous. The testbench holds it high from 0 to 10 ns.
  - The testbench clock period is 10 ns.
- **Limitations:**
  - Dependent instructions need 3 instructions (NOPs) between them, since the register file is written on the same clock edge that the ID/EX latch samples it.
  - The branch decision (PCSrc) is made in MEM, and the instructions already fetched behind a taken BEQ are not flushed.
  - The test program exercises LW and ADD only; SW and BEQ are covered by the stage-level testbenches.

## Requirements

| Requirement | Description | Verification Method |
|---|---|---|
| REQ-01 | The IF stage shall fetch the instruction at PC each cycle and increment PC by 1, or load the branch target when PCSrc is 1. | `pc_out` waveform counts 0, 1, 2, … after reset |
| REQ-02 | The instruction memory shall hold 64 words loaded from `instr.mem`; unused words shall hold NOP. | Inspection of `Fetch/InstrMem.v`; `opcode` waveform |
| REQ-03 | The ID stage shall decode each instruction and read its source registers (Coding Assignment 2). | `opcode`, `wb`, `mem`, `ex` waveforms |
| REQ-04 | The EX stage shall compute the ALU result and branch target (Coding Assignment 3). | `write_data` waveform: 2, 3, 6 |
| REQ-05 | The data memory shall hold 256 words loaded from `data.mem` and return them on LW. | `read_data` waveform: 1, 2, 3 |
| REQ-06 | The WB stage shall write the selected result (memory data or ALU result) back to the register file. | TC-01 to TC-07, `registers[1..3]` waveform |
| REQ-07 | `mips_pipeline` shall connect the four stages as shown in the 5-stage pipeline block diagram. | Inspection of `mips_pipeline.v`; TC-01 to TC-07 |

## Architecture

| Stage | Top module | Folder | Pipeline latch |
|---|---|---|---|
| IF | `fetch` | `Fetch/` | IF/ID (`ifIdLatch`) |
| ID | `decode` | `decode/` | ID/EX (`idExLatch`) |
| EX | `execute` | `execute/src/` | EX/MEM (`Ex_Mem_latch`) |
| MEM / WB | `MEMORY` | `Memory_Writeback/` | MEM/WB (`mem_wb`) |

The WB stage is the mux inside `MEMORY`: `wb_write_data = memtoreg ? read_data : alu_result`. Its output, with `MEM_WB_regwrite` and `mem_write_reg`, drives the register file's write port in `decode`.

Signals split out of the ID/EX buses in `mips_pipeline.v`:

| Signal into EX | Taken from |
|---|---|
| `regdst` | `id_ex_ex[3]` |
| `alu_op` | `id_ex_ex[2:1]` |
| `alusrc` | `id_ex_ex[0]` |
| `funct` | `id_ex_sign_ext[5:0]` |

| Signal into MEM | Taken from |
|---|---|
| `branch` | `ex_mem_m[2]` |
| `memread` | `ex_mem_m[1]` |
| `memwrite` | `ex_mem_m[0]` |

PCSrc (`branch & zero`) and the branch target (`ex_mem_npc`) are fed from MEM back to the PC mux in IF.

## Implementation

### Source Code

| File | Description |
|---|---|
| [`mips_pipeline.v`](mips_pipeline.v) | Top level; instantiates and connects IF, ID, EX and MEM/WB |
| [`mips_pipeline_tb.v`](mips_pipeline_tb.v) | Testbench for the full pipeline |
| [`instr.mem`](instr.mem) | Test program (binary, one instruction per line) |
| [`data.mem`](data.mem) | Initial data memory, DMEM[0..5] = 0..5 |
| [`Fetch/`](Fetch) | IF stage: `fetch`, `pc`, `mux`, `incrementer`, `InstrMem`, `ifIdLatch` |
| [`decode/`](decode) | ID stage: `decode`, `regfile`, `control`, `signExt`, `idExLatch` ([README](decode/README.md)) |
| [`execute/`](execute) | EX stage: `execute`, `alu`, `alu_control`, `adder`, `top_mux`, `bottom_mux`, `Ex_Mem_latch` ([README](execute/readme.md)) |
| [`Memory_Writeback/`](Memory_Writeback) | MEM/WB stage: `MEMORY`, `data_memory`, `AND`, `mem_wb` ([README](Memory_Writeback/README.md)) |

## Verification

### Verification Strategy

The testbench `mips_pipeline_tb.v` only drives `clk` and `rst`; the program comes from `instr.mem` and the data from `data.mem`. It holds reset for the first cycle, runs until 295 ns, and dumps registers R1–R3 so their final values can be checked against a hand trace.

The test program loads three values from data memory and adds them together, with NOPs between dependent instructions:

| PC | Instruction | Encoding | Notes |
|---|---|---|---|
| 0 | `LW R1, 1(R0)` | `0x8C010001` | R1 ← DMEM[1] = 1 |
| 1 | `LW R2, 2(R0)` | `0x8C020002` | R2 ← DMEM[2] = 2 |
| 2 | `LW R3, 3(R0)` | `0x8C030003` | R3 ← DMEM[3] = 3 |
| 3–4 | NOP × 2 | `0x80000000` | |
| 5 | `ADD R1, R1, R2` | `0x00220820` | R1 ← 1 + 2 = 3 |
| 6–8 | NOP × 3 | `0x80000000` | |
| 9 | `ADD R1, R1, R3` | `0x00230820` | R1 ← 3 + 3 = 6 |
| 10–12 | NOP × 3 | `0x80000000` | |
| 13 | `ADD R1, R1, R1` | `0x00210820` | R1 ← 6 + 6 = 12 |
| 14–17 | NOP × 4 | `0x80000000` | |
| 18 | `ADD R1, R1, R0` | `0x00200820` | R1 ← 12 + 0 = 12 |
| 19+ | NOP | `0x80000000` | Fills the rest of memory |

Verification covers:

- **Normal operation:** LW and R-format ADD through all five stages, including write-back into the register file.
- **Data dependencies:** each ADD reads a register written by an earlier instruction, so a missing NOP would show up as a wrong sum.
- **Reset:** reset is held high for the first cycle; the PC and all registers start at 0.

### Testbench and Waveform

![Full pipeline waveform](images/pipeline_waveform.png)

| Signal | Stage | What it shows |
|---|---|---|
| `clk`, `rst` | — | 10 ns clock; reset high for the first cycle (0–10 ns) |
| `pc_out` | IF | PC counting 0, 1, 2, … one word per cycle |
| `opcode` | ID | `23` = LW, `00` = R-format, `20` = NOP |
| `wb`, `mem`, `ex` | ID | Control bits: LW → `11` / `010` / `1`; ADD → `10` / `000` / `C`; NOP → all 0 |
| `control_wb_in` | MEM | WB bits reaching the MEM/WB latch (`11` for LW, `10` for ADD) |
| `read_data` | MEM | Data memory output for the three LWs: 1, 2, 3 |
| `write_data` | MEM | Data memory write data (`rt` value) for the ADDs: R2 = 2, R3 = 3, R1 = 6; not stored, since MemWrite = 0 |
| `regwrite`, `mem_write_reg` | WB | Write enable and destination register (01, 02, 03, then 01 for each ADD) |
| `registers[1..3]` | ID | Register file contents: R1 = 1 → 3 → 6 → C, R2 = 2, R3 = 3 |

Each instruction takes five cycles to reach write-back. For example, `LW R1` is fetched at PC 0 and R1 updates at 55 ns. The NOP gaps show up as the stretches where `wb`, `ex` and `regwrite` are 0.

The testbench source is available [here](mips_pipeline_tb.v).

### Results

Times are when the register file updates (rising clock edge).

| Test Case | Expected Result | Observed Result | Status |
|---|---|---|---|
| TC-00 — Reset | PC = 0, R1–R3 = 0 | PC = 0 and R1–R3 = 0 after reset | Pass |
| TC-01 — `LW R1, 1(R0)` | R1 = 00000001 | R1 = 00000001 at t = 55 ns | Pass |
| TC-02 — `LW R2, 2(R0)` | R2 = 00000002 | R2 = 00000002 at t = 65 ns | Pass |
| TC-03 — `LW R3, 3(R0)` | R3 = 00000003 | R3 = 00000003 at t = 75 ns | Pass |
| TC-04 — `ADD R1, R1, R2` | R1 = 00000003 | R1 = 00000003 at t = 105 ns | Pass |
| TC-05 — `ADD R1, R1, R3` | R1 = 00000006 | R1 = 00000006 at t = 145 ns | Pass |
| TC-06 — `ADD R1, R1, R1` | R1 = 0000000C | R1 = 0000000C at t = 185 ns | Pass |
| TC-07 — `ADD R1, R1, R0` | R1 = 0000000C | R1 = 0000000C at t = 235 ns (unchanged) | Pass |

Final state: R1 = 0x0000000C, R2 = 0x00000002, R3 = 0x00000003.

## Reproduction Instructions

### Tools and Versions

- **Simulator:** Icarus Verilog (`iverilog` and `vvp`), 14.0 (devel) from OSS CAD Suite; also runs on 12.0
- **Waveform viewer:** GTKWave
- **Language:** Verilog
- **Operating system:** Any
- **Additional dependencies:** none

### Build and Run

`mips_pipeline.v` includes every stage with `` `include ``, and `decode.v` and `Memory.v` include their own `src/` files. Run from the repository root, pass only `mips_pipeline.v` and the testbench to `iverilog`, and use:

- `-grelative-include`, so `` `include "src/..." `` is found relative to the file that includes it;
- `-I Fetch`, so the IF files are found.

```bash
iverilog -grelative-include -I Fetch -o mips_pipeline_tb.vvp mips_pipeline.v mips_pipeline_tb.v
vvp mips_pipeline_tb.vvp
gtkwave mips_pipeline_tb.vcd
```

`instr.mem` and `data.mem` are read from the current folder, so `vvp` must also be run from the repository root. The "Opcode not recognized: 100000" messages are the NOPs and are expected.

## Repository Organization

```text
.
├── README.md
├── mips_pipeline.v
├── mips_pipeline_tb.v
├── instr.mem
├── data.mem
├── images/
│   └── pipeline_waveform.png
├── Fetch/
│   ├── fetch.v
│   ├── pc.v
│   ├── mux.v
│   ├── incrementer.v
│   ├── InstrMem.v
│   ├── ifIdLatch.v
│   └── fetch_tb.v
├── decode/
│   ├── README.md
│   ├── decode.v
│   ├── id_stage_tb.v
│   └── src/
│       ├── regfile.v
│       ├── control.v
│       ├── signExt.v
│       └── idExLatch.v
├── execute/
│   ├── readme.md
│   ├── Execute_Testbench.v
│   ├── alu_tb.v
│   └── src/
│       ├── execute.v
│       ├── alu.v
│       ├── alu_control.v
│       ├── adder.v
│       ├── top_mux.v
│       ├── bottom_mux.v
│       └── Ex_Mem_latch.v
└── Memory_Writeback/
    ├── README.md
    ├── Memory.v
    ├── memoryTB.v
    └── src/
        ├── Mem.v
        ├── And.v
        └── mem_wb.v
```
