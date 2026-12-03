// SUB->JZ and ADDI->JZ test: checks which instructions actually ran, taken and not taken.
module branch_tb;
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
    reg [7:0] trace [0:31];
    integer n = 0;
    integer k = 0;

    cpu #(.MEM_FILE("programs/branch_test.mem")) dut (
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

    // in CAPTURE, PC is still the address of the instruction being loaded into IR
    always @(posedge clk) begin
        if (clk_en && dut.state == 3'd1 && n < 32) begin
            trace[n] = dut.pc;
            n = n + 1;
        end
    end

    initial begin
        #5000;
        $display("FAIL timeout");
        $finish;
    end

    // the k-th instruction that ran should be at addr
    task ran;
        input [8*24-1:0] name;
        input [7:0] addr;
        begin
            if (k < n && trace[k] === addr)
                $display("PASS %0s: ran address %0d", name, addr);
            else begin
                $display("FAIL %0s: ran address %0d (expected %0d)", name, trace[k], addr);
                errors = errors + 1;
            end
            k = k + 1;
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
        $dumpfile("branch_tb.vcd");
        $dumpvars(0, branch_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        wait (halted);
        #1;

        ran("LDI R0, 5", 0);
        ran("LDI R1, 5", 1);
        ran("SUB R1, R0", 2);
        ran("JZ 5", 3);
        ran("taken: skip to 5", 5);
        ran("LDI R2, 3", 6);
        ran("SUB R2, R0", 7);
        ran("JZ 10", 8);
        ran("not taken: next is 9", 9);
        ran("LDI R1, 254", 10);
        ran("ADDI R1, 1", 11);
        ran("JZ 16", 12);
        ran("not taken: next is 13", 13);
        ran("ADDI R1, 1", 14);
        ran("JZ 17", 15);
        ran("taken: skip to HALT", 17);
        check("instructions run", n, 16);

        check("R0", dut.rf.regs[0], 9);
        check("R1", dut.rf.regs[1], 0);
        check("R2", dut.rf.regs[2], 7);
        check("R3 (never written)", dut.rf.regs[3], 8'bx);
        check("saved Z", dut.z_flag, 1);
        check("saved C", dut.c_flag, 1);
        check("PC after HALT", dut.pc, 18);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
