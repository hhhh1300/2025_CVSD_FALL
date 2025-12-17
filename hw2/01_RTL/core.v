// `include "../00_TB/define.v"

module core #( // DO NOT MODIFY INTERFACE!!!
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
) ( 
    input i_clk,
    input i_rst_n,

    // Testbench IOs
    output [2:0] o_status, 
    output       o_status_valid,

    // Memory IOs
    output [ADDR_WIDTH-1:0] o_addr,
    output [DATA_WIDTH-1:0] o_wdata,
    output                  o_we,
    input  [DATA_WIDTH-1:0] i_rdata
);

/* Memory Address Range */
localparam ADDR_START = 32'h0000_0000;
localparam ADDR_MID   = 32'h0000_0FFF;
localparam ADDR_END   = 32'h0000_1FFF; /* 2048 * 32 bits = 256 * 32 bytes = 8 KB */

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

/* FP ALU instructions */
localparam FP_ALU_FSUB = 4'b0000;
localparam FP_ALU_FMUL = 4'b0001;
localparam FP_ALU_FCVTWS = 4'b0010;
localparam FP_ALU_FLW = 4'b0011;
localparam FP_ALU_FSW = 4'b0100;
localparam FP_ALU_FCLASS = 4'b0101;
localparam FP_ALU_EOF = 4'b0110;
localparam FP_ALU_INVALID = 4'b1111;

localparam TYPE_INT_ALU = 1'b0;
localparam TYPE_FP_ALU  = 1'b1;

/* Instruction Fields Width */
localparam OPCODE_WIDTH = 7;
localparam FUNCT3_WIDTH = 3;
localparam FUNCT7_WIDTH = 7;
localparam RD_WIDTH = 5;
localparam RS1_WIDTH = 5;
localparam RS2_WIDTH = 5;
localparam IMM_I_WIDTH = 12;
localparam IMM_S_WIDTH = 12;
localparam IMM_B_WIDTH = 13;
localparam IMM_U_WIDTH = 20;

/* OPCODE */
localparam OPCODE_R_TYPE = 7'b0110011;
localparam OPCODE_I_TYPE = 7'b0010011;
localparam OPCODE_B_TYPE = 7'b1100011;
localparam OPCODE_S_TYPE = 7'b0100011;
localparam OPCODE_I_TYPE_LW = 7'b0000011;
localparam OPCODE_I_TYPE_JALR = 7'b1100111;
localparam OPCODE_U_TYPE_AUIPC = 7'b0010111;
localparam OPCODE_EOF = 7'b1110011;
localparam OPCODE_FP_R_TYPE = 7'b1010011;
localparam OPCODE_FP_I_TYPE = 7'b0000111;
localparam OPCODE_FP_S_TYPE = 7'b0100111;

/* State */
localparam S_IDLE = 3'b000;
localparam S_IF = 3'b001;
localparam S_ID = 3'b010;
localparam S_EXEC = 3'b011;
localparam S_MEMACCESS = 3'b100;
localparam S_WB = 3'b101;
localparam S_NEXT_PC = 3'b110;
localparam S_EOF = 3'b111;

reg [2:0] state, next_state;

reg [DATA_WIDTH-1:0] pc, next_pc;

reg [DATA_WIDTH-1:0] regfile [0:31];
reg [DATA_WIDTH-1:0] fp_regfile [0:31];

reg [DATA_WIDTH-1:0] i_data_r;


wire [DATA_WIDTH-1:0] alu_r1_w, alu_r2_w;
reg signed [DATA_WIDTH-1:0] alu_imm_w;
wire [DATA_WIDTH-1:0] alu_result_r;

wire [DATA_WIDTH-1:0] fp_alu_r1_w, fp_alu_r2_w;
reg signed [DATA_WIDTH-1:0] fp_alu_imm_w;
wire [DATA_WIDTH-1:0] fp_alu_result_r;

wire [DATA_WIDTH-1:0] result_r;
wire [DATA_WIDTH-1:0] write_result_r;

/* Control Signals Declaration */
reg [2:0] op_type; /* 0: R-type, 1: I-type, 2: S-type, 3: B-type, 4: U-type, 5: invalid, 6: eof */
reg alu_type; /* 0: integer ALU, 1: FP ALU */
reg [3:0]            alu_op_w;
wire alu_valid_r;
reg [3:0]             fp_alu_op_w;
wire fp_alu_valid_r;
wire result_valid_r;
reg [2:0] o_status_w;
wire pc_overflow, mem_overflow;

