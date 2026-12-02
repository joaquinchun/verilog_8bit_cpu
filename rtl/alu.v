// combinational 8-bit arithmetic unit; CMP reuses subtraction.
// outputs Z (zero) and C (unsigned carry/borrow); see README "Flags".
module alu (
    input wire [7:0] a,
    input wire [7:0] b,
    input wire [2:0] alu_op,
    output reg [7:0] result,
    output reg zero,
    output reg carry
);
    localparam [2:0] ALU_ADD = 3'b000;
    localparam [2:0] ALU_SUB = 3'b001;
    localparam [2:0] ALU_AND = 3'b010;
    localparam [2:0] ALU_OR = 3'b011;
    localparam [2:0] ALU_XOR = 3'b100;
    localparam [2:0] ALU_MUL = 3'b101;
    localparam [2:0] ALU_PASS = 3'b110;

    always @* begin
        result = 8'b00000000;
        zero = 1'b0;
        carry = 1'b0;
        // Carry bit follows x86. C = 1 when a borrow occured

        case (alu_op)
            ALU_ADD: begin
                // 9-bit add: bit 8 is the carry
                {carry, result} = {1'b0, a} + {1'b0, b};
            end
            ALU_SUB: begin
                result = a - b;
                carry = (a < b);
            end
            ALU_AND: begin
                result = a & b;
            end
            ALU_OR: begin
                result = a | b;
            end
            ALU_XOR: begin
                result = a ^ b;
            end
            ALU_PASS: begin
                result = b;
            end
            default: begin end
        endcase
        zero = (result == 8'b00000000);
    end
endmodule
