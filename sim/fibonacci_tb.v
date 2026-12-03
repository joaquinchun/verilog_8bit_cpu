`timescale 1ns/1ps
module fibonacci_tb;
    reg clk = 0;
    reg btnC = 0;
    wire [7:0] led;
    reg [7:0] expected [0:12];
    integer stores = 0;

    basys3_top #(.MEM_FILE("programs/fibonacci.mem")) dut (
        .clk(clk), .btnC(btnC), .led(led), .seg(), .dp(), .an()
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (dut.rst)
            stores = 0;
        else if (dut.mem_we && dut.mem_addr == 8'hF2) begin
            if (stores >= 13 || dut.mem_wdata !== expected[stores])
                $fatal(1, "Unexpected Fibonacci write %0d: %0d", stores, dut.mem_wdata);
            stores = stores + 1;
        end
    end

    task check_halt;
        begin
            wait (dut.processor.halted);
            repeat (16) @(negedge clk);
            if (stores != 13 || led !== 8'd233 || dut.processor.halted !== 1'b1)
                $fatal(1, "Expected 13 writes and HALT with 233 displayed");
        end
    endtask

    initial begin
        expected[0] = 1;
        expected[1] = 1;
        expected[2] = 2;
        expected[3] = 3;
        expected[4] = 5;
        expected[5] = 8;
        expected[6] = 13;
        expected[7] = 21;
        expected[8] = 34;
        expected[9] = 55;
        expected[10] = 89;
        expected[11] = 144;
        expected[12] = 233;

        #1;
        if (dut.processor.rom.rom[7] !== 16'h1020 ||
            dut.processor.rom.rom[8] !== 16'h1800 ||
            dut.processor.rom.rom[9] !== 16'h1C00)
            $fatal(1, "Unexpected Fibonacci delay initialization");
        dut.processor.rom.rom[7] = 16'h1002;
        dut.processor.rom.rom[8] = 16'h1802;
        dut.processor.rom.rom[9] = 16'h1C02;

        check_halt;
        btnC = 1;
        repeat (4) @(negedge clk);
        if (led !== 0 || dut.processor.halted !== 0)
            $fatal(1, "Reset failed");
        btnC = 0;
        check_halt;
        $display("PASS Fibonacci sequence, halt at 233, and restart");
        $finish;
    end

    initial begin
        #500000;
        $fatal(1, "Fibonacci test timed out");
    end
endmodule
