module instrMem (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] addr,
    output wire  [31:0] data
);

    reg [31:0] mem [0:63];
    integer i;


    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h80000000;
        $readmemb("instr.mem", mem);
    end

    assign data = mem[addr];

endmodule