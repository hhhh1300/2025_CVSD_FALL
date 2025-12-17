module alu #( 
    parameter DATA_WIDTH = 32
) (
    input  [3:0]              i_op, /* ALUOp */
    input signed [DATA_WIDTH-1:0]   i_r1,
    input signed [DATA_WIDTH-1:0]   i_r2,
    input signed [DATA_WIDTH-1:0]   i_imm,
    output reg signed [DATA_WIDTH-1:0] o_result,
    output reg               o_valid /* Output invalid when overflow occurs in SUB, ADDI */
);

/* Saturation */
localparam signed MAX_VAL = (1 << (DATA_WIDTH - 1)) - 1;
localparam signed MIN_VAL = -(1 << (DATA_WIDTH - 1));

/* ALU instructions */
localparam ALU_SUB = 4'b0000;
localparam ALU_ADDI = 4'b0001;
localparam ALU_LW = 4'b0010;
localparam ALU_SW = 4'b0011;
localparam ALU_BEQ = 4'b0100;
localparam ALU_BLT = 4'b0101;
localparam ALU_JALR = 4'b0110;
localparam ALU_AUIPC = 4'b0111;
localparam ALU_SLT = 4'b1000;
localparam ALU_SRL = 4'b1001;
localparam ALU_EOF = 4'b1010;
localparam ALU_INVALID = 4'b1111;

reg signed [DATA_WIDTH:0] o_result_temp;

always @(*) begin
    case (i_op)
        ALU_SUB: o_result_temp = i_r1 - i_r2;
        ALU_ADDI: o_result_temp = i_r1 + i_imm;
        ALU_LW: o_result_temp = i_r1 + i_imm;
        ALU_SW: o_result_temp = i_r1 + i_imm;
        ALU_BEQ: o_result_temp = (i_r1 == i_r2) ? {i_imm[DATA_WIDTH-1], i_imm} : 33'sd4;
        ALU_BLT: o_result_temp = (i_r1 < i_r2) ? {i_imm[DATA_WIDTH-1], i_imm} : 33'sd4;
        ALU_JALR: o_result_temp = (i_r1 + i_imm) & ~1;
        ALU_AUIPC: o_result_temp = (i_imm << 12) + i_r1; /* i_r1 is PC here */
        ALU_SLT: o_result_temp = (i_r1 < i_r2) ? 1 : 0;
        ALU_SRL: o_result_temp = {1'b0, $unsigned(i_r1) >> i_r2};
        ALU_EOF: o_result_temp = 33'b0;
        default: o_result_temp = 33'b0;
    endcase
end

always @(*) begin
    case (i_op)
        ALU_SUB, ALU_ADDI: begin
            if (o_result_temp > MAX_VAL || o_result_temp < MIN_VAL) begin
                o_result = (o_result_temp > MAX_VAL) ? MAX_VAL : MIN_VAL;
                o_valid = 0;
            end else begin
                o_result = o_result_temp[DATA_WIDTH-1:0];
                o_valid = 1;
            end
        end
        ALU_LW, ALU_SW, ALU_BEQ, ALU_BLT, ALU_JALR, ALU_AUIPC, ALU_SLT, ALU_SRL, ALU_EOF: begin
            o_result = o_result_temp[DATA_WIDTH-1:0];
            o_valid = 1;
        end
        default: begin
            o_result = 32'b0;
            o_valid = 0;
        end
    endcase
end

endmodule