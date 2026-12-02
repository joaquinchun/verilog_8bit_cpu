// synchronous program ROM containing 256 instruction words of 16 bits each.
module program_rom #(
    parameter MEM_FILE = "demo.mem"
) (
    input wire clk,
    input wire [7:0] addr,
    output reg [15:0] instruction
);
    reg [15:0] rom [0:255];
    integer i;

    initial begin
        // unlisted words stay 0 (HALT)
        for (i = 0; i < 256; i = i + 1)
            rom[i] = 16'b0;
        $readmemb(MEM_FILE, rom);
    end

    always @(posedge clk) begin
        instruction <= rom[addr];
    end
endmodule
