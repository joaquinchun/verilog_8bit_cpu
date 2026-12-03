// self-checking output port tb
// captures only stores to 0xF2, holds between stores, reset clears
module output_port_tb;
    reg clk = 0;
    reg rst = 0;
    reg [7:0] mem_addr = 0;
    reg [7:0] mem_wdata = 0;
    reg mem_we = 0;
    wire [7:0] out_value;

    integer errors = 0;

    output_port dut (
        .clk(clk),
        .rst(rst),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .out_value(out_value)
    );

    always #5 clk = ~clk;

    // one board clock with mem_we high, like one ST
    task store;
        input [7:0] addr;
        input [7:0] data;
        begin
            @(negedge clk);
            mem_addr = addr;
            mem_wdata = data;
            mem_we = 1;
            @(negedge clk);
            mem_we = 0;
        end
    endtask

    task check;
        input [8*32-1:0] name;
        input [7:0] expected;
        begin
            #1;
            if (out_value === expected)
                $display("PASS %0s: out = %0d", name, out_value);
            else begin
                $display("FAIL %0s: out = %0d (expected %0d)", name, out_value, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        rst = 1;
        @(negedge clk);
        rst = 0;
        check("reset clears", 0);

        store(8'hF2, 170);
        check("store 170 to 0xF2", 170);

        store(8'hF1, 5);
        check("store to 0xF1 ignored", 170);
        store(8'hF3, 6);
        check("store to 0xF3 ignored", 170);
        store(8'h10, 7);
        check("store to RAM 0x10 ignored", 170);

        // address and data change, but mem_we stays 0
        @(negedge clk);
        mem_addr = 8'hF2;
        mem_wdata = 99;
        repeat (3) @(negedge clk);
        check("mem_we=0 ignored", 170);

        repeat (20) @(negedge clk);
        check("holds over time", 170);

        store(8'hF2, 255);
        check("store 255 to 0xF2", 255);
        store(8'hF2, 0);
        check("store 0 to 0xF2", 0);
        store(8'hF2, 1);
        check("store 1 to 0xF2", 1);

        @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        check("reset clears again", 0);

        // reset and a store on the same clock: reset wins
        @(negedge clk);
        rst = 1;
        mem_addr = 8'hF2;
        mem_wdata = 42;
        mem_we = 1;
        @(negedge clk);
        rst = 0;
        mem_we = 0;
        check("reset beats store", 0);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