/* Instruction Fields */
reg [OPCODE_WIDTH-1:0] inst_opcode;
reg [FUNCT3_WIDTH-1:0] inst_funct3;
reg [FUNCT7_WIDTH-1:0] inst_funct7;
reg [RD_WIDTH-1:0]     inst_rd;
reg [RS1_WIDTH-1:0]    inst_rs1;
reg [RS2_WIDTH-1:0]    inst_rs2;
reg signed [IMM_I_WIDTH-1:0]  inst_imm_i;
reg signed [IMM_S_WIDTH-1:0]  inst_imm_s;
reg signed [IMM_B_WIDTH-1:0]  inst_imm_b;
reg signed [IMM_U_WIDTH-1:0]  inst_imm_u;

/* Combinational Block */

always @(*) begin
    /* TODO: change state trasition logic */
    case (state)
        S_IDLE: next_state = S_IF;
        S_IF: next_state = S_ID;
        S_ID: begin
            if (inst_opcode == OPCODE_EOF) begin
                next_state = S_EOF;
            end
            else begin
                next_state = S_EXEC;
            end
        end
        S_EXEC: next_state = S_MEMACCESS;
        S_MEMACCESS: next_state = S_WB;
        S_WB: next_state = S_NEXT_PC;
        S_NEXT_PC: next_state = S_IDLE;
        default: next_state = S_IDLE;
    endcase
end

