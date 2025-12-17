module alu #(
    parameter INST_W = 4,
    parameter INT_W  = 6,
    parameter FRAC_W = 10,
    parameter DATA_W = INT_W + FRAC_W /* 16-bit signed fixed point */
)(
    input                      i_clk,
    input                      i_rst_n,

    input                      i_in_valid,
    output                     o_busy,
    input         [INST_W-1:0] i_inst,
    input  signed [DATA_W-1:0] i_data_a,
    input  signed [DATA_W-1:0] i_data_b,

    output                     o_out_valid,
    output        [DATA_W-1:0] o_data
);

/*
i_inst
4b'0000: Signed Addition
4b'0001: Signed Subtraction
4b'0010: Signed Multiplication and Accumulation (MAC)
4b'0011: Taylor Expansion of Sin Function (First 3 Terms)
4b'0100: Binary to Gray Code
4b'0101: LRCW
4b'0110: Right Rotation
4b'0111: Count Leading Zeros
4b'1000: Reverse Match4
4b'1001: Matrix Transpose
*/

/* State Encoding */
localparam S_IDLE      = 3'b000;
localparam S_EXEC      = 3'b001;
localparam S_OUT_WAIT  = 3'b010;
localparam S_OUT       = 3'b011;

/* Max and Min Values for Saturation */
localparam signed [DATA_W-1:0] SIGNED_MAX_VAL = {1'b0, {DATA_W-1{1'b1}}}; /* 0111111111111111 */
localparam signed [DATA_W-1:0] SIGNED_MIN_VAL = {1'b1, {DATA_W-1{1'b0}}}; /* 1000000000000000 */
localparam signed [35:0] SIGNED_MAC_MAX_VAL = 36'sh7FFFFFFFF; /* 36-bit max positive */
localparam signed [35:0] SIGNED_MAC_MIN_VAL = 36'sh800000000; /* 36-bit max negative */

/* Maximum rotation is DATA_W */
localparam MAX_ROT = DATA_W;

/* Instruction Decoding */
localparam INST_ADD = 4'b0000;
localparam INST_SUB = 4'b0001;
localparam INST_MAC = 4'b0010;
localparam INST_SIN = 4'b0011;
localparam INST_B2G = 4'b0100;
localparam INST_LRCW= 4'b0101;
localparam INST_ROR = 4'b0110;
localparam INST_CLZ = 4'b0111;
localparam INST_RVM = 4'b1000;
localparam INST_MAT = 4'b1001;

/* 16bits 1/3! and 1/5! for SIN, used for fixed-point multiplication */
localparam signed [DATA_W-1:0] SIN_1_3 = 16'sb000000_0010101011; /* 1/3!, 1024/6=170+2/3 -> 171 */
localparam signed [DATA_W-1:0] SIN_1_5 = 16'sb000000_0000001001; /* 1/5!, 1024/120=8+64/120 -> 9 */

/* Sequential Logic */
/* Current State Transition */
reg [2:0] r_cs, r_ns;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        r_cs <= S_IDLE;
    end
    else begin
        r_cs <= r_ns;
    end
end

