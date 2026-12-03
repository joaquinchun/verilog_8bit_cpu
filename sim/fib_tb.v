// fibonacci end checks: halts after 233, output holds 233, reset restarts the sequence from 1.
module fib_tb;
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
    reg [7:0] last_out;
    integer i;
    integer stores_at_halt;

    cpu #(.MEM_FILE("programs/fibonacci.mem")) dut (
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

    always @(posedge clk) begin
        if (mem_we && mem_addr == 8'hF2) begin
            stores = stores + 1;
            last_out = mem_wdata;
        end
    end

    initial begin
        #20000000;
        $display("FAIL timeout");
        $finish;
    end

    task check;
        input [8*32-1:0] name;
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
        $dumpfile("fib_tb.vcd");
        $dumpvars(0, fib_tb);

        // shrink the delay loop counts to 1 so the run takes microseconds instead of 6.5 s
        #1;
        for (i = 0; i < 256; i = i + 1) begin
            if (dut.rom.rom[i] == 16'b0001000000100000) // LDI R0, 32
                dut.rom.rom[i] = 16'b0001000000000001;
            if (dut.rom.rom[i] == 16'b0001100000000000) // LDI R2, 0
                dut.rom.rom[i] = 16'b0001100000000001;
            if (dut.rom.rom[i] == 16'b0001110000000000) // LDI R3, 0
                dut.rom.rom[i] = 16'b0001110000000001;
        end

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        wait (halted);
        #1;
        check("last output before HALT", last_out, 233);
        check("halted", halted, 1);

        // nothing else should happen while halted
        stores_at_halt = stores;
        repeat (1000) @(posedge clk);
        #1;
        check("output holds", out_value, 233);
        check("still halted", halted, 1);
        check("stores while halted", stores - stores_at_halt, 0);

        @(negedge clk);
        rst = 1;
        repeat (2) @(negedge clk);
        #1;
        check("output cleared by reset", out_value, 0);
        check("PC after reset", dut.pc, 0);
        rst = 0;

        stores_at_halt = stores;
        wait (stores == stores_at_halt + 1);
        #1;
        check("first output after reset", last_out, 1);
        check("halted after reset", halted, 0);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
