`timescale 1ns/1ps

// fetch timing testbench: IR gets each ROM word, PC steps once, states 4 clocks apart.
module fetch_tb;
    reg clk = 0;
    reg rst = 1;
    reg [1:0] count = 0;
    wire clk_en = !rst && (count == 2'd3);
    wire [7:0] mem_addr;
    wire [7:0] mem_wdata;
    wire mem_we;
    wire [7:0] r3_value;
    wire halted;

    reg [15:0] expected [0:3];
    integer k;
    integer errors = 0;
    integer last_change = -1;

    cpu #(.MEM_FILE("programs/fetch_test.mem")) dut (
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

    // every state change after reset must be 40 time units (4 clocks) after the last one
    always @(dut.state) begin
        if (!rst) begin
            if (last_change >= 0 && $time - last_change != 40) begin
                $display("FAIL state changed %0d units after the last change (expected 40)", $time - last_change);
                errors = errors + 1;
            end
            last_change = $time;
        end
    end

    initial begin
        $dumpfile("fetch_tb.vcd");
        $dumpvars(0, fetch_tb);

        expected[0] = 16'b0001000000000001;
        expected[1] = 16'b0001010000000010;
        expected[2] = 16'b0001100000000011;
        expected[3] = 16'b0001110000000100;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        for (k = 0; k < 4; k = k + 1) begin
            wait (dut.state == 3'd2);
            #1;
            if (dut.ir === expected[k] && dut.pc === k + 1)
                $display("PASS instruction %0d: IR=%b PC=%0d", k, dut.ir, dut.pc);
            else begin
                $display("FAIL instruction %0d: IR=%b PC=%0d (expected %b, %0d)", k, dut.ir, dut.pc, expected[k], k + 1);
                errors = errors + 1;
            end
            wait (dut.state != 3'd2);
        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
