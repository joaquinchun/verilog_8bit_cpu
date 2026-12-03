// Basys 3 FPGA synthesis top: CPU, memory-mapped output, LEDs, and seven-segment display.
module basys3_top #(
    parameter MEM_FILE = "counter.mem"   // or "fibonacci.mem"; one program per build
) (
    input  wire       clk,       // 100 MHz board clock
    input  wire       btnC,      // reset button, active high
    output wire [7:0] led,
    output wire [6:0] seg,
    output wire       dp,
    output wire [3:0] an
);
    reg rst_ff = 1'b1;
    reg rst    = 1'b1;
    reg [1:0] count;
    wire clk_en;
    wire [7:0] mem_addr;
    wire [7:0] mem_wdata;
    wire mem_we;
    wire [7:0] out_value;
    wire show_999;

    always @(posedge clk) begin
        rst_ff <= btnC;
        rst    <= rst_ff;

        if (rst)
            count <= 2'd0;
        else
            count <= count + 2'd1;
    end

    assign clk_en = !rst && (count == 2'd3);

    cpu #(.MEM_FILE(MEM_FILE)) processor (
        .clk(clk),
        .rst(rst),
        .clk_en(clk_en),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .r3_value(),
        .halted()
    );

    output_port port (
        .clk(clk),
        .rst(rst),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_we(mem_we),
        .out_value(out_value),
        .show_999(show_999)
    );

    assign led = out_value;

    display digits (
        .clk(clk),
        .rst(rst),
        .value(out_value),
        .show_999(show_999),
        .seg(seg),
        .dp(dp),
        .an(an)
    );
endmodule
