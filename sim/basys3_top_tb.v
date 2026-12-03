`timescale 1ns/1ps
module basys3_top_tb;
    reg clk = 0;
    reg btnC = 0;
    wire [7:0] led;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;

    basys3_top #(.MEM_FILE("programs/display_test.mem")) dut (
        .clk(clk), .btnC(btnC), .led(led), .seg(seg), .dp(dp), .an(an)
    );
    defparam dut.digits.SCAN_COUNT = 2;

    localparam ZERO = 7'h40, ONE = 7'h79, TWO = 7'h24, FIVE = 7'h12,
               SEVEN = 7'h78, NINE = 7'h10;

    always #5 clk = ~clk;

    task check_scan;
        input [7:0] value;
        input [6:0] hundreds, tens, ones;
        begin
            @(negedge an[0]);
            @(negedge clk);
            if (an !== 4'b1110 || seg !== ones || dp !== 1 || led !== value)
                $fatal(1, "Ones digit or LEDs incorrect for %d", value);
            repeat (2) @(negedge clk);
            if (an !== 4'b1101 || seg !== tens || dp !== 1 || led !== value)
                $fatal(1, "Tens digit or LEDs incorrect for %d", value);
            repeat (2) @(negedge clk);
            if (an !== 4'b1011 || seg !== hundreds || dp !== 1 || led !== value)
                $fatal(1, "Hundreds digit or LEDs incorrect for %d", value);
        end
    endtask

    task check_store;
        input [7:0] value;
        input [6:0] hundreds, tens, ones;
        begin
            wait (dut.mem_we && dut.mem_addr == 8'hF2);
            @(posedge clk);
            check_scan(value, hundreds, tens, ones);
        end
    endtask

    initial begin
        check_store(0, ZERO, ZERO, ZERO);
        check_store(9, ZERO, ZERO, NINE);
        check_store(10, ZERO, ONE, ZERO);
        check_store(99, ZERO, NINE, NINE);
        check_store(100, ONE, ZERO, ZERO);
        check_store(170, ONE, SEVEN, ZERO);
        wait (dut.mem_we && dut.mem_addr == 8'h10);
        @(posedge clk);
        check_scan(170, ONE, SEVEN, ZERO);
        check_store(255, TWO, FIVE, FIVE);
        wait (dut.processor.halted);
        check_scan(255, TWO, FIVE, FIVE);
        btnC = 1;
        repeat (4) @(negedge clk);
        if (led !== 0 || dut.processor.halted !== 0)
            $fatal(1, "Button reset failed");
        $display("PASS board displays");
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Board display test timed out");
    end
endmodule