/* Input Registers */
reg signed [DATA_W-1:0] i_data_a_reg, i_data_b_reg;
reg [INST_W-1:0]        i_inst_reg;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        i_data_a_reg <= {DATA_W{1'b0}};
        i_data_b_reg <= {DATA_W{1'b0}};
        i_inst_reg   <= {INST_W{1'b0}};
    end
    else if (i_in_valid && !o_busy) begin
        i_data_a_reg <= i_data_a;
        i_data_b_reg <= i_data_b;
        i_inst_reg   <= i_inst;
    end
end

/* Output Registers */
reg signed [DATA_W-1:0] r_result;
reg signed [DATA_W-1:0] r_result_reg;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        r_result_reg <= {DATA_W{1'b0}};
    end
    else begin
        r_result_reg <= r_result; /* Capture result */
    end
end

/* Combinational Logic */

/* ALU Operation */
reg signed [DATA_W:0] r_result_add;     /* Extended width to prevent overflow */
reg signed [DATA_W:0] r_result_sub;     /* Extended width to prevent overflow */
reg signed [36:0] r_result_mac_reg;     /* 37 bits for accumulation result */
wire signed [36:0] r_result_mac_temp;    /* 37 bits for temporary result of MAC */
reg signed [36:0] r_result_mac_temp_before_reg;    /* 37 bits for temporary result of MAC */
reg signed [36:0] r_result_mac_temp_rounded; /* 37 bits for rounded result of MAC */
reg signed [DATA_W:0] r_result_mac;   /* Extended width to prevent overflow */
reg signed [6*DATA_W-1:0] r_result_sin_full; /* Full precision result before rounding and saturation */
reg signed [DATA_W-1:0] r_result_sin; /* Result for Sin Function, Taylor Expansion of first three terms */
reg [DATA_W-1:0] r_result_b2g; /* Result for Binary to Gray Code */
reg [DATA_W-1:0] r_result_lrcw; /* Result for LRCW */
reg [DATA_W-1:0] r_result_ror; /* Result for Right Rotation */
reg [DATA_W-1:0] r_result_clz; /* Result for Count Leading Zeros */
reg [DATA_W-1:0] r_result_rvm; /* Result for Reverse Bit Order */
reg [DATA_W-1:0] r_input_mat_mem [0:7]; /* Memory for Matrix Transpose */
reg [DATA_W-1:0] r_result_mat; /* Result for Matrix Transpose */
reg [3:0] mat_input_counter; /* Counter for received columns */
reg [3:0] mat_output_counter; /* Counter for output rows */

always @(*) begin
    case (i_inst_reg)
        INST_ADD: begin
            r_result = r_result_add[DATA_W-1:0]; /* Use addition logic */
        end
        INST_SUB: begin
            r_result = r_result_sub[DATA_W-1:0]; /* Use subtraction logic */
        end
        INST_MAC: begin
            r_result = r_result_mac[DATA_W-1:0]; /* Use MAC logic */
        end
        INST_SIN: begin
            r_result = r_result_sin; /* Use Sin Function logic */
        end
        INST_B2G: begin
            r_result = r_result_b2g; /* Use Binary to Gray Code logic */
        end
        INST_LRCW: begin
            r_result = r_result_lrcw; /* Use LRCW logic */
        end
        INST_ROR: begin
            r_result = r_result_ror; /* Use Right Rotation logic */
        end
        INST_CLZ: begin
            r_result = r_result_clz; /* Use Count Leading Zeros logic */
        end
        INST_RVM: begin
            r_result = r_result_rvm; /* Use Reverse Bit Order logic */
        end
        INST_MAT: begin
            r_result = r_result_mat; /* Use Matrix Transpose logic */
        end
        default: begin
            r_result = {DATA_W{1'b0}}; /* Default to zero */
        end
    endcase
end

/* Next State Logic */
always @(*) begin
    case (r_cs)
        S_IDLE: begin
            if (i_in_valid) begin
                r_ns = S_EXEC;
            end
            else begin
                r_ns = S_IDLE;
            end
        end
        S_EXEC: begin
            if ((i_inst_reg == INST_MAT) && mat_input_counter < 4'd8) begin
                r_ns = S_IDLE; /* Stay in IDLE to receive more data for MAT */
            end
            else begin
                r_ns = S_OUT_WAIT; /* Move to OUT for other instructions */
            end
        end
        S_OUT_WAIT: begin
            r_ns = S_OUT; /* Move to OUT */
        end
        S_OUT: begin
            if (i_inst_reg == INST_MAT && mat_output_counter < 4'd8) begin
                r_ns = S_OUT; /* Stay in OUT to output more data for MAT */
            end
            else begin
                r_ns = S_IDLE; /* Move to IDLE after output */
            end
        end
        default: begin
            r_ns = S_IDLE;
        end
    endcase
end

/* 4b'0000: Signed Addition */
always @(*) begin
    r_result_add = i_data_a_reg + i_data_b_reg; /* Signed Addition */
    if (r_result_add > SIGNED_MAX_VAL) begin
        r_result_add = SIGNED_MAX_VAL; /* Saturate to max positive */
    end
    else if (r_result_add < SIGNED_MIN_VAL) begin
        r_result_add = SIGNED_MIN_VAL; /* Saturate to max negative */
    end
    else begin
        r_result_add = r_result_add; /* No overflow */
    end
end

/* 4b'0001: Signed Subtraction */
always @(*) begin
    r_result_sub = i_data_a_reg - i_data_b_reg; /* Signed Subtraction */
    if (r_result_sub > SIGNED_MAX_VAL) begin
        r_result_sub = SIGNED_MAX_VAL; /* Saturate to max positive */
    end
    else if (r_result_sub < SIGNED_MIN_VAL) begin
        r_result_sub = SIGNED_MIN_VAL; /* Saturate to max negative */
    end
    else begin
        r_result_sub = r_result_sub; /* No overflow */
    end
end

/* 4b'0010: Signed Multiplication and Accumulation (MAC) */
assign r_result_mac_temp = (r_cs == S_EXEC && i_inst_reg == INST_MAC) ? 
                          (r_result_mac_reg + (i_data_a_reg * i_data_b_reg)) : r_result_mac_reg;
always @(*) begin
    /*
        For instructions 0010 and 0011, rounding must be applied to the final result 
        before saturation. The rounding mode used is rounding to the nearest[2]. That 
        is, if the value of the remaining bits under LSB is greater than or equal to half 
        the value representable by LSB, it should be rounded up.

        For tie-breaking, round half toward positive infinity
    */
    /* Rounding */
    if (r_result_mac_temp[FRAC_W-1] == 1'b1) begin
        r_result_mac_temp_rounded = (r_result_mac_temp + (1 << (FRAC_W-1))) >>> FRAC_W;
    end
    else begin
        r_result_mac_temp_rounded = r_result_mac_temp >>> FRAC_W; /* No rounding */
    end

    /* Saturation */
    /* r_result_mac needs both rounding and saturation */
    if (r_result_mac_temp_rounded > SIGNED_MAX_VAL) begin
        r_result_mac = SIGNED_MAX_VAL; /* Saturate to max positive */
    end
    else if (r_result_mac_temp_rounded < SIGNED_MIN_VAL) begin
        r_result_mac = SIGNED_MIN_VAL; /* Saturate to max negative */
    end
    else begin
        r_result_mac = r_result_mac_temp_rounded[DATA_W:0]; /* No overflow */
    end

    /* data_old needs only saturation (rounding not needed) */
    if (r_result_mac_temp > SIGNED_MAC_MAX_VAL) begin
        r_result_mac_temp_before_reg = SIGNED_MAC_MAX_VAL; /* Saturate to max positive */
    end
    else if (r_result_mac_temp < SIGNED_MAC_MIN_VAL) begin
        r_result_mac_temp_before_reg = SIGNED_MAC_MIN_VAL; /* Saturate to max negative */
    end
    else begin
        r_result_mac_temp_before_reg = r_result_mac_temp; /* No overflow */
    end
end
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        r_result_mac_reg <= 36'b0; /* Initialize accumulation register */
    end
    else begin
        r_result_mac_reg <= r_result_mac_temp_before_reg; /* Update accumulation register */
    end
end

/* 4b'0011: Taylor Expansion of Sin Function (First 3 Terms) */
/* 
    Using Taylor series expansion: sin(x) = x - x^3/3! + x^5/5! - ...
    For fixed-point, we need to adjust the scaling accordingly
    Here we consider the first three terms: x - x^3/6 + x^5/120
    Note: x is i_data_a_reg, and x is in [-1, 1].
    
    SIN_1_3, SIN_1_5, 6 bits integer, 10 bits fractional
*/
reg signed [DATA_W-1:0] x; /* Extended x for multiplication */
reg signed [2*DATA_W-1:0] x2; /* x^2 */
reg signed [3*DATA_W-1:0] x3; /* x^3 */
reg signed [5*DATA_W-1:0] x5; /* x^5 */

reg signed [4*DATA_W-1:0] x3_term; /* x^3 term after multiplication with SIN_1_3, s24.40 format */
reg signed [6*DATA_W-1:0] x5_term; /* x^5 term after multiplication with SIN_1_5, s36.60 format */

reg signed [6*DATA_W-1:0] x_term_aligned; /* x term aligned to s36.60 format */
reg signed [6*DATA_W-1:0] x3_term_aligned; /* x^3 term aligned to s36.60 format */

wire signed [6*DATA_W-1:0] rounded_value; /* Value used for rounding */
reg signed [DATA_W:0] r_result_sin_ext;
assign rounded_value = 1'b1 << 49;
always @(*) begin
    /* Calculate x^3 and x^5 */
    x = i_data_a_reg; /* x, s6.10 format */
    x2 = x * x; /* x^2, s12.20 format */
    x3 = x2 * x; /* x^3, s18.30 format */
    x5 = x3 * x2; /* x^5, s30.50 format */
    /* Calculate x^3/3! and x^5/5! */
    x3_term = x3 * SIN_1_3; /* x^3/3!, s24.40 format */
    x5_term = x5 * SIN_1_5; /* x^5/5!, s36.60 format */
    /* Align terms to s36.60 format */
    x_term_aligned = {{30{x[DATA_W-1]}}, x, 50'b0}; /* x, s36.60 format */
    x3_term_aligned = {{12{x3_term[4*DATA_W-1]}}, x3_term, 20'b0}; /* x^3/3!, s36.60 format */
    /* Calculate each term with proper scaling */
    r_result_sin_full = x_term_aligned - x3_term_aligned + x5_term; /* Combine terms, 36 bits integer, 60 bits fractional */
    /* Rounding */
    r_result_sin_ext = (r_result_sin_full + rounded_value) >>> 50; /* Align back to s6.10 format */
    /* Saturation */
    if (r_result_sin_ext > SIGNED_MAX_VAL) begin
        r_result_sin = SIGNED_MAX_VAL; /* Saturate to max positive */
    end
    else if (r_result_sin_ext < SIGNED_MIN_VAL) begin
        r_result_sin = SIGNED_MIN_VAL; /* Saturate to max negative */
    end
    else begin
        r_result_sin = r_result_sin_ext[DATA_W-1:0]; /* No overflow */
    end
end

/* 4b'0100: Binary to Gray Code */
always @(*) begin
    r_result_b2g = i_data_a_reg ^ (i_data_a_reg >> 1); /* Binary to Gray Code */
end

/* 4b'0101: LRCW */
/*  
    Calculate the CPOP (the # of set bits) of the i_data_a first, and encode it by LRCW,
    which is initialized by i_data_b. The number of the set bits determines the iteration times.  
*/
reg [4:0] cpop_count; /* Count of set bits, max is 16, so 5 bits are enough */
reg [2*DATA_W-1:0] r_result_lrcw_full; /* Full precision result before truncation */
always @(*) begin
    cpop_count = (((i_data_a_reg[0] + i_data_a_reg[1]) + (i_data_a_reg[2] + i_data_a_reg[3])) +
                 ((i_data_a_reg[4] + i_data_a_reg[5]) + (i_data_a_reg[6] + i_data_a_reg[7]))) +
                 (((i_data_a_reg[8] + i_data_a_reg[9]) + (i_data_a_reg[10]+ i_data_a_reg[11]))+
                 ((i_data_a_reg[12]+ i_data_a_reg[13])+ (i_data_a_reg[14]+ i_data_a_reg[15])));
    r_result_lrcw_full = {i_data_b_reg, ~i_data_b_reg} << cpop_count; /* Left rotate and complement for cpop_count times */
    r_result_lrcw = r_result_lrcw_full[2*DATA_W-1:DATA_W]; /* Truncate to DATA_W bits */
end
// genvar i;
// reg [4:0] cpop_init;
// wire [4:0] cpop [0:DATA_W]; /* Maximum CPOP is 16, so 5 bits are enough */
// wire [DATA_W-1:0] r_result_lrcw_temp [0:DATA_W]; /* Temporary result for LRCW */
// always @(*) begin
//     /* Calculate CPOP */
//     cpop_init = i_data_a_reg[0] + i_data_a_reg[1] + i_data_a_reg[2] + i_data_a_reg[3] +
//                 i_data_a_reg[4] + i_data_a_reg[5] + i_data_a_reg[6] + i_data_a_reg[7] +
//                 i_data_a_reg[8] + i_data_a_reg[9] + i_data_a_reg[10]+ i_data_a_reg[11]+
//                 i_data_a_reg[12]+ i_data_a_reg[13]+ i_data_a_reg[14]+ i_data_a_reg[15];
//     /* left rotate and complement for cpop times */
//     r_result_lrcw = r_result_lrcw_temp[DATA_W];
// end
// assign cpop[0] = cpop_init;
// assign r_result_lrcw_temp[0] = i_data_b_reg; /* Initial value */
// generate
//     for (i = 0; i < DATA_W; i = i + 1) begin : lrcw_loop
//         LEFT_ROTATE_AND_COMPL #(
//             .DATA_W(DATA_W)
//         ) u_LEFT_ROTATE_AND_COMPL (
//             .i_data ( r_result_lrcw_temp[i] ),
//             .i_rot  ( cpop[i] ),
//             .o_data ( r_result_lrcw_temp[i+1] ),
//             .o_rot  ( cpop[i+1] )
//         );
//     end
// endgenerate


/* 4b'0110: Right Rotation */
/* i_data_a is the origin pattern, i_data_b is the number of rotation, i_data_b is guaranteed to be from 0 to 16 (inclusive) */
// reg [DATA_W-1:0] right_part;
// reg [DATA_W-1:0] left_part;
always @(*) begin
    // right_part = i_data_a_reg >> i_data_b_reg;
    // left_part = i_data_a_reg << (MAX_ROT - i_data_b_reg);
    // r_result_ror = right_part | left_part;
    r_result_ror = (i_data_a_reg >> i_data_b_reg) | (i_data_a_reg << (MAX_ROT - i_data_b_reg));
end

/* 4b'0111: Count Leading Zeros */
genvar j;
wire [DATA_W-1:0] zero_count_wires [DATA_W:0];
wire control_sign_wires [DATA_W:0];
assign control_sign_wires[0] = 1'b0; // initial value
assign zero_count_wires[0] = {DATA_W{1'b0}}; // initial value
generate
    for (j = 0; j < DATA_W; j = j + 1) begin : clz_loop
        CLZ u_CLZ (
            .a_in(i_data_a_reg[DATA_W-1-j]),
            .control_sign(control_sign_wires[j]),
            .zero_count(zero_count_wires[j]),
            .zero_count_out(zero_count_wires[j+1]),
            .control_sign_out(control_sign_wires[j+1])
        );
    end
    always @(*) begin
        r_result_clz = zero_count_wires[DATA_W];
    end
endgenerate

/* 4b'1000: Reverse Match4 */
integer k;
always @(*) begin
    for (k = 0; k < DATA_W-3; k = k + 1) begin
        r_result_rvm[k] = i_data_a_reg[k +: 4] == i_data_b_reg[DATA_W-1-k -: 4] ? 1'b1 : 1'b0;
    end
    r_result_rvm[DATA_W-1:DATA_W-3] = 4'b0; /* Last 3 bits have no match4 */
end

/* 4b'1001: Matrix Transpose */
// reg control_counter; /* Control signal for counter */

/* Control input counter */
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        mat_input_counter <= 4'b0;
        // control_counter <= 1'b0;
    end
    else begin
        // control_counter <= (mat_input_counter == 4'd8) ? 1'b1 : control_counter;
        if ((i_inst_reg == INST_MAT || i_inst == INST_MAT) && i_in_valid) begin
            if (mat_input_counter < 4'd8) begin
                mat_input_counter <= mat_input_counter + 1; /* Increment to receive next column */
            end
            else begin
                mat_input_counter <= mat_input_counter; /* Stay at 8, wait for processing */
            end
        end
        else if (r_cs == S_OUT) begin
            if (mat_input_counter > 4'b0) begin
                mat_input_counter <= mat_input_counter - 1; /* Decrement to output rows */
            end
            else begin
                mat_input_counter <= 4'b0; /* Stay at 0 */
            end
        end
        else begin
            mat_input_counter <= mat_input_counter; /* Hold value */
        end
    end
end

integer m;
wire [2:0] mat_input_counter_temp;
assign mat_input_counter_temp = mat_input_counter - 1;
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        for (m = 0; m < 8; m = m + 1) begin
            r_input_mat_mem[m] <= {DATA_W{1'b0}}; /* Initialize memory */
        end
    end
    else begin
        if (i_inst_reg == INST_MAT && r_cs != S_OUT) begin
            r_input_mat_mem[mat_input_counter_temp] <= i_data_a_reg; /* Store the received column (transposed) */
        end
    end
end

integer n;
wire [3:0] temp_val1;
assign temp_val1 = mat_output_counter * 2;
always @(*) begin
    for (n = 0; n < DATA_W/2; n = n + 1) begin
        r_result_mat[DATA_W-1 - 2*n -: 2] = r_input_mat_mem[n][DATA_W - 1 - temp_val1 -: 2];
    end
end

/* Control output counter */
always @(posedge i_clk or negedge i_rst_n) begin
    if (!i_rst_n) begin
        mat_output_counter <= 4'b0;
    end
    else begin
        if ((r_cs == S_OUT || r_cs == S_OUT_WAIT) && i_inst_reg == INST_MAT) begin
            if (mat_output_counter < 4'd8) begin
                mat_output_counter <= mat_output_counter + 1;
            end
            else begin
                mat_output_counter <= 4'b0; /* Reset after outputting all rows */
            end
        end
        else begin
            mat_output_counter <= 4'b0; /* Reset when not in OUT state or not MAT instruction */
        end
    end
end

/* Output Logic */
assign o_busy      = (r_cs != S_IDLE);
assign o_out_valid = (r_cs == S_OUT);
assign o_data = r_result_reg;

endmodule


module CLZ #(
    parameter DATA_W = 16
) (
    input a_in,
    input control_sign,
    input [DATA_W-1:0] zero_count,
    output reg [DATA_W-1:0] zero_count_out,
    output control_sign_out
);
    assign control_sign_out = (a_in == 1'b1) ? 1'b1 : control_sign;
    always @(*) begin
         if (control_sign == 1'b1) begin
              zero_count_out = zero_count; // hold the value
         end
         else begin
              if (a_in == 1'b0) begin
                zero_count_out = zero_count + 1;
              end
              else begin
                zero_count_out = zero_count; // hold the value
              end
         end
    end
endmodule

// module LEFT_ROTATE_AND_COMPL #(
//     parameter DATA_W = 16
// ) (
//     input [DATA_W-1:0] i_data,
//     input [4:0] i_rot, // guaranteed to be from 0 to 16 (inclusive)
//     output [DATA_W-1:0] o_data,
//     output [4:0] o_rot
// );
//     assign o_data = (i_rot == 0) ? i_data : {i_data[DATA_W-2:0], ~i_data[DATA_W-1]};
//     assign o_rot = (i_rot == 0) ? i_rot : i_rot - 1;
// endmodule