always @(*) begin
    inst_opcode = 7'b0000000;
    inst_rd = 5'b00000;
    inst_funct3 = 3'b000;
    inst_rs1 = 5'b00000;
    inst_rs2 = 5'b00000;
    inst_funct7 = 7'b0000000;
    inst_imm_i = 12'b000000000000;
    inst_imm_s = 12'b000000000000;
    inst_imm_b = 13'b0000000000000;
    inst_imm_u = 20'b00000000000000000000;
    alu_op_w = ALU_INVALID; /* default invalid */
    fp_alu_op_w = FP_ALU_INVALID; /* default invalid */
    alu_type = TYPE_INT_ALU; /* default integer ALU */

    case (i_data_r[OPCODE_WIDTH-1:0])
        OPCODE_R_TYPE, OPCODE_FP_R_TYPE: begin
            /* R-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_rs2 = i_data_r[24:20];
            inst_funct7 = i_data_r[31:25];
            case (inst_funct7) 
                `FUNCT7_SUB: begin
                    alu_op_w = ALU_SUB;
                    alu_type = TYPE_INT_ALU;
                end
                `FUNCT7_SLT: begin /* Note: SLT and SRL share the same funct7 */
                    case (inst_funct3)
                        `FUNCT3_SLT: begin
                            alu_op_w = ALU_SLT;
                            alu_type = TYPE_INT_ALU;
                        end
                        `FUNCT3_SRL: begin
                            alu_op_w = ALU_SRL;
                            alu_type = TYPE_INT_ALU;
                        end
                        default: begin
                            alu_op_w = ALU_INVALID; /* invalid */
                        end
                    endcase
                end
                `FUNCT7_FSUB: begin
                    fp_alu_op_w = FP_ALU_FSUB;
                    alu_type = TYPE_FP_ALU;
                end
                `FUNCT7_FMUL: begin
                    fp_alu_op_w = FP_ALU_FMUL;
                    alu_type = TYPE_FP_ALU;
                end
                `FUNCT7_FCVTWS: begin
                    fp_alu_op_w = FP_ALU_FCVTWS;
                    alu_type = TYPE_FP_ALU;
                end
                `FUNCT7_FCLASS: begin
                    fp_alu_op_w = FP_ALU_FCLASS;
                    alu_type = TYPE_FP_ALU;
                end
                default: begin
                    alu_op_w = ALU_INVALID; /* invalid */
                end
            endcase
        end
        OPCODE_I_TYPE: begin
            /* I-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_imm_i = i_data_r[31:20];
            alu_op_w = ALU_ADDI;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_I_TYPE_LW: begin
            /* I-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_imm_i = i_data_r[31:20];
            alu_op_w = ALU_LW;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_I_TYPE_JALR: begin
            /* I-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_imm_i = i_data_r[31:20];
            alu_op_w = ALU_JALR;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_FP_I_TYPE: begin
            /* I-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_imm_i = i_data_r[31:20];
            fp_alu_op_w = FP_ALU_FLW;
            alu_type = TYPE_FP_ALU;
        end
        OPCODE_S_TYPE: begin
            /* S-type */
            inst_opcode = i_data_r[6:0];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_rs2 = i_data_r[24:20];
            inst_imm_s = {i_data_r[31:25], i_data_r[11:7]};
            alu_op_w = ALU_SW;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_FP_S_TYPE: begin
            /* S-type */
            inst_opcode = i_data_r[6:0];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_rs2 = i_data_r[24:20];
            inst_imm_s = {i_data_r[31:25], i_data_r[11:7]};
            fp_alu_op_w = FP_ALU_FSW;
            alu_type = TYPE_FP_ALU;
        end
        OPCODE_B_TYPE: begin
            /* B-type */
            inst_opcode = i_data_r[6:0];
            inst_funct3 = i_data_r[14:12];
            inst_rs1 = i_data_r[19:15];
            inst_rs2 = i_data_r[24:20];
            inst_imm_b = {i_data_r[31], i_data_r[7], i_data_r[30:25], i_data_r[11:8], 1'b0};
            alu_op_w = (inst_funct3 == `FUNCT3_BEQ) ? ALU_BEQ : ALU_BLT;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_U_TYPE_AUIPC: begin
            /* U-type */
            inst_opcode = i_data_r[6:0];
            inst_rd = i_data_r[11:7];
            inst_imm_u = i_data_r[31:12];
            alu_op_w = ALU_AUIPC;
            alu_type = TYPE_INT_ALU;
        end
        OPCODE_EOF: begin
            /* EOF-type */
            inst_opcode = i_data_r[6:0];
            alu_op_w = ALU_EOF;
            fp_alu_op_w = FP_ALU_EOF;
            alu_type = TYPE_INT_ALU; /* or TYPE_FP_ALU, doesn't matter */
        end
        default: begin
        end
    endcase
end

assign alu_r2_w = regfile[inst_rs2];
assign alu_r1_w = (alu_op_w == ALU_AUIPC) ? pc : regfile[inst_rs1];
assign fp_alu_r2_w = fp_regfile[inst_rs2];
assign fp_alu_r1_w = (fp_alu_op_w == FP_ALU_FLW || fp_alu_op_w == FP_ALU_FSW) ? regfile[inst_rs1] : fp_regfile[inst_rs1];

/* immediate generation */
always @(*) begin
    case (alu_op_w)
        ALU_BEQ, ALU_BLT: alu_imm_w = {{19{inst_imm_b[12]}}, inst_imm_b}; /* B-type */
        ALU_SW: alu_imm_w = {{20{inst_imm_s[11]}}, inst_imm_s}; /* S-type */
        ALU_ADDI, ALU_LW, ALU_JALR: alu_imm_w = {{20{inst_imm_i[11]}}, inst_imm_i}; /* I-type */
        ALU_AUIPC: alu_imm_w = {{12{inst_imm_u[19]}}, inst_imm_u}; /* U-type */
        default: alu_imm_w = 32'b0;
    endcase
end

always @(*) begin
    case (fp_alu_op_w)
        FP_ALU_FLW: fp_alu_imm_w = {{20{inst_imm_i[11]}}, inst_imm_i}; /* I-type */
        FP_ALU_FSW: fp_alu_imm_w = {{20{inst_imm_s[11]}}, inst_imm_s}; /* S-type */
        default: fp_alu_imm_w = 32'b0;
    endcase
end

/* ALU, FP_ALU */

alu u_alu (
    .i_op(alu_op_w),
    .i_r1(alu_r1_w),
    .i_r2(alu_r2_w),
    .i_imm(alu_imm_w),
    .o_result(alu_result_r),
    .o_valid(alu_valid_r)
);

fp_alu u_fp_alu (
    .i_op(fp_alu_op_w),
    .i_r1(fp_alu_r1_w),
    .i_r2(fp_alu_r2_w),
    .i_imm(fp_alu_imm_w),
    .o_result(fp_alu_result_r),
    .o_valid(fp_alu_valid_r)
);
        
assign result_r = (alu_type == TYPE_INT_ALU) ? alu_result_r : fp_alu_result_r;
assign result_valid_r = (alu_type == TYPE_INT_ALU) ? alu_valid_r : fp_alu_valid_r;
assign write_result_r = (alu_type == TYPE_INT_ALU) ? alu_r2_w : fp_alu_r2_w;

/* Write Back To Register File */
integer i;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        for (i = 0; i < 32; i = i + 1) begin
            regfile[i] <= 0;
            fp_regfile[i] <= 0;
        end
    end
    else begin
        if (state == S_WB) begin
            if (alu_type == TYPE_INT_ALU) begin
                if ((inst_opcode == OPCODE_R_TYPE || alu_op_w == ALU_ADDI || inst_opcode == OPCODE_U_TYPE_AUIPC)) begin
                    regfile[inst_rd] <= result_r;
                end
                else if (inst_opcode == OPCODE_I_TYPE_LW) begin
                    regfile[inst_rd] <= i_rdata;
                end
                else if (inst_opcode == OPCODE_I_TYPE_JALR) begin
                    regfile[inst_rd] <= pc + 4;
                end
            end
            else if (alu_type == TYPE_FP_ALU) begin
                if (inst_opcode == OPCODE_FP_R_TYPE || inst_opcode == OPCODE_FP_I_TYPE) begin
                    if (fp_alu_op_w == FP_ALU_FCVTWS || fp_alu_op_w == FP_ALU_FCLASS) begin
                        regfile[inst_rd] <= $signed(result_r); /* write to integer regfile */
                    end 
                    else if (fp_alu_op_w == FP_ALU_FLW) begin
                        fp_regfile[inst_rd] <= i_rdata; /* load word to fp regfile */
                    end
                    else begin
                        fp_regfile[inst_rd] <= result_r;
                    end
                end
            end
        end
    end
end

always @(*) begin
    if (alu_op_w == ALU_BEQ || alu_op_w == ALU_BLT) begin
        next_pc = pc + result_r;
    end
    else if (alu_op_w == ALU_JALR) begin
        next_pc = result_r;
    end else begin
        next_pc = pc + 4;
    end
end
assign pc_overflow = (next_pc < ADDR_START || next_pc > ADDR_MID);
assign mem_overflow = (result_r <= ADDR_MID || result_r > ADDR_END);

// assign o_addr = (alu_type == TYPE_INT_ALU && (alu_op_w == ALU_LW || alu_op_w == ALU_SW)) ? alu_result_r : (alu_type == TYPE_FP_ALU && (fp_alu_op_w == FP_ALU_FLW || fp_alu_op_w == FP_ALU_FSW)) ? fp_alu_result_r : pc;
assign o_addr = (state == S_MEMACCESS) ? result_r : pc;
assign o_wdata = (state == S_MEMACCESS) ? write_result_r : 32'b0;
assign o_we = (state == S_MEMACCESS) && (alu_op_w == ALU_SW || fp_alu_op_w == FP_ALU_FSW) && !mem_overflow;

assign o_status_valid = (state == S_WB || state == S_EOF);
assign o_status = o_status_w;
always @(*) begin
    o_status_w = `INVALID_TYPE; /* default invalid */
    if (inst_opcode == OPCODE_EOF && state == S_EOF) begin
        o_status_w = `EOF_TYPE;
    end 
    else if (state == S_WB) begin
        if (!result_valid_r) begin
            o_status_w = `INVALID_TYPE;
        end else if (pc_overflow || ((inst_opcode == OPCODE_S_TYPE || inst_opcode == OPCODE_FP_S_TYPE || inst_opcode == OPCODE_I_TYPE_LW || inst_opcode == OPCODE_FP_I_TYPE) && mem_overflow))  begin
            o_status_w = `INVALID_TYPE;
        end
        else begin
            case (inst_opcode)
                OPCODE_R_TYPE, OPCODE_FP_R_TYPE: o_status_w = `R_TYPE;
                OPCODE_I_TYPE, OPCODE_I_TYPE_LW, OPCODE_I_TYPE_JALR, OPCODE_FP_I_TYPE: o_status_w = `I_TYPE;
                OPCODE_S_TYPE, OPCODE_FP_S_TYPE: o_status_w = `S_TYPE;
                OPCODE_B_TYPE: o_status_w = `B_TYPE;
                OPCODE_U_TYPE_AUIPC: o_status_w = `U_TYPE;
                default: o_status_w = `INVALID_TYPE;
            endcase
        end
    end
end



/* Sequential Block */

always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        state <= S_IDLE;
    end
    else begin
        state <= next_state;
    end
end

always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        pc <= 0;
    end
    else begin
        if (state == S_NEXT_PC)
            pc <= next_pc;
    end
end

always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        i_data_r <= 0;
    end
    else begin
        if (state == S_IF) begin
            i_data_r <= i_rdata;
        end
    end
end

/* for debug */
reg [10:0] inst_count;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        inst_count <= 0;
    end
    else begin
        if (state == S_NEXT_PC) begin
            inst_count <= inst_count + 1;
        end
    end
end

endmodule