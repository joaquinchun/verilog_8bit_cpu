// self-checking register file tb
    // writes, two simultaneous reads, write enable
module regfile_tb;
    reg clk = 0;
    reg write_en = 0;
    reg [1:0] write_addr = 0;
    reg [7:0] write_data = 0;
    reg [1:0] read_addr_a = 0;
    reg [1:0] read_addr_b = 0;
    wire [7:0] read_data_a;
    wire [7:0] read_data_b;
    wire [7:0] r3_value;

    integer errors = 0;

    regfile dut (
        .clk(clk),
        .write_en(write_en),
        .write_addr(write_addr),
        .write_data(write_data),
        .read_addr_a(read_addr_a),
        .read_addr_b(read_addr_b),
        .read_data_a(read_data_a),
        .read_data_b(read_data_b),
        .r3_value(r3_value)
    );

    always #5 clk = ~clk;

    task write_reg;
        input [1:0] addr;
        input [7:0] data;
        begin
            @(negedge clk);
            write_en = 1;
            write_addr = addr;
            write_data = data;
            @(negedge clk);
            write_en = 0;
        end
    endtask

    task check_read;
        input [1:0] addr_a;
        input [1:0] addr_b;
        input [7:0] exp_a;
        input [7:0] exp_b;
        begin
            read_addr_a = addr_a;
            read_addr_b = addr_b;
            #1;
            if (read_data_a === exp_a && read_data_b === exp_b)
                $display("PASS R%0d=%0d R%0d=%0d", addr_a, read_data_a, addr_b, read_data_b);
            else begin
                $display("FAIL R%0d=%0d R%0d=%0d (expected %0d, %0d)", addr_a, read_data_a, addr_b, read_data_b, exp_a, exp_b);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        write_reg(0, 7);
        write_reg(1, 3);
        write_reg(2, 50);
        write_reg(3, 200);

        // both ports read at the same time
        check_read(0, 1, 7, 3);
        check_read(1, 0, 3, 7);
        check_read(2, 3, 50, 200);
        check_read(2, 2, 50, 50);

        // write_en = 0: changing write_data must not change R0
        @(negedge clk);
        write_addr = 0;
        write_data = 99;
        @(negedge clk);
        @(negedge clk);
        check_read(0, 1, 7, 3);

        // overwrite R0 with write_en = 1
        write_reg(0, 42);
        check_read(0, 1, 42, 3);

        if (r3_value === 200)
            $display("PASS r3_value=%0d", r3_value);
        else begin
            $display("FAIL r3_value=%0d (expected 200)", r3_value);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
