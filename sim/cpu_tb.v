// smoke test: LDI R1, 5; MOV R3, R1; HALT. checks registers, halt, and reset restart.
module cpu_tb;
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
    integer cycles;

    cpu #(.MEM_FILE("programs/smoke.mem")) dut (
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

    // a halted CPU must never write a register
    always @(posedge clk) begin
        if (halted && dut.reg_write_en) begin
            $display("FAIL register write while halted");
            errors = errors + 1;
        end
    end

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

    task run_until_halted;
        begin
            cycles = 0;
            while (!halted && cycles < 200) begin
                @(posedge clk);
                cycles = cycles + 1;
            end
            if (!halted) begin
                $display("FAIL timeout: CPU never halted");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("cpu_tb.vcd");
        $dumpvars(0, cpu_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        run_until_halted;
        check("R1", dut.rf.regs[1], 5);
        check("R3", r3_value, 5);
        check("PC after HALT", dut.pc, 3);

        // stay halted for 20 more CPU steps: nothing may change
        repeat (80) @(posedge clk);
        #1;
        check("halted", halted, 1);
        check("PC still", dut.pc, 3);
        check("R3 still", r3_value, 5);

        // reset restarts at address 0; clear R3 first so the rerun must write it again
        @(negedge clk);
        rst = 1;
        dut.rf.regs[3] = 0;
        @(negedge clk);
        check("PC after reset", dut.pc, 0);
        check("halted after reset", halted, 0);
        rst = 0;

        run_until_halted;
        check("R3 after rerun", r3_value, 5);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
