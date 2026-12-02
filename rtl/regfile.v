// Four general-purpose 8-bit registers with two read ports and one write port.
module regfile (
    input  wire       clk,
    input  wire       write_en,   // Write Enable
    input  wire [1:0] write_addr, // Which register to write R0 through R3
    input  wire [7:0] write_data, // 8-bit value to write
    input  wire [1:0] read_addr_a,
    input  wire [1:0] read_addr_b,
    output wire [7:0] read_data_a,
    output wire [7:0] read_data_b,
    output wire [7:0] r3_value    // Dedicated debug output that always shows R3
);
    reg [7:0] regs [0:3];

    always @(posedge clk) begin
        if (write_en) begin
            regs[write_addr] <= write_data;
        end
    end

    assign read_data_a = regs[read_addr_a];
    assign read_data_b = regs[read_addr_b];
    assign r3_value = regs[3];

endmodule
