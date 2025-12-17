// // Galois Field:
// //   name: GF(2^6)
// //   characteristic: 2
// //   degree: 6
// //   order: 64
// //   irreducible_poly: x^6 + x + 1
// //   is_primitive_poly: True
// //   primitive_element: x

// // Convert Galois field number from poly representation (provided as an integer)
// // to power/exponent representation
// module gf6_poly2power(
//     input      [5:0] poly,
//     output reg [5:0] power
//     );

//     always @(*) begin
//         case(poly)
//             6'b000000: power = 6'd63;
//             6'b000001: power = 6'd0;
//             6'b000010: power = 6'd1;
//             6'b000011: power = 6'd6;
//             6'b000100: power = 6'd2;
//             6'b000101: power = 6'd12;
//             6'b000110: power = 6'd7;
//             6'b000111: power = 6'd26;
//             6'b001000: power = 6'd3;
//             6'b001001: power = 6'd32;
//             6'b001010: power = 6'd13;
//             6'b001011: power = 6'd35;
//             6'b001100: power = 6'd8;
//             6'b001101: power = 6'd48;
//             6'b001110: power = 6'd27;
//             6'b001111: power = 6'd18;
//             6'b010000: power = 6'd4;
//             6'b010001: power = 6'd24;
//             6'b010010: power = 6'd33;
//             6'b010011: power = 6'd16;
//             6'b010100: power = 6'd14;
//             6'b010101: power = 6'd52;
//             6'b010110: power = 6'd36;
//             6'b010111: power = 6'd54;
//             6'b011000: power = 6'd9;
//             6'b011001: power = 6'd45;
//             6'b011010: power = 6'd49;
//             6'b011011: power = 6'd38;
//             6'b011100: power = 6'd28;
//             6'b011101: power = 6'd41;
//             6'b011110: power = 6'd19;
//             6'b011111: power = 6'd56;
//             6'b100000: power = 6'd5;
//             6'b100001: power = 6'd62;
//             6'b100010: power = 6'd25;
//             6'b100011: power = 6'd11;
//             6'b100100: power = 6'd34;
//             6'b100101: power = 6'd31;
//             6'b100110: power = 6'd17;
//             6'b100111: power = 6'd47;
//             6'b101000: power = 6'd15;
//             6'b101001: power = 6'd23;
//             6'b101010: power = 6'd53;
//             6'b101011: power = 6'd51;
//             6'b101100: power = 6'd37;
//             6'b101101: power = 6'd44;
//             6'b101110: power = 6'd55;
//             6'b101111: power = 6'd40;
//             6'b110000: power = 6'd10;
//             6'b110001: power = 6'd61;
//             6'b110010: power = 6'd46;
//             6'b110011: power = 6'd30;
//             6'b110100: power = 6'd50;
//             6'b110101: power = 6'd22;
//             6'b110110: power = 6'd39;
//             6'b110111: power = 6'd43;
//             6'b111000: power = 6'd29;
//             6'b111001: power = 6'd60;
//             6'b111010: power = 6'd42;
//             6'b111011: power = 6'd21;
//             6'b111100: power = 6'd20;
//             6'b111101: power = 6'd59;
//             6'b111110: power = 6'd57;
//             6'b111111: power = 6'd58;
//         endcase
//     end
// endmodule


// // Convert Galois field number from power representation 
// // to poly representation
// module gf6_power2poly(
//     input      [5:0] power,
//     output reg [5:0] poly
//     );

