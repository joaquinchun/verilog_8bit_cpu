// arithmetic, logic, and saved flag test: checks every register and saved C after each instruction.
module arith_tb;
    reg clk = 0;
    reg rst = 1;
    reg [1:0] count = 0;
    wire clk_en = !rst && (count == 2'd3);
    wire [7:0] mem_addr;
    wire [7:0] mem_wdata;
    wire mem_we;
    wire [7:0] r3_value;
    wire halted;

    integer errors = 0;

    cpu #(.MEM_FILE("programs/arith_test.mem")) dut (
        .clk(clk),
        .rst(rst),
        .clk_en(clk_en),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .r3_value(r3_value),
        .halted(halted)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst)
            count <= 0;
        else
            count <= count + 1;
    end

    // stop if the CPU gets stuck
    initial begin
        #5000;
        $display("FAIL timeout");
        $finish;
    end

    // wait for one instruction to finish EXECUTE, then compare all registers and saved C
    task step;
        input [8*16-1:0] name;
        input [7:0] r0;
        input [7:0] r1;
        input [7:0] r2;
        input [7:0] r3;
        input c;
        begin
            wait (dut.state == 3'd2);
            wait (dut.state != 3'd2);
            #1;
            if (dut.rf.regs[0] === r0 && dut.rf.regs[1] === r1 && dut.rf.regs[2] === r2 && dut.rf.regs[3] === r3 && dut.c_flag === c)
                $display("PASS %0s: R0=%0d R1=%0d R2=%0d R3=%0d C=%b", name, r0, r1, r2, r3, c);
            else begin
                $display("FAIL %0s: R0=%0d R1=%0d R2=%0d R3=%0d C=%b (expected R0=%0d R1=%0d R2=%0d R3=%0d C=%b)", name, dut.rf.regs[0], dut.rf.regs[1], dut.rf.regs[2], dut.rf.regs[3], dut.c_flag, r0, r1, r2, r3, c);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("arith_tb.vcd");
        $dumpvars(0, arith_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // step(name, R0, R1, R2, R3, C); x = not written yet
        step("LDI R0, 200", 200, 8'bx, 8'bx, 8'bx, 0);
        step("LDI R1, 100", 200, 100, 8'bx, 8'bx, 0);
        step("ADD R0, R1", 44, 100, 8'bx, 8'bx, 1);
        step("LDI R2, 7", 44, 100, 7, 8'bx, 1);
        step("MOV R3, R2", 44, 100, 7, 7, 1);
        step("ADD R2, R3", 44, 100, 14, 7, 0);
        step("CMP R2, R3", 44, 100, 14, 7, 0);
        step("CMP R3, R2", 44, 100, 14, 7, 1);
        step("OR R2, R3", 44, 100, 15, 7, 1);
        step("LDI R1, 15", 44, 15, 15, 7, 1);
        step("CMP R1, R2", 44, 15, 15, 7, 0);
        step("ADD R1, R1", 44, 30, 15, 7, 0);
        step("LDI R3, 255", 44, 30, 15, 255, 0);
        step("LDI R0, 1", 1, 30, 15, 255, 0);
        step("ADD R3, R0", 1, 30, 15, 0, 1);

        repeat (16) @(posedge clk);
        #1;
        if (halted)
            $display("PASS halted");
        else begin
            $display("FAIL not halted after the last instruction");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
