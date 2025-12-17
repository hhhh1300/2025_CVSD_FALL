module fp_alu #( 
    parameter DATA_WIDTH = 32
) (
    input  [3:0]              i_op,
    input  [DATA_WIDTH-1:0]   i_r1,
    input  [DATA_WIDTH-1:0]   i_r2,
    input signed [DATA_WIDTH-1:0]   i_imm,
    output reg signed [DATA_WIDTH-1:0] o_result,
    output reg               o_valid /* Output invalid when exception occurs in FP operations */
);

/* IEEE 754 single precision : 1 bit sign, 8 bits exponent, 23 bits fraction
 * Round to Nearest Even
 * Exception:
 * Infinite, NaN happened at floating-point arithmetic instructions (FSUB, FMUL, FCVT.W.S)
 * Overflow and Underflow happened at floating-point to integer conversion instruction (FCVT.W.S)
 *
 * 0 < e < 255 : (-1)sx2e-127x1.m(normal numbers)
 * e= 0; m != 0 (at least one bit in f is nonzero) : (-1)sx2-126x0.m(subnormal numbers)
 * e= 0; m = 0 (all bits in f are zero) : (-1)sx0.0 (signed zero)
 * s= 0; e = 255; m= 0 (all bits in f are zero) : +INF (positive infinity)
 * s= 1; e = 255; m= 0 (all bits in f are zero) : -INF (negative infinity)
 * e= 255; m != 0 (at least one bit in f is nonzero) : NaN(Not-a-Number)
 */
localparam EXP_WIDTH = 8;
localparam FRACTION_WIDTH = 23;

/* FP ALU instructions */
localparam FP_ALU_FSUB = 4'b0000;
localparam FP_ALU_FMUL = 4'b0001;
localparam FP_ALU_FCVTWS = 4'b0010;
localparam FP_ALU_FLW = 4'b0011;
localparam FP_ALU_FSW = 4'b0100;
localparam FP_ALU_FCLASS = 4'b0101;
localparam FP_ALU_EOF = 4'b0110;
localparam FP_ALU_INVALID = 4'b1111;

reg input_invalid;

always @(*) begin
    /* if input is NaN or Inf */
    if ((&i_r1[DATA_WIDTH-2 -: EXP_WIDTH]) || (&i_r2[DATA_WIDTH-2 -: EXP_WIDTH])) begin
        input_invalid = 1;
    end else begin
        input_invalid = 0;
    end
end

/* FPU - FSUB */
reg [DATA_WIDTH-1:0] o_result_fsub;
reg o_valid_fsub, o_valid_fsub_special;
reg [DATA_WIDTH-1:0] i_r2_fsub;
reg signed [FRACTION_WIDTH*2+1:0] mantissa1, mantissa2, mantissa_cal, mantissa_cal_shifted, mantissa_rounded, mantissa_rounded_norm; /* sign bit , hidden bit + fraction bits (46 bits) */ 
reg signed [FRACTION_WIDTH*2+1:0] mantissa1_shifted, mantissa2_shifted; /* for alignment */
reg [EXP_WIDTH-1:0] exponent1, exponent2, exponent_cal, exponent_res; /* 8 bits */
reg sign1, sign2; /* 1 bit */

// reg padding;
wire [7:0] clz_out; /* Count Leading Zeros output */
// wire [7:0] fsub_norm_shift_num;

wire hidden_bit1, hidden_bit2; /* 1 if normal number, 0 if subnormal number or zero */

assign hidden_bit1 = |i_r1[DATA_WIDTH-2 -: EXP_WIDTH]; /* 1 if normal number, 0 if subnormal number or zero */
assign hidden_bit2 = |i_r2[DATA_WIDTH-2 -: EXP_WIDTH]; /* 1 if normal number, 0 if subnormal number or zero */

CLZ u_clz (
    .i_data(mantissa_cal),
    .o_count(clz_out)
);
// assign fsub_norm_shift_num = mantissa_cal[FRACTION_WIDTH*2+1] ? 8'd0 : clz_out;