//     always @(*) begin
//         case(power)
//             6'd0: poly = 6'b000001;
//             6'd1: poly = 6'b000010;
//             6'd2: poly = 6'b000100;
//             6'd3: poly = 6'b001000;
//             6'd4: poly = 6'b010000;
//             6'd5: poly = 6'b100000;
//             6'd6: poly = 6'b000011;
//             6'd7: poly = 6'b000110;
//             6'd8: poly = 6'b001100;
//             6'd9: poly = 6'b011000;
//             6'd10: poly = 6'b110000;
//             6'd11: poly = 6'b100011;
//             6'd12: poly = 6'b000101;
//             6'd13: poly = 6'b001010;
//             6'd14: poly = 6'b010100;
//             6'd15: poly = 6'b101000;
//             6'd16: poly = 6'b010011;
//             6'd17: poly = 6'b100110;
//             6'd18: poly = 6'b001111;
//             6'd19: poly = 6'b011110;
//             6'd20: poly = 6'b111100;
//             6'd21: poly = 6'b111011;
//             6'd22: poly = 6'b110101;
//             6'd23: poly = 6'b101001;
//             6'd24: poly = 6'b010001;
//             6'd25: poly = 6'b100010;
//             6'd26: poly = 6'b000111;
//             6'd27: poly = 6'b001110;
//             6'd28: poly = 6'b011100;
//             6'd29: poly = 6'b111000;
//             6'd30: poly = 6'b110011;
//             6'd31: poly = 6'b100101;
//             6'd32: poly = 6'b001001;
//             6'd33: poly = 6'b010010;
//             6'd34: poly = 6'b100100;
//             6'd35: poly = 6'b001011;
//             6'd36: poly = 6'b010110;
//             6'd37: poly = 6'b101100;
//             6'd38: poly = 6'b011011;
//             6'd39: poly = 6'b110110;
//             6'd40: poly = 6'b101111;
//             6'd41: poly = 6'b011101;
//             6'd42: poly = 6'b111010;
//             6'd43: poly = 6'b110111;
//             6'd44: poly = 6'b101101;
//             6'd45: poly = 6'b011001;
//             6'd46: poly = 6'b110010;
//             6'd47: poly = 6'b100111;
//             6'd48: poly = 6'b001101;
//             6'd49: poly = 6'b011010;
//             6'd50: poly = 6'b110100;
//             6'd51: poly = 6'b101011;
//             6'd52: poly = 6'b010101;
//             6'd53: poly = 6'b101010;
//             6'd54: poly = 6'b010111;
//             6'd55: poly = 6'b101110;
//             6'd56: poly = 6'b011111;
//             6'd57: poly = 6'b111110;
//             6'd58: poly = 6'b111111;
//             6'd59: poly = 6'b111101;
//             6'd60: poly = 6'b111001;
//             6'd61: poly = 6'b110001;
//             6'd62: poly = 6'b100001;
//             6'd63: poly = 6'b000000;
//         endcase
//     end
// endmodule


// // Polynomial multiplication of 2 GF numbers of the same order
// // Modulo reduction is not included
// //
// // XORs: 0
// // ANDs: 0
// module gf6_poly_ab(
//     input      [5:0] poly_a,
//     input      [5:0] poly_b,
//     output     [10:0] poly_out
//     );

//     assign poly_out[0] = poly_a[0] & poly_b[0];
//     assign poly_out[1] = poly_a[0] & poly_b[1] ^ poly_a[1] & poly_b[0];
//     assign poly_out[2] = poly_a[0] & poly_b[2] ^ poly_a[1] & poly_b[1] ^ poly_a[2] & poly_b[0];
//     assign poly_out[3] = poly_a[0] & poly_b[3] ^ poly_a[1] & poly_b[2] ^ poly_a[2] & poly_b[1] ^ poly_a[3] & poly_b[0];
//     assign poly_out[4] = poly_a[0] & poly_b[4] ^ poly_a[1] & poly_b[3] ^ poly_a[2] & poly_b[2] ^ poly_a[3] & poly_b[1] ^ poly_a[4] & poly_b[0];
//     assign poly_out[5] = poly_a[0] & poly_b[5] ^ poly_a[1] & poly_b[4] ^ poly_a[2] & poly_b[3] ^ poly_a[3] & poly_b[2] ^ poly_a[4] & poly_b[1] ^ poly_a[5] & poly_b[0];
//     assign poly_out[6] = poly_a[1] & poly_b[5] ^ poly_a[2] & poly_b[4] ^ poly_a[3] & poly_b[3] ^ poly_a[4] & poly_b[2] ^ poly_a[5] & poly_b[1];
//     assign poly_out[7] = poly_a[2] & poly_b[5] ^ poly_a[3] & poly_b[4] ^ poly_a[4] & poly_b[3] ^ poly_a[5] & poly_b[2];
//     assign poly_out[8] = poly_a[3] & poly_b[5] ^ poly_a[4] & poly_b[4] ^ poly_a[5] & poly_b[3];
//     assign poly_out[9] = poly_a[4] & poly_b[5] ^ poly_a[5] & poly_b[4];
//     assign poly_out[10] = poly_a[5] & poly_b[5];
// endmodule

// // Modulo reduction by primitive polynomial of a polynomial that was the result of a 
// // poly_mult of 2 GF numbers
// //
// // XORs: 10
// // ANDs: 0
// module gf6_poly_mod(
//     input      [10:0] poly_in,
//     output     [5:0] poly_out
//     );

//     wire [10:0] d = poly_in;
//     wire [6:0] p = 'h43;

