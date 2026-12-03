// Memory-mapped output register at data address 0xF2.
// Watches the CPU's store signals; drives the LEDs and the seven-segment display.
module output_port (
    input  wire       clk,
    input  wire       rst,        // synchronous, active high; clears the output
    input  wire [7:0] mem_addr,
    input  wire [7:0] mem_wdata,
    input  wire       mem_we,     // high for exactly one board clock per ST
    output reg  [7:0] out_value   // held until the next store to 0xF2 or reset
);
    always @(posedge clk) begin
        if (rst)
            out_value <= 8'd0;
        else if (mem_we && (mem_addr == 8'hF2))
            out_value <= mem_wdata;
    end
endmodule
