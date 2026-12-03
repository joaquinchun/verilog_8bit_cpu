`timescale 1ns/1ps
module counter_tb;
    reg clk = 0;
    wire [7:0] led;
    wire [6:0] seg;
    wire [3:0] an;
    wire dp;
    integer i;
    integer stores = 0;
    reg [2:0] marker_digits = 0;
    integer expected;

    basys3_top #(.MEM_FILE("programs/counter.mem")) dut (
        .clk(clk), .btnC(1'b0), .led(led), .seg(seg), .dp(dp), .an(an)
    );
    defparam dut.digits.SCAN_COUNT = 2;

    always #5 clk = ~clk;

    initial begin
        #1;
        for (i = 0; i < 256; i = i + 1)
            case (dut.processor.rom.rom[i])
                16'hC401: dut.processor.rom.rom[i] = 16'hC480;
                16'hC801: dut.processor.rom.rom[i] = 16'hC880;
                16'hCC01: dut.processor.rom.rom[i] = 16'hCC80;
            endcase
    end

    always @(posedge clk) begin
        if (dut.mem_we) begin
            if (stores == 5) begin
                if (dut.mem_addr !== 8'hF3 || dut.mem_wdata !== 8'd1)
                    $fatal(1, "Expected the wrap marker");
            end else begin
                if (stores < 5)
                    expected = (252 + stores) % 256;
                else
                    expected = stores - 5;
                if (dut.mem_addr !== 8'hF2 || dut.mem_wdata !== expected)
                    $fatal(1, "Unexpected store at position %d", stores);
            end
            stores = stores + 1;
        end
    end

    always @(negedge clk) begin
        if (stores == 6) begin
            if (led !== 0 || seg !== 7'h10 || dp !== 1)
                $fatal(1, "Expected 999 and zero LEDs");
            case (an)
                4'b1110: marker_digits[0] = 1;
                4'b1101: marker_digits[1] = 1;
                4'b1011: marker_digits[2] = 1;
                default: $fatal(1, "Invalid digit select");
            endcase
        end else if (stores > 0 && dut.show_999 !== 0)
            $fatal(1, "Unexpected marker");
    end

    initial begin
        wait (dut.processor.halted);
        @(negedge clk);
        if (led !== 10 || stores != 16 || marker_digits !== 3'b111)
            $fatal(1, "Incomplete counter sequence");
        $display("PASS counter sequence, 999 marker, and halt at 10");
        $finish;
    end

    initial begin
        #200000;
        $fatal(1, "Counter timed out");
    end
endmodule