//     wire r_1_9 = d[9];
//     wire r_1_8 = d[8];
//     wire r_1_7 = d[7];
//     wire r_1_6 = d[6];
//     wire r_1_5 = (d[5] ^ d[10]);
//     wire r_1_4 = (d[4] ^ d[10]);
//     wire r_2_8 = r_1_8;
//     wire r_2_7 = r_1_7;
//     wire r_2_6 = r_1_6;
//     wire r_2_5 = r_1_5;
//     wire r_2_4 = (r_1_4 ^ r_1_9);
//     wire r_2_3 = (d[3] ^ r_1_9);
//     wire r_3_7 = r_2_7;
//     wire r_3_6 = r_2_6;
//     wire r_3_5 = r_2_5;
//     wire r_3_4 = r_2_4;
//     wire r_3_3 = (r_2_3 ^ r_2_8);
//     wire r_3_2 = (d[2] ^ r_2_8);
//     wire r_4_6 = r_3_6;
//     wire r_4_5 = r_3_5;
//     wire r_4_4 = r_3_4;
//     wire r_4_3 = r_3_3;
//     wire r_4_2 = (r_3_2 ^ r_3_7);
//     wire r_4_1 = (d[1] ^ r_3_7);
//     wire r_5_5 = r_4_5;
//     wire r_5_4 = r_4_4;
//     wire r_5_3 = r_4_3;
//     wire r_5_2 = r_4_2;
//     wire r_5_1 = (r_4_1 ^ r_4_6);
//     wire r_5_0 = (d[0] ^ r_4_6);

//     assign poly_out = {r_5_5,r_5_4,r_5_3,r_5_2,r_5_1,r_5_0};
// endmodule

// // Traditional GF multiplier
// module gf6_poly_mult(
//     input      [5:0] poly_a,
//     input      [5:0] poly_b,
//     output     [5:0] poly_out
//     );

//     wire [10:0] poly_ab;

//     gf6_poly_ab u_gf_poly_ab(
//         poly_a, 
//         poly_b,
//         poly_ab
//     );

//     gf6_poly_mod u_gf_poly_mod(
//         poly_ab,
//         poly_out
//     );

// endmodule


// Mastrovito GF multiplier
//
// XORs: 35
// ANDs: 36
module gf6_poly_mult_mastrovito(
    input      [5:0] poly_a,
    input      [5:0] poly_b,
    output     [5:0] poly_out
    );

    wire [5:0] a = poly_a;
    wire [5:0] b = poly_b;
    wire [6:0] p = 'h43;

    wire m_1_1 = (a[0] ^ a[5]);
    wire m_1_2 = a[1];
    wire m_1_3 = a[2];
    wire m_1_4 = a[3];
    wire m_1_5 = a[4];
    wire m_2_1 = (a[5] ^ m_1_5);
    wire m_2_2 = m_1_1;
    wire m_2_3 = m_1_2;
    wire m_2_4 = m_1_3;
    wire m_2_5 = m_1_4;
    wire m_3_1 = (m_1_5 ^ m_2_5);
    wire m_3_2 = m_2_1;
    wire m_3_3 = m_2_2;
    wire m_3_4 = m_2_3;
    wire m_3_5 = m_2_4;
    wire m_4_1 = (m_2_5 ^ m_3_5);
    wire m_4_2 = m_3_1;
    wire m_4_3 = m_3_2;
    wire m_4_4 = m_3_3;
    wire m_4_5 = m_3_4;
    wire m_5_1 = (m_3_5 ^ m_4_5);
    wire m_5_2 = m_4_1;
    wire m_5_3 = m_4_2;
    wire m_5_4 = m_4_3;
    wire m_5_5 = m_4_4;

    assign poly_out[0] = (a[0] & b[0]) ^ (a[5] & b[1]) ^ (m_1_5 & b[2]) ^ (m_2_5 & b[3]) ^ (m_3_5 & b[4]) ^ (m_4_5 & b[5]);
    assign poly_out[1] = (a[1] & b[0]) ^ (m_1_1 & b[1]) ^ (m_2_1 & b[2]) ^ (m_3_1 & b[3]) ^ (m_4_1 & b[4]) ^ (m_5_1 & b[5]);
    assign poly_out[2] = (a[2] & b[0]) ^ (m_1_2 & b[1]) ^ (m_2_2 & b[2]) ^ (m_3_2 & b[3]) ^ (m_4_2 & b[4]) ^ (m_5_2 & b[5]);
    assign poly_out[3] = (a[3] & b[0]) ^ (m_1_3 & b[1]) ^ (m_2_3 & b[2]) ^ (m_3_3 & b[3]) ^ (m_4_3 & b[4]) ^ (m_5_3 & b[5]);
    assign poly_out[4] = (a[4] & b[0]) ^ (m_1_4 & b[1]) ^ (m_2_4 & b[2]) ^ (m_3_4 & b[3]) ^ (m_4_4 & b[4]) ^ (m_5_4 & b[5]);
    assign poly_out[5] = (a[5] & b[0]) ^ (m_1_5 & b[1]) ^ (m_2_5 & b[2]) ^ (m_3_5 & b[3]) ^ (m_4_5 & b[4]) ^ (m_5_5 & b[5]);
