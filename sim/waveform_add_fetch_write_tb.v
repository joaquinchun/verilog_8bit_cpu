`timescale 1ns/1ps

module waveform_add_fetch_write_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg [1:0] count = 2'd0;
    wire clk_en = !rst && (count == 2'd3);
    wire [7:0] r3_value;
    wire halted;

    cpu #(.MEM_FILE("waveform_add_fetch_write.mem")) dut (
        .clk(clk),
        .rst(rst),
        .clk_en(clk_en),
        .mem_addr(),
        .mem_wdata(),
        .mem_we(),
        .r3_value(r3_value),
        .halted(halted)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst)
            count <= 2'd0;
        else
            count <= count + 2'd1;
    end

    initial begin
        repeat (2) @(negedge clk);
        rst = 1'b0;

        wait (halted);
        repeat (4) @(negedge clk);
        if (r3_value !== 8'd8)
            $fatal(1, "Expected R3 = 8, got %0d", r3_value);

        $display("PASS: R3 = %0d", r3_value);
        $finish;
    end

    initial begin
        #2000;
        $fatal(1, "CPU did not halt");
    end
endmodule
