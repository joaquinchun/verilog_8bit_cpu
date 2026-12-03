// RAM and output test: ST/LD results, RAM edge 0xEF, I/O addresses, and one write event per store.
module mem_tb;
    reg clk = 0;
    reg rst = 1;
    reg [1:0] count = 0;
    wire clk_en = !rst && (count == 2'd3);
    wire [7:0] mem_addr;
    wire [7:0] mem_wdata;
    wire mem_we;
    wire [7:0] r3_value;
    wire halted;
    wire [7:0] out_value;

    integer errors = 0;
    integer stores = 0;
    integer out_writes = 0;

    cpu #(.MEM_FILE("programs/mem_test.mem")) dut (
        .clk(clk),
        .rst(rst),
        .clk_en(clk_en),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .r3_value(r3_value),
        .halted(halted)
    );

    output_port out (
        .clk(clk),
        .rst(rst),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .out_value(out_value)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst)
            count <= 0;
        else
            count <= count + 1;
    end

    // counts board clocks with mem_we high, so 5 STs should give exactly 5
    always @(posedge clk) begin
        if (mem_we) begin
            stores = stores + 1;
            if (mem_addr == 8'hF2)
                out_writes = out_writes + 1;
        end
    end

    initial begin
        #5000;
        $display("FAIL timeout");
        $finish;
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

    initial begin
        $dumpfile("mem_tb.vcd");
        $dumpvars(0, mem_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        wait (halted);
        #1;

        check("R0 (LD [0x10] again)", dut.rf.regs[0], 42);
        check("R1 (LD then ADD)", dut.rf.regs[1], 84);
        check("R2 (LD [0xF0])", dut.rf.regs[2], 0);
        check("R3 (LD [0xEF])", dut.rf.regs[3], 99);
        check("RAM[0x10]", dut.ram.ram[8'h10], 42);
        check("RAM[0xEF]", dut.ram.ram[8'hEF], 99);
        check("RAM[0x20]", dut.ram.ram[8'h20], 7);
        check("output", out_value, 170);
        check("store write events", stores, 5);
        check("output write events", out_writes, 1);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