endmodule

// module gf6_inverse(
//     input      [5:0] poly,
//     output     [5:0] inverse
//     );
//     wire [5:0]power;
//     wire [5:0] inv_power;
//     gf6_poly2power u_pwr(
//         .poly(poly),
//         .power(power)
//     );
//     assign inv_power = (power == 6'b0) ? 6'd0 : (6'd63 - power);
//     gf6_power2poly u_poly(
//         .power(inv_power),
//         .poly(inverse)
//     );
// endmodule





// // ============================================================================
// // Module: GF(2^6) Squarer
// // Polynomial: P(x) = 1 + x + x^6
// // Operation: Out = In^2 mod P(x)
// // Logic: Derived manually by reducing x^10...x^6 with x^6 = x + 1
// // ============================================================================
// module gf6_sq_poly (
//     input  wire [5:0] in,
//     output wire [5:0] out
// );
//     // Derivation:
//     // A   = a5*x^5 + ... + a0
//     // A^2 = a5*x^10 + a4*x^8 + a3*x^6 + a2*x^4 + a1*x^2 + a0 (in GF(2))
//     //
//     // Reduction using x^6 = x + 1:
//     // x^6  = x + 1
//     // x^8  = x^3 + x^2
//     // x^10 = x^5 + x^4
//     //
//     // Grouping terms:
//     // x^5: a5
//     // x^4: a5 + a2
//     // x^3: a4
//     // x^2: a4 + a1
//     // x^1: a3
//     // x^0: a3 + a0

//     assign out[5] = in[5];
//     assign out[4] = in[5] ^ in[2];
//     assign out[3] = in[4];
//     assign out[2] = in[4] ^ in[1];
//     assign out[1] = in[3];
//     assign out[0] = in[3] ^ in[0];

// endmodule

// // ============================================================================
// // Module: BCH(63, 51) Inverse Element
// // Polynomial: P(x) = 1 + x + x^6
// // Algorithm: Itoh-Tsujii / Fermat's Little Theorem
// //            Output = Input^(2^6 - 2) = Input^62
// // Handling: Input=0 maps to Output=0 naturally
// // Dependency: Requires external module 'gf6_poly_mult_mastrovito'
// // ============================================================================
// module bch_inv_63_51 (
//     input  wire [5:0] poly,
//     output wire [5:0] inverse
// );

//     // --------------------------------------------------------
//     // Internal signals for intermediate stages
//     // Notation: pN represents in_poly raised to power N (e.g., p2 = in^2)
//     // --------------------------------------------------------
//     wire [5:0] p2;   // in^2
    
//     wire [5:0] p4;   // (p2)^2 = in^4
//     wire [5:0] p6;   // p4 * p2 = in^6
    
//     wire [5:0] p12;  // (p6)^2 = in^12
//     wire [5:0] p14;  // p12 * p2 = in^14
    
//     wire [5:0] p28;  // (p14)^2 = in^28
//     wire [5:0] p30;  // p28 * p2 = in^30
    
//     wire [5:0] p60;  // (p30)^2 = in^60
//     wire [5:0] p62;  // p60 * p2 = in^62 (Result)

//     // --------------------------------------------------------
//     // Stage 1: Calculate Base Square (A^2)
//     // --------------------------------------------------------
//     gf6_sq_poly sq_u0 (
//         .in (poly),
//         .out(p2)
//     );

//     // --------------------------------------------------------
//     // Stage 2: Calculate A^6
//     // Logic: A^6 = (A^2)^2 * A^2
//     // --------------------------------------------------------
//     gf6_sq_poly sq_u1 (
//         .in (p2),
//         .out(p4)
//     );

//     gf6_poly_mult_mastrovito mult_u1 (
//         .poly_a  (p4),
//         .poly_b  (p2),
//         .poly_out  (p6)
//     );

