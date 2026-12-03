// multicycle 8-bit CPU with a control FSM and synchronous instruction/data memories.
// see README "Design decisions" for the signal list and ALU control codes.
module cpu #(
    parameter MEM_FILE = "demo.mem"
) (
    input wire clk,
    input wire rst, // synchronous, active high
    input wire clk_en, // one board clock high out of every four
    output wire [7:0] mem_addr, // data address for LD/ST (instruction's low byte)
    output wire [7:0] mem_wdata, // byte being stored (R[Rd])
    output wire mem_we, // high for exactly one board clock per ST
    output wire [7:0] r3_value, // debug only: R3 for simulation
    output wire halted // 1 while in the HALT state
);
    localparam [2:0] S_FETCH = 3'd0;
    localparam [2:0] S_CAPTURE = 3'd1;
    localparam [2:0] S_EXECUTE = 3'd2;
    localparam [2:0] S_LOAD_WB = 3'd3;
    localparam [2:0] S_HALT = 3'd4;

    localparam [3:0] OP_HALT = 4'h0;
    localparam [3:0] OP_LDI  = 4'h1;
    localparam [3:0] OP_ADD  = 4'h2;
    localparam [3:0] OP_LD = 4'h3;
    localparam [3:0] OP_ST   = 4'h4;
    localparam [3:0] OP_JMP  = 4'h5;
    localparam [3:0] OP_JNZ  = 4'h6;
    localparam [3:0] OP_SUB  = 4'h7;
    localparam [3:0] OP_CMP  = 4'h8;
    localparam [3:0] OP_JZ   = 4'h9;
    localparam [3:0] OP_MOV  = 4'hB;
    localparam [3:0] OP_ADDI = 4'hC;
    localparam [3:0] OP_AND  = 4'hD;
    localparam [3:0] OP_OR   = 4'hE;
    localparam [3:0] OP_XOR  = 4'hF;

    localparam [2:0] ALU_ADD = 3'b000;
    localparam [2:0] ALU_SUB = 3'b001;
    localparam [2:0] ALU_AND = 3'b010;
    localparam [2:0] ALU_OR = 3'b011;
    localparam [2:0] ALU_XOR = 3'b100;
    localparam [2:0] ALU_PASS = 3'b110;

    reg [7:0] pc;
    reg [15:0] ir;
    reg [2:0] state;
    reg c_flag;
    reg z_flag;
    wire [15:0] rom_data;
    wire [7:0] mem_rdata;

    wire [3:0] opcode = ir[15:12];
    wire [1:0] rd = ir[11:10];
    wire [1:0] rs = ir[9:8];
    wire [7:0] imm = ir[7:0];

    wire [7:0] rd_value;
    wire [7:0] rs_value;
    wire [7:0] alu_result;
    wire alu_zero;
    wire alu_carry;

    reg [2:0] alu_op;
    reg use_imm;
    reg writes_rd;
    reg writes_flags;

    // decode: what the current instruction needs from the ALU and register file
    always @* begin
        alu_op = ALU_PASS;
        use_imm = 1'b0;
        writes_rd = 1'b0;
        writes_flags = 1'b0;
        case (opcode)
            OP_LDI: begin
                use_imm = 1'b1;
                writes_rd = 1'b1;
            end
            OP_MOV: begin
                writes_rd = 1'b1;
            end
            OP_ADD: begin
                alu_op = ALU_ADD;
                writes_rd = 1'b1;
                writes_flags = 1'b1;
            end
            OP_ST: begin
                // See below for assign
            end
            OP_SUB: begin
                alu_op = ALU_SUB;
                writes_rd = 1'b1;
                writes_flags = 1'b1;
            end
            OP_CMP: begin
                alu_op = ALU_SUB;
                writes_flags = 1'b1;
            end
            OP_ADDI: begin
                alu_op = ALU_ADD;
                writes_rd = 1'b1;
                writes_flags = 1'b1;
                use_imm = 1'b1;
            end
            OP_AND: begin
                alu_op = ALU_AND;
                writes_rd = 1'b1;
            end
            OP_OR: begin
                alu_op = ALU_OR;
                writes_rd = 1'b1;
            end
            OP_XOR: begin
                alu_op = ALU_XOR;
                writes_rd = 1'b1;
            end
            default: begin end
        endcase
    end

    // OP_ST
    assign mem_addr  = ir[7:0];
    assign mem_wdata = rd_value;
    assign mem_we    = !rst && clk_en && (state == S_EXECUTE) && (opcode == OP_ST);

    // LD writes its register one step later, in LOAD_WB, once the RAM byte is ready
    wire reg_write_en = !rst && clk_en && ((state == S_EXECUTE && writes_rd) || state == S_LOAD_WB);
    wire [7:0] write_back = (state == S_LOAD_WB) ? mem_rdata : alu_result;

    program_rom #(.MEM_FILE(MEM_FILE)) rom (
        .clk(clk),
        .addr(pc),
        .instruction(rom_data)
    );

    data_ram ram (
        .clk(clk),
        .addr(mem_addr),
        .write_en(mem_we),
        .write_data(mem_wdata),
        .read_data(mem_rdata)
    );

    regfile rf (
        .clk(clk),
        .write_en(reg_write_en),
        .write_addr(rd),
        .write_data(write_back),
        .read_addr_a(rd),
        .read_addr_b(rs),
        .read_data_a(rd_value),
        .read_data_b(rs_value),
        .r3_value(r3_value)
    );

    alu alu_unit (
        .a(rd_value),
        .b(use_imm ? imm : rs_value),
        .alu_op(alu_op),
        .result(alu_result),
        .zero(alu_zero),
        .carry(alu_carry)
    );

    always @(posedge clk) begin
        if (rst) begin
            pc <= 8'd0;
            ir <= 16'd0;
            state <= S_FETCH;
            c_flag <= 1'b0;
            z_flag <= 1'b0;
        end else if (clk_en) begin
            case (state)
                S_FETCH: begin
                    state <= S_CAPTURE;
                end
                S_CAPTURE: begin
                    ir <= rom_data;
                    pc <= pc + 8'd1;
                    state <= S_EXECUTE;
                end
                S_EXECUTE: begin
                    if (writes_flags) begin
                        c_flag <= alu_carry;
                        z_flag <= alu_zero;
                    end

                    state <= S_FETCH;

                    case (opcode)
                        OP_JMP: pc <= imm;
                        OP_JNZ: if (!z_flag) pc <= imm;
                        OP_JZ: if (z_flag) pc <= imm;
                        OP_LD: state <= S_LOAD_WB;
                        OP_HALT: state <= S_HALT;
                        default: begin end
                    endcase
                end
                S_LOAD_WB: begin
                    state <= S_FETCH;
                end
                S_HALT: begin
                    state <= S_HALT;
                end
                default: begin
                    state <= S_FETCH;
                end
            endcase
        end
    end

    assign halted = (state == S_HALT);
endmodule
