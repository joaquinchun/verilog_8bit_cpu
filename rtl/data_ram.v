// Synchronous data RAM for addresses 0x00-0xEF (240 bytes).
// Addresses 0xF0-0xFF are I/O: never written here, and read as 0.
module data_ram (
    input  wire       clk,
    input  wire [7:0] addr,
    input  wire       write_en,   // the CPU's mem_we (already one board clock per ST)
    input  wire [7:0] write_data,
    output reg  [7:0] read_data
);
    reg [7:0] ram [0:239];

    always @(posedge clk) begin
        if (write_en && (addr < 8'hF0))
            ram[addr] <= write_data;
    end

    // I/O addresses read as 0
    always @(posedge clk) begin
        if (addr < 8'hF0)
            read_data <= ram[addr];
        else
            read_data <= 8'd0;
    end
endmodule