//     // --------------------------------------------------------
//     // Stage 3: Calculate A^14
//     // Logic: A^14 = (A^6)^2 * A^2
//     // --------------------------------------------------------
//     gf6_sq_poly sq_u2 (
//         .in (p6),
//         .out(p12)
//     );

//     gf6_poly_mult_mastrovito mult_u2 (
//         .poly_a  (p12),
//         .poly_b  (p2),
//         .poly_out  (p14)
//     );

//     // --------------------------------------------------------
//     // Stage 4: Calculate A^30
//     // Logic: A^30 = (A^14)^2 * A^2
//     // --------------------------------------------------------
//     gf6_sq_poly sq_u3 (
//         .in (p14),
//         .out(p28)
//     );

//     gf6_poly_mult_mastrovito mult_u3 (
//         .poly_a  (p28),
//         .poly_b  (p2),
//         .poly_out  (p30)
//     );

//     // --------------------------------------------------------
//     // Stage 5: Calculate A^62 (Final Output)
//     // Logic: A^62 = (A^30)^2 * A^2
//     // --------------------------------------------------------
//     gf6_sq_poly sq_u4 (
//         .in (p30),
//         .out(p60)
//     );

//     gf6_poly_mult_mastrovito mult_u4 (
//         .poly_a  (p60),
//         .poly_b  (p2),
//         .poly_out  (p62)
//     );

//     // Assign Final Output
//     assign inverse = p62;

// endmodule

// module gf6_inv_poly (
module gf6_inv_poly (
    input  wire [5:0] poly,
    output reg  [5:0] inverse
);

    // GF(2^6) Inverse Lookup Table
    // Polynomial: P(x) = 1 + x + x^6 (0x43)
    // Method: Direct Combinational Logic (Synthesizer will optimize this)
    
    always @(*) begin
        case (poly)
            6'd0 : inverse = 6'd0;
            6'd1 : inverse = 6'd1;
            6'd2 : inverse = 6'd33;
            6'd3 : inverse = 6'd62;
            6'd4 : inverse = 6'd49;
            6'd5 : inverse = 6'd43;
            6'd6 : inverse = 6'd31;
            6'd7 : inverse = 6'd44;
            6'd8 : inverse = 6'd57;
            6'd9 : inverse = 6'd37;
            6'd10: inverse = 6'd52;
            6'd11: inverse = 6'd28;
            6'd12: inverse = 6'd46;
            6'd13: inverse = 6'd40;
            6'd14: inverse = 6'd22;
            6'd15: inverse = 6'd25;
            6'd16: inverse = 6'd61;
            6'd17: inverse = 6'd54;
            6'd18: inverse = 6'd51;
            6'd19: inverse = 6'd39;
            6'd20: inverse = 6'd26;
            6'd21: inverse = 6'd35;
            6'd22: inverse = 6'd14;
            6'd23: inverse = 6'd24;
            6'd24: inverse = 6'd23;
            6'd25: inverse = 6'd15;
            6'd26: inverse = 6'd20;
            6'd27: inverse = 6'd34;
            6'd28: inverse = 6'd11;
            6'd29: inverse = 6'd53;
            6'd30: inverse = 6'd45;
            6'd31: inverse = 6'd6;
            6'd32: inverse = 6'd63;
            6'd33: inverse = 6'd2;
            6'd34: inverse = 6'd27;
            6'd35: inverse = 6'd21;
            6'd36: inverse = 6'd56;
            6'd37: inverse = 6'd9;
            6'd38: inverse = 6'd50;
            6'd39: inverse = 6'd19;
            6'd40: inverse = 6'd13;
            6'd41: inverse = 6'd47;
            6'd42: inverse = 6'd48;
            6'd43: inverse = 6'd5;
            6'd44: inverse = 6'd7;
            6'd45: inverse = 6'd30;
            6'd46: inverse = 6'd12;
            6'd47: inverse = 6'd41;
            6'd48: inverse = 6'd42;
            6'd49: inverse = 6'd4;
            6'd50: inverse = 6'd38;
            6'd51: inverse = 6'd18;
            6'd52: inverse = 6'd10;
            6'd53: inverse = 6'd29;
            6'd54: inverse = 6'd17;
            6'd55: inverse = 6'd60;
            6'd56: inverse = 6'd36;
            6'd57: inverse = 6'd8;
            6'd58: inverse = 6'd59;
            6'd59: inverse = 6'd58;
            6'd60: inverse = 6'd55;
            6'd61: inverse = 6'd16;
            6'd62: inverse = 6'd3;
            6'd63: inverse = 6'd32;

            default: inverse = 6'd0; 
        endcase
    end

endmodule