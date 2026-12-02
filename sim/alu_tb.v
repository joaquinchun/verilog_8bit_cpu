// self-checking ALU testbench: results and Z/C flags (see README "Flags").
module alu_tb;
    reg [7:0] a;
    reg [7:0] b;
    reg [2:0] alu_op;
    wire [7:0] result;
    wire zero;
    wire carry;

    integer errors = 0;

    alu dut (
        .a(a),
        .b(b),
        .alu_op(alu_op),
        .result(result),
        .zero(zero),
        .carry(carry)
    );

    task check;
        input [2:0] op;
        input [7:0] in_a;
        input [7:0] in_b;
        input [7:0] exp_result;
        input exp_zero;
        input exp_carry;
        begin
            alu_op = op;
            a = in_a;
            b = in_b;
            #1;
            if (result === exp_result && zero === exp_zero && carry === exp_carry)
                $display("PASS op=%b a=%0d b=%0d -> %0d Z=%b C=%b", op, in_a, in_b, result, zero, carry);
            else begin
                $display("FAIL op=%b a=%0d b=%0d -> %0d Z=%b C=%b (expected %0d Z=%b C=%b)", op, in_a, in_b, result, zero, carry, exp_result, exp_zero, exp_carry);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        // check(op, a, b, result, Z, C)
        // ADD
        check(3'b000, 5, 3, 8, 0, 0);
        check(3'b000, 255, 1, 0, 1, 1);
        check(3'b000, 127, 1, 128, 0, 0);
        check(3'b000, 200, 100, 44, 0, 1);
        // SUB
        check(3'b001, 5, 5, 0, 1, 0);
        check(3'b001, 5, 3, 2, 0, 0);
        check(3'b001, 3, 5, 254, 0, 1);
        check(3'b001, 0, 1, 255, 0, 1);
        // AND, OR, XOR
        check(3'b010, 8'b11001100, 8'b10101010, 8'b10001000, 0, 0);
        check(3'b010, 8'b11110000, 8'b00001111, 8'b00000000, 1, 0);
        check(3'b011, 8'b11001100, 8'b10101010, 8'b11101110, 0, 0);
        check(3'b100, 8'b11001100, 8'b10101010, 8'b01100110, 0, 0);
        check(3'b100, 8'b10101010, 8'b10101010, 8'b00000000, 1, 0);
        // PASS
        check(3'b110, 7, 42, 42, 0, 0);
        check(3'b110, 7, 0, 0, 1, 0);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