always @(*) begin
    /* flip the sign of i_r2 for FSUB */
    i_r2_fsub = {~i_r2[DATA_WIDTH-1], i_r2[DATA_WIDTH-2:0]};

    /* Swapping and Extending */
    /* Ignore sign bit */
    if (i_r1[DATA_WIDTH-2 : 0] < i_r2_fsub[DATA_WIDTH-2 : 0]) begin
        mantissa1 = {1'b0, hidden_bit2, i_r2_fsub[FRACTION_WIDTH-1:0], 23'b0};
        exponent1 = i_r2_fsub[DATA_WIDTH-2 -: EXP_WIDTH];
        sign1 = i_r2_fsub[DATA_WIDTH-1];
        mantissa2 = {1'b0, hidden_bit1, i_r1[FRACTION_WIDTH-1:0], 23'b0};
        exponent2 = i_r1[DATA_WIDTH-2 -: EXP_WIDTH];
        sign2 = i_r1[DATA_WIDTH-1];
    end else begin
        mantissa1 = {1'b0, hidden_bit1, i_r1[FRACTION_WIDTH-1:0], 23'b0};
        exponent1 = i_r1[DATA_WIDTH-2 -: EXP_WIDTH];
        sign1 = i_r1[DATA_WIDTH-1];
        mantissa2 = {1'b0, hidden_bit2, i_r2_fsub[FRACTION_WIDTH-1:0], 23'b0};
        exponent2 = i_r2_fsub[DATA_WIDTH-2 -: EXP_WIDTH];
        sign2 = i_r2_fsub[DATA_WIDTH-1];
    end

    /* Alignment */
    mantissa1_shifted = mantissa1;
    if (mantissa2[FRACTION_WIDTH*2] == 1'b1) begin /* Normal number */
        mantissa2_shifted = mantissa2 >> (exponent1 - exponent2);
    end else if (mantissa1[FRACTION_WIDTH*2] == 1'b1) begin /* Normal number */
        mantissa2_shifted = mantissa2 >> (exponent1 - 1);
    end else begin /* Both subnormal numbers or zero */
        mantissa2_shifted = mantissa2;
    end

    /* -(A+B), (A+B), -(A-B), (A-B) */
    mantissa_cal = (sign1 == sign2) ? (mantissa1_shifted + mantissa2_shifted) : (mantissa1_shifted - mantissa2_shifted);
    // {padding, mantissa_cal} = (sign1 == sign2) ? (mantissa1_shifted + mantissa2_shifted) : (mantissa1_shifted - mantissa2_shifted);
    if (sign1 == sign2) begin
        if (exponent1 == 8'b11111110 && mantissa1 == {1'b0, 1'b1, {23{1'b1}}, 23'b0} && mantissa2 > 46'b0) begin
            /* Maximum value plus a small number */
            o_valid_fsub_special = 0;
        end else begin
            o_valid_fsub_special = 1;
        end
    end else begin
        /* Minimum value minus a small number */
        if (exponent1 == 8'b00000001 && mantissa1 == {1'b0, 1'b1, 23'b0, 23'b0} && mantissa2 > 46'b0) begin
            o_valid_fsub_special = 0;
        end else begin
            o_valid_fsub_special = 1;
        end
    end

    if (!(|exponent1)) begin
        /* i_r1 is zero or subnormal number */
        // mantissa_cal_shifted = (mantissa_cal[FRACTION_WIDTH*2]) ? (mantissa_cal >> 1) : mantissa_cal; /* Normalize if hidden bit becomes 1 */
        mantissa_cal_shifted = mantissa_cal;
        exponent_cal = (mantissa_cal[FRACTION_WIDTH*2]) ? 8'd1 : 8'd0; /* Set exponent to 1 if normalized, else 0 */
    end else if (mantissa_cal[FRACTION_WIDTH*2+1]) begin /* mantissa overflow */
        mantissa_cal_shifted = mantissa_cal >> 1;
        exponent_cal = exponent1 + 1;
    end else if (exponent1 > clz_out) begin
        /* Normalized result */
        mantissa_cal_shifted = mantissa_cal << clz_out;
        exponent_cal = exponent1 - clz_out;
    end else begin
        /* Subnormal result or zero */
        mantissa_cal_shifted = mantissa_cal << (exponent1 - 1);
        exponent_cal = 8'd0;
    end

    /* Rounding to Nearest Even */
    if (mantissa_cal_shifted[FRACTION_WIDTH-1] && (|mantissa_cal_shifted[FRACTION_WIDTH-2:0])) begin
        /* round bit is 1 and sticky bit is 1 */
        mantissa_rounded = mantissa_cal_shifted + (1 << (FRACTION_WIDTH-1));
    end else if (mantissa_cal_shifted[FRACTION_WIDTH -: 2] == 2'b11) begin
        /* guard bit is 1, round bit is 1, sticky bit is 0 */
        mantissa_rounded = mantissa_cal_shifted + (1 << (FRACTION_WIDTH-1));
    end else begin
        mantissa_rounded = mantissa_cal_shifted;
    end

    /* Decide Rounded Exponent */
    exponent_res = (|exponent1) ? (exponent_cal + mantissa_rounded[FRACTION_WIDTH*2+1]) : exponent_cal; 
    mantissa_rounded_norm = (mantissa_rounded[FRACTION_WIDTH*2+1]) ? (mantissa_rounded >> 1) : mantissa_rounded; /* Normalize */

    /* Final Result */
    if (exponent_res == 8'b11111111) begin
        /* Overflow to Infinite */
        o_result_fsub = {sign1, 8'b11111111, 23'b0};
        o_valid_fsub = 0;
    end else if (exponent_res == 8'b0) begin
        /* Underflow dosen't include zero */
        if (|mantissa_rounded[FRACTION_WIDTH +: FRACTION_WIDTH]) begin
            /* Subnormal number */
            o_result_fsub = {sign1, 8'b0, mantissa_rounded[FRACTION_WIDTH +: FRACTION_WIDTH]};
            o_valid_fsub = 0;
        end else begin
            /* Zero */
            o_result_fsub = {1'b0, 8'b0, 23'b0};
            o_valid_fsub = 1;
        end
    end else begin
        o_result_fsub = {sign1, exponent_res, mantissa_rounded_norm[FRACTION_WIDTH +: FRACTION_WIDTH]};
        o_valid_fsub = 1;
    end
end

/* FPU - FMUL */
wire fmul_result_sign;
wire signed [EXP_WIDTH:0] fmul_exp1, fmul_exp2; /* 8 bits + 1 bit for overflow */
reg signed [EXP_WIDTH+2:0] fmul_effective_exp, fmul_result_exp_shifted;
wire signed [EXP_WIDTH+2:0] fmul_result_exp, fmul_result_exp_norm, fmul_result_exp_norm_round, fmul_result_exp_norm_biased; /* 8 bits + 1 bit for overflow + 1 bit for sign */
wire signed [EXP_WIDTH+2:0] fmul_result_exp_shifted_num; /* for subnormal number */
wire [FRACTION_WIDTH*2+1:0] fmul_result_mantissa, fmul_result_mantissa_norm, fmul_result_mantissa_rounded_subnorm; /* hidden bit + fraction bits (48 bits) */
reg [FRACTION_WIDTH*2+1:0] fmul_result_mantissa_shifted, fmul_result_mantissa_rounded, fmul_result_mantissa_rounded_norm; /* for rounding */
wire [FRACTION_WIDTH:0] fmul_mantissa1_ext, fmul_mantissa2_ext; /* hidden bit + fraction bits (24 bits) */
reg [DATA_WIDTH-1:0] o_result_fmul;
reg o_valid_fmul;

wire [7:0] clz_out2;
CLZ u_clz2 (
    .i_data(fmul_result_mantissa),
    .o_count(clz_out2)
);

assign fmul_result_sign = i_r1[DATA_WIDTH-1] ^ i_r2[DATA_WIDTH-1];
assign fmul_exp1 = {1'b0, i_r1[DATA_WIDTH-2 -: EXP_WIDTH]};
assign fmul_exp2 = {1'b0, i_r2[DATA_WIDTH-2 -: EXP_WIDTH]};
// assign fmul_result_exp = (i_r1[DATA_WIDTH-2 -: EXP_WIDTH] + i_r2[DATA_WIDTH-2 -: EXP_WIDTH]) - 127; /* Bias = 127 */
always @(*) begin
    if (hidden_bit1 && hidden_bit2) begin
        fmul_effective_exp = (fmul_exp1 + fmul_exp2) - 254; /* Bias = 127 */
    end else if (hidden_bit1 && !hidden_bit2) begin
        fmul_effective_exp = (fmul_exp1 - 127 + -126);
    end else if (!hidden_bit1 && hidden_bit2) begin
        fmul_effective_exp = (fmul_exp2 - 127 + -126);
    end else begin
        fmul_effective_exp = -126 + -126; /* Both subnormal numbers or zero */
    end
end
assign fmul_result_exp = fmul_effective_exp; /* 8 bits + 1 bit for overflow + 1 bit for sign */

assign fmul_mantissa1_ext = {hidden_bit1, i_r1[FRACTION_WIDTH-1:0]};
assign fmul_mantissa2_ext = {hidden_bit2, i_r2[FRACTION_WIDTH-1:0]};
assign fmul_result_mantissa = fmul_mantissa1_ext * fmul_mantissa2_ext; /* 24 bits * 24 bits = 48 bits */
assign fmul_result_mantissa_norm = fmul_result_mantissa_shifted[FRACTION_WIDTH*2+1] ? (fmul_result_mantissa_shifted >> 1) : fmul_result_mantissa_shifted; /* Normalize */
assign fmul_result_exp_norm = fmul_result_mantissa_shifted[FRACTION_WIDTH*2+1] ? (fmul_result_exp_shifted + 1) : fmul_result_exp_shifted; /* Adjust exponent if normalized */
assign fmul_result_exp_norm_round = fmul_result_exp_norm + fmul_result_mantissa_rounded[FRACTION_WIDTH*2+1]; /* Adjust exponent if mantissa overflows after rounding */
assign fmul_result_exp_norm_biased = fmul_result_exp_norm_round + 127; /* Add bias */
assign fmul_result_exp_shifted_num = fmul_result_exp_norm_biased - 126; /* Add bias for subnormal number */
assign fmul_result_mantissa_rounded_subnorm = (fmul_result_exp_shifted_num > 0) ? fmul_result_mantissa_rounded >> fmul_result_exp_shifted_num : fmul_result_mantissa_rounded; /* Shift mantissa for subnormal number */

always @(*) begin
    if (!hidden_bit1 || !hidden_bit2) begin
        fmul_result_mantissa_shifted = fmul_result_mantissa << clz_out2;
        fmul_result_exp_shifted = fmul_result_exp - clz_out2;
    end else begin
        fmul_result_mantissa_shifted = fmul_result_mantissa;
        fmul_result_exp_shifted = fmul_result_exp;
    end
end

always @(*) begin
    if (fmul_result_mantissa_norm[FRACTION_WIDTH-1] && (|fmul_result_mantissa_norm[FRACTION_WIDTH-2:0])) begin
        /* round bit is 1 and sticky bit is 1 */
        fmul_result_mantissa_rounded = fmul_result_mantissa_norm + (1 << (FRACTION_WIDTH-1));
    end else if (fmul_result_mantissa_norm[FRACTION_WIDTH -: 2] == 2'b11) begin
        /* guard bit is 1, round bit is 1, sticky bit is 0 */
        fmul_result_mantissa_rounded = fmul_result_mantissa_norm + (1 << (FRACTION_WIDTH-1));
    end else begin
        fmul_result_mantissa_rounded = fmul_result_mantissa_norm;
    end
end

always @(*) begin
    if (fmul_result_mantissa_rounded[FRACTION_WIDTH*2+1]) begin
        fmul_result_mantissa_rounded_norm = fmul_result_mantissa_rounded >> 1;
    end else begin
        fmul_result_mantissa_rounded_norm = fmul_result_mantissa_rounded;
    end
end

/* 2^fmul_result_exp_norm_round * 1.m */
always @(*) begin
    if (i_r1[30:0] == 31'b0 || i_r2[30:0] == 31'b0) begin
        /* If either input is zero, the result is zero */
        o_result_fmul = {1'b0, 8'b0, 23'b0};
        o_valid_fmul = 1;
    end else if (fmul_result_exp_norm_round > 10'sb0001111111) begin
        /* Overflow to Infinite */
        o_result_fmul = {fmul_result_sign, 8'b11111111, 23'b0};
        o_valid_fmul = 0;
    end else if (fmul_result_exp_norm_round < 10'sb1110000010) begin /* < -126 */
        /* Adjust mantissa to 0.m */
        if (|fmul_result_mantissa_rounded_subnorm[FRACTION_WIDTH +: FRACTION_WIDTH]) begin
            /* Subnormal number */
            o_result_fmul = {fmul_result_sign, 8'b0, fmul_result_mantissa_rounded_subnorm[FRACTION_WIDTH +: FRACTION_WIDTH]};
            o_valid_fmul = 0;
        end else begin
            /* Zero */
            o_result_fmul = {1'b0, 8'b0, 23'b0};
            o_valid_fmul = 1;
        end
    end else begin
        o_result_fmul = {fmul_result_sign, fmul_result_exp_norm_biased[EXP_WIDTH-1:0], fmul_result_mantissa_rounded_norm[FRACTION_WIDTH +: FRACTION_WIDTH]};
        o_valid_fmul = 1;
    end
end

/* FPU - FCVT.W.S */
wire fcvtws_result_sign;
wire [DATA_WIDTH-1:0] fcvtws_mantissa;
reg [DATA_WIDTH-1:0] fcvtws_mantissa_round;
wire [4:0] lsb_pos;
wire [DATA_WIDTH-1:0] bit_mask;
wire signed [7:0] fcvtws_effective_exp;
wire signed [7:0] fcvtws_effective_exp_after_round;
reg [DATA_WIDTH-1:0] fcvtws_result_int;

reg signed [DATA_WIDTH-1:0] o_result_fcvtws;
reg o_valid_fcvtws;

assign fcvtws_result_sign = i_r1[DATA_WIDTH-1];
assign fcvtws_mantissa = {8'b0, hidden_bit1, i_r1[FRACTION_WIDTH-1:0]};
assign fcvtws_effective_exp = (hidden_bit1) ? ($signed(i_r1[DATA_WIDTH-2 -: EXP_WIDTH]) - 127) : (-126);
assign lsb_pos = (fcvtws_effective_exp < 9'sd23) ? (FRACTION_WIDTH - fcvtws_effective_exp) : fcvtws_effective_exp - FRACTION_WIDTH; /* Position of round bit in mantissa */
assign bit_mask = (1 << (lsb_pos-1)) - 1; /* Mask for sticky bit */

always @(*) begin
    if (fcvtws_effective_exp >= 9'sd31) begin
        /* Overflow */
        fcvtws_mantissa_round = fcvtws_mantissa; /* No need to round */
    end else if (fcvtws_mantissa[lsb_pos-1] && (|(fcvtws_mantissa & bit_mask))) begin
        /* round bit is 1 and sticky bit is 1 */
        fcvtws_mantissa_round = fcvtws_mantissa + (1 << (lsb_pos-1));
    end else if (fcvtws_mantissa[lsb_pos -: 2] == 2'b11) begin
        /* guard bit is 1, round bit is 1, sticky bit is 0 */
        fcvtws_mantissa_round = fcvtws_mantissa + (1 << (lsb_pos-1));
    end else begin
        fcvtws_mantissa_round = fcvtws_mantissa;
    end
end

assign fcvtws_effective_exp_after_round = (fcvtws_mantissa_round[FRACTION_WIDTH+1]) ? (fcvtws_effective_exp + 1) : fcvtws_effective_exp; /* Adjust exponent if mantissa overflows */

always @(*) begin
    if (fcvtws_effective_exp >= 8'sd23) begin
        /* No fractional part */
        fcvtws_result_int = (fcvtws_mantissa << (fcvtws_effective_exp - FRACTION_WIDTH));
    end else begin
        /* Has fractional part, need rounding first */
        fcvtws_result_int = fcvtws_mantissa_round >> (FRACTION_WIDTH - fcvtws_effective_exp);
    end
end

always @(*) begin
    if (fcvtws_effective_exp_after_round < 8'sd0) begin
        /* Absolute value < 1 */
        o_result_fcvtws = 32'b0;
        o_valid_fcvtws = 1;
    end else if (fcvtws_effective_exp_after_round > 8'sd31) begin
        /* Overflow */
        o_result_fcvtws = (fcvtws_result_sign) ? 32'h80000000 : 32'h7FFFFFFF; /* INT_MIN or INT_MAX */
        o_valid_fcvtws = 0;
    end else begin
        /* Normal conversion */
        if (fcvtws_result_sign) begin
            o_result_fcvtws = ~fcvtws_result_int + 1; /* Two's complement for negative */
        end else begin
            o_result_fcvtws = fcvtws_result_int;
        end
        o_valid_fcvtws = 1;
    end
end 


/* FPU - FCLASS */
/*  rd bit |  meaning
 *  0      |  negative infinity
 *  1      |  negative normal number
 *  2      |  negative subnormal number
 *  3      |  negative zero
 *  4      |  positive zero
 *  5      |  positive subnormal number
 *  6      |  positive normal number
 *  7      |  positive infinity
 *  8      |  signaling NaN
 *  9      |  quiet NaN
 */
localparam [3:0] FCLASS_NEG_INF = 4'd0;
localparam [3:0] FCLASS_NEG_NORM = 4'd1;
localparam [3:0] FCLASS_NEG_SUBNORM = 4'd2;
localparam [3:0] FCLASS_NEG_ZERO = 4'd3;
localparam [3:0] FCLASS_POS_ZERO = 4'd4;
localparam [3:0] FCLASS_POS_SUBNORM = 4'd5;
localparam [3:0] FCLASS_POS_NORM = 4'd6;
localparam [3:0] FCLASS_POS_INF = 4'd7;
localparam [3:0] FCLASS_SIG_NAN = 4'd8;
localparam [3:0] FCLASS_QUI_NAN = 4'd9;

wire [EXP_WIDTH-1:0] fclass_exp_part;
wire [FRACTION_WIDTH-1:0] fclass_mantissa_part;
wire fclass_sign_part;
reg [DATA_WIDTH-1:0] o_result_fclass;
reg o_valid_fclass;

assign fclass_exp_part = i_r1[DATA_WIDTH-2 -: EXP_WIDTH];
assign fclass_mantissa_part = i_r1[FRACTION_WIDTH-1:0];
assign fclass_sign_part = i_r1[DATA_WIDTH-1];

always @(*) begin
if ((&fclass_exp_part) && !(|fclass_mantissa_part)) begin
    if (fclass_sign_part) 
        o_result_fclass = 1 << FCLASS_NEG_INF; 
    else 
        o_result_fclass = 1 << FCLASS_POS_INF;
end else if ((&fclass_exp_part) && (|fclass_mantissa_part)) begin
    if (fclass_mantissa_part[FRACTION_WIDTH-1])
        o_result_fclass = 1 << FCLASS_QUI_NAN; 
    else 
        o_result_fclass = 1 << FCLASS_SIG_NAN;
end else if (!(|fclass_exp_part) && !(|fclass_mantissa_part)) begin
    if (fclass_sign_part)
        o_result_fclass = 1 << FCLASS_NEG_ZERO; 
    else 
        o_result_fclass = 1 << FCLASS_POS_ZERO;
end else if (!(|fclass_exp_part) && (|fclass_mantissa_part)) begin
    if (fclass_sign_part)
        o_result_fclass = 1 << FCLASS_NEG_SUBNORM; 
    else 
        o_result_fclass = 1 << FCLASS_POS_SUBNORM;
end else begin
    if (fclass_sign_part)
        o_result_fclass = 1 << FCLASS_NEG_NORM;
    else 
        o_result_fclass = 1 << FCLASS_POS_NORM;
end
    o_valid_fclass = 1;
end

/* Output MUX */
always @(*) begin
    case (i_op)
        FP_ALU_FSUB: begin
            o_result = o_result_fsub;
            o_valid = o_valid_fsub && !input_invalid && o_valid_fsub_special;
        end
        FP_ALU_FMUL: begin
            o_result = o_result_fmul;
            o_valid = o_valid_fmul && !input_invalid;
        end
        FP_ALU_FCVTWS: begin
            o_result = o_result_fcvtws;
            o_valid = o_valid_fcvtws && !input_invalid;
        end
        FP_ALU_FLW: begin
            o_result = i_r1 + i_imm; /* Load from memory */
            o_valid = 1;
        end
        FP_ALU_FSW: begin
            o_result = i_r1 + i_imm; /* Store to memory */
            o_valid = 1;
        end
        FP_ALU_FCLASS: begin
            o_result = {28'b0, o_result_fclass};
            o_valid = o_valid_fclass;
        end
        FP_ALU_EOF: begin
            o_result = 32'b0;
            o_valid = 1;
        end
        default: begin
            o_result = 32'b0;
            o_valid = 1;
        end
    endcase
end

endmodule

module CLZ #( 
    parameter DATA_WIDTH = 48
) (
    input  [DATA_WIDTH-1:0]   i_data,
    output reg [7:0]          o_count
);
always @(*) begin
    casez (i_data)
        48'b?1??????????????????????????????????????????????: o_count = 8'd0;
        48'b?01?????????????????????????????????????????????: o_count = 8'd1;
        48'b?001????????????????????????????????????????????: o_count = 8'd2;
        48'b?0001???????????????????????????????????????????: o_count = 8'd3;
        48'b?00001??????????????????????????????????????????: o_count = 8'd4;
        48'b?000001?????????????????????????????????????????: o_count = 8'd5;
        48'b?0000001????????????????????????????????????????: o_count = 8'd6;
        48'b?00000001???????????????????????????????????????: o_count = 8'd7;
        48'b?000000001??????????????????????????????????????: o_count = 8'd8;
        48'b?0000000001?????????????????????????????????????: o_count = 8'd9;
        48'b?00000000001????????????????????????????????????: o_count = 8'd10;
        48'b?000000000001???????????????????????????????????: o_count = 8'd11;
        48'b?0000000000001??????????????????????????????????: o_count = 8'd12;
        48'b?00000000000001?????????????????????????????????: o_count = 8'd13;
        48'b?000000000000001????????????????????????????????: o_count = 8'd14;
        48'b?0000000000000001???????????????????????????????: o_count = 8'd15;
        48'b?00000000000000001??????????????????????????????: o_count = 8'd16;
        48'b?000000000000000001?????????????????????????????: o_count = 8'd17;
        48'b?0000000000000000001????????????????????????????: o_count = 8'd18;
        48'b?00000000000000000001???????????????????????????: o_count = 8'd19;
        48'b?000000000000000000001??????????????????????????: o_count = 8'd20;
        48'b?0000000000000000000001?????????????????????????: o_count = 8'd21;
        48'b?00000000000000000000001????????????????????????: o_count = 8'd22;
        48'b?000000000000000000000001???????????????????????: o_count = 8'd23;
        48'b?0000000000000000000000001??????????????????????: o_count = 8'd24;
        48'b?00000000000000000000000001?????????????????????: o_count = 8'd25;
        48'b?000000000000000000000000001????????????????????: o_count = 8'd26;
        48'b?0000000000000000000000000001???????????????????: o_count = 8'd27;
        48'b?00000000000000000000000000001??????????????????: o_count = 8'd28;
        48'b?000000000000000000000000000001?????????????????: o_count = 8'd29;
        48'b?0000000000000000000000000000001????????????????: o_count = 8'd30;
        48'b?00000000000000000000000000000001???????????????: o_count = 8'd31;
        48'b?000000000000000000000000000000001??????????????: o_count = 8'd32;
        48'b?0000000000000000000000000000000001?????????????: o_count = 8'd33;
        48'b?00000000000000000000000000000000001????????????: o_count = 8'd34;
        48'b?000000000000000000000000000000000001???????????: o_count = 8'd35;
        48'b?0000000000000000000000000000000000001??????????: o_count = 8'd36;
        48'b?00000000000000000000000000000000000001?????????: o_count = 8'd37;
        48'b?000000000000000000000000000000000000001????????: o_count = 8'd38;
        48'b?0000000000000000000000000000000000000001???????: o_count = 8'd39;
        48'b?00000000000000000000000000000000000000001??????: o_count = 8'd40;
        48'b?000000000000000000000000000000000000000001?????: o_count = 8'd41;
        48'b?0000000000000000000000000000000000000000001????: o_count = 8'd42;
        48'b?00000000000000000000000000000000000000000001???: o_count = 8'd43;
        48'b?000000000000000000000000000000000000000000001??: o_count = 8'd44;
        48'b?0000000000000000000000000000000000000000000001?: o_count = 8'd45;
        48'b?00000000000000000000000000000000000000000000001: o_count = 8'd46;
        48'b?00000000000000000000000000000000000000000000000: o_count = 8'd255;
        default: o_count = 8'd0;
    endcase
end
endmodule