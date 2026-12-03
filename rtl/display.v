// shows an 8-bit value (0-255) in decimal on the right three digits, with leading zeros (5 -> 005).
// segments, decimal point, and digit enables are active low; the leftmost digit and dp stay off.
module display #(
    parameter SCAN_COUNT = 100000 // board clocks per digit: 1 ms at 100 MHz
) (
    input wire clk,
    input wire rst,
    input wire [7:0] value,
    input wire show_999,
    output reg [6:0] seg, // {g, f, e, d, c, b, a}
    output wire dp,
    output reg [3:0] an // an[3] is the leftmost digit
);
    wire [3:0] hundreds = value / 100;
    wire [3:0] tens = (value / 10) % 10;
    wire [3:0] ones = value % 10;

    reg [16:0] scan_count;
    reg [1:0] digit;
    reg [3:0] shown;

    // move to the next digit every SCAN_COUNT clocks: ones, tens, hundreds, repeat
    always @(posedge clk) begin
        if (rst) begin
            scan_count <= 0;
            digit <= 0;
        end else if (scan_count == SCAN_COUNT - 1) begin
            scan_count <= 0;
            digit <= (digit == 2) ? 0 : digit + 1;
        end else begin
            scan_count <= scan_count + 1;
        end
    end

    always @* begin
        case (digit)
            2'd0: begin
                shown = ones;
                an = 4'b1110;
            end
            2'd1: begin
                shown = tens;
                an = 4'b1101;
            end
            default: begin
                shown = hundreds;
                an = 4'b1011;
            end
        endcase
        if (show_999)
            shown = 4'd9;
    end

    // 0 turns a segment on
    always @* begin
        case (shown)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end

    assign dp = 1'b1;
endmodule
