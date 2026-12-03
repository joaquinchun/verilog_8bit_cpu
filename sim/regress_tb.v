// regression for all 15 core instructions
// checks all registers, saved Z and C, and PC after every instruction, then HALT and reset
module regress_tb;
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
    integer writes = 0;

    cpu #(.MEM_FILE("programs/regress_test.mem")) dut (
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

    // counts register and memory writes, to show none happen while halted
    always @(posedge clk) begin
        if (dut.reg_write_en || mem_we)
            writes = writes + 1;
    end

    initial begin
        #10000;
        $display("FAIL timeout");
        $finish;
    end

    // wait for one instruction to finish (EXECUTE, plus LOAD_WB for LD), then compare everything
    task step;
        input [8*20-1:0] name;
        input [7:0] r0;
        input [7:0] r1;
        input [7:0] r2;
        input [7:0] r3;
        input z;
        input c;
        input [7:0] pc;
        begin
            wait (dut.state == 3'd2);
            wait (dut.state == 3'd0 || dut.state == 3'd4);
            #1;
            if (dut.rf.regs[0] === r0 && dut.rf.regs[1] === r1 && dut.rf.regs[2] === r2 && dut.rf.regs[3] === r3 && dut.z_flag === z && dut.c_flag === c && dut.pc === pc)
                $display("PASS %0s: R0=%0d R1=%0d R2=%0d R3=%0d Z=%b C=%b PC=%0d", name, r0, r1, r2, r3, z, c, pc);
            else begin
                $display("FAIL %0s: R0=%0d R1=%0d R2=%0d R3=%0d Z=%b C=%b PC=%0d (expected R0=%0d R1=%0d R2=%0d R3=%0d Z=%b C=%b PC=%0d)", name, dut.rf.regs[0], dut.rf.regs[1], dut.rf.regs[2], dut.rf.regs[3], dut.z_flag, dut.c_flag, dut.pc, r0, r1, r2, r3, z, c, pc);
                errors = errors + 1;
            end
        end
    endtask

    task check;
        input [8*24-1:0] name;
        input [7:0] actual;
        input [7:0] expected;
        begin
            if (actual === expected)
                $display("PASS %0s = %0d", name, actual);
            else begin
                $display("FAIL %0s = %0d (expected %0d)", name, actual, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("regress_tb.vcd");
        $dumpvars(0, regress_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // step(name, R0, R1, R2, R3, Z, C, PC); x = not written yet
        step("LDI R0, 200", 200, 8'bx, 8'bx, 8'bx, 0, 0, 1);
        step("LDI R1, 100", 200, 100, 8'bx, 8'bx, 0, 0, 2);
        step("ADD carry", 44, 100, 8'bx, 8'bx, 0, 1, 3);
        step("LDI R2, 255", 44, 100, 255, 8'bx, 0, 1, 4);
        step("LDI R3, 1", 44, 100, 255, 1, 0, 1, 5);
        step("ADD zero+carry", 44, 100, 0, 1, 1, 1, 6);
        step("MOV keeps flags", 44, 44, 0, 1, 1, 1, 7);
        step("LDI R2, 5", 44, 44, 5, 1, 1, 1, 8);
        step("LDI R3, 5", 44, 44, 5, 5, 1, 1, 9);
        step("CMP equal", 44, 44, 5, 5, 1, 0, 10);
        step("LDI R3, 9", 44, 44, 5, 9, 1, 0, 11);
        step("CMP borrow", 44, 44, 5, 9, 0, 1, 12);
        step("CMP greater", 44, 44, 5, 9, 0, 0, 13);
        step("LDI R0, 3", 3, 44, 5, 9, 0, 0, 14);
        step("LDI R1, 5", 3, 5, 5, 9, 0, 0, 15);
        step("LDI R3, 251", 3, 5, 5, 251, 0, 0, 16);
        step("ADD to zero", 3, 5, 5, 0, 1, 1, 17);
        step("OR keeps flags", 7, 5, 5, 0, 1, 1, 18);
        step("ST R0, [0x30]", 7, 5, 5, 0, 1, 1, 19);
        step("LD from RAM", 7, 5, 7, 0, 1, 1, 20);
        step("LDI R3, 99", 7, 5, 7, 99, 1, 1, 21);
        step("LD from I/O", 7, 5, 7, 0, 1, 1, 22);
        step("CMP equal", 7, 5, 7, 0, 1, 0, 23);
        step("JZ taken", 7, 5, 7, 0, 1, 0, 25);
        step("CMP R0, R3", 7, 5, 7, 0, 0, 0, 26);
        step("JZ not taken", 7, 5, 7, 0, 0, 0, 27);
        step("MOV R3, R0", 7, 5, 7, 7, 0, 0, 28);
        step("LDI keeps flags", 0, 5, 7, 7, 0, 0, 29);
        step("ADDI no carry", 255, 5, 7, 7, 0, 0, 30);
        step("ADDI zero+carry", 0, 5, 7, 7, 1, 1, 31);
        step("ADDI minus 1", 0, 4, 7, 7, 0, 1, 32);
        step("SUB", 0, 4, 3, 7, 0, 0, 33);
        step("SUB borrow", 0, 4, 252, 7, 0, 1, 34);
        step("SUB zero", 0, 4, 252, 0, 1, 0, 35);
        step("ST R2, [0x31]", 0, 4, 252, 0, 1, 0, 36);
        step("JNZ not taken", 0, 4, 252, 0, 1, 0, 37);
        step("LDI R0, 90", 90, 4, 252, 0, 1, 0, 38);
        step("LDI R1, 60", 90, 60, 252, 0, 1, 0, 39);
        step("AND keeps flags", 24, 60, 252, 0, 1, 0, 40);
        step("XOR keeps flags", 24, 36, 252, 0, 1, 0, 41);
        step("ADDI R3, 1", 24, 36, 252, 1, 0, 0, 42);
        step("JNZ taken", 24, 36, 252, 1, 0, 0, 44);
        step("JMP", 24, 36, 252, 1, 0, 0, 46);
        step("HALT", 24, 36, 252, 1, 0, 0, 47);

        check("RAM[0x30]", dut.ram.ram[8'h30], 7);
        check("RAM[0x31]", dut.ram.ram[8'h31], 252);

        // halted: nothing changes for 100 clocks
        writes = 0;
        repeat (100) @(posedge clk);
        #1;
        check("halted", halted, 1);
        check("PC while halted", dut.pc, 47);
        check("writes while halted", writes, 0);

        // reset: PC and flags clear, registers keep their values, program runs again
        @(negedge clk);
        rst = 1;
        repeat (2) @(negedge clk);
        rst = 0;
        #1;
        check("PC after reset", dut.pc, 0);
        check("Z after reset", dut.z_flag, 0);
        check("C after reset", dut.c_flag, 0);
        step("rerun LDI R0, 200", 200, 36, 252, 1, 0, 0, 1);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
