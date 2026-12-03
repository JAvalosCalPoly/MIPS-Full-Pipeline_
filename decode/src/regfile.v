module regfile (
    input wire clk,
    rst,
    regwrite,
    input wire [4:0] rs,
    rt,
    rd,
    input wire [31:0] writedata,
    output wire [31:0] A_readdat1,
    B_readdat2
);

    reg [31:0] registers[31:0];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1) registers[i] = 32'b0;
    end

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) registers[i] <= 32'b0;
        end else if (regwrite && rd != 5'd0) begin
            registers[rd] <= writedata;
        end
    end

    assign A_readdat1 = registers[rs];
    assign B_readdat2 = registers[rt];
endmodule
