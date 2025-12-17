// // Galois Field:
// //   name: GF(2^8)
// //   characteristic: 2
// //   degree: 8
// //   order: 256
// //   irreducible_poly: x^8 + x^4 + x^3 + x^2 + 1
// //   is_primitive_poly: True
// //   primitive_element: x

// // Convert Galois field number from poly representation (provided as an integer)
// // to power/exponent representation
// module gf8_poly2power(
//     input      [7:0] poly,
//     output reg [7:0] power
//     );

//     always @(*) begin
//         case(poly)
//             8'b00000000: power = 8'd255;
//             8'b00000001: power = 8'd0;
//             8'b00000010: power = 8'd1;
//             8'b00000011: power = 8'd25;
//             8'b00000100: power = 8'd2;
//             8'b00000101: power = 8'd50;
//             8'b00000110: power = 8'd26;
//             8'b00000111: power = 8'd198;
//             8'b00001000: power = 8'd3;
//             8'b00001001: power = 8'd223;
//             8'b00001010: power = 8'd51;
//             8'b00001011: power = 8'd238;
//             8'b00001100: power = 8'd27;
//             8'b00001101: power = 8'd104;
//             8'b00001110: power = 8'd199;
//             8'b00001111: power = 8'd75;
//             8'b00010000: power = 8'd4;
//             8'b00010001: power = 8'd100;
//             8'b00010010: power = 8'd224;
//             8'b00010011: power = 8'd14;
//             8'b00010100: power = 8'd52;
//             8'b00010101: power = 8'd141;
//             8'b00010110: power = 8'd239;
//             8'b00010111: power = 8'd129;
//             8'b00011000: power = 8'd28;
//             8'b00011001: power = 8'd193;
//             8'b00011010: power = 8'd105;
//             8'b00011011: power = 8'd248;
//             8'b00011100: power = 8'd200;
//             8'b00011101: power = 8'd8;
//             8'b00011110: power = 8'd76;
//             8'b00011111: power = 8'd113;
//             8'b00100000: power = 8'd5;
//             8'b00100001: power = 8'd138;
//             8'b00100010: power = 8'd101;
//             8'b00100011: power = 8'd47;
//             8'b00100100: power = 8'd225;
//             8'b00100101: power = 8'd36;
//             8'b00100110: power = 8'd15;
//             8'b00100111: power = 8'd33;
//             8'b00101000: power = 8'd53;
//             8'b00101001: power = 8'd147;
//             8'b00101010: power = 8'd142;
//             8'b00101011: power = 8'd218;
//             8'b00101100: power = 8'd240;
//             8'b00101101: power = 8'd18;
//             8'b00101110: power = 8'd130;
//             8'b00101111: power = 8'd69;
//             8'b00110000: power = 8'd29;
//             8'b00110001: power = 8'd181;
//             8'b00110010: power = 8'd194;
//             8'b00110011: power = 8'd125;
//             8'b00110100: power = 8'd106;
//             8'b00110101: power = 8'd39;
//             8'b00110110: power = 8'd249;
//             8'b00110111: power = 8'd185;
//             8'b00111000: power = 8'd201;
//             8'b00111001: power = 8'd154;
//             8'b00111010: power = 8'd9;
//             8'b00111011: power = 8'd120;
//             8'b00111100: power = 8'd77;
//             8'b00111101: power = 8'd228;
//             8'b00111110: power = 8'd114;
//             8'b00111111: power = 8'd166;
//             8'b01000000: power = 8'd6;
//             8'b01000001: power = 8'd191;
//             8'b01000010: power = 8'd139;
//             8'b01000011: power = 8'd98;
//             8'b01000100: power = 8'd102;
//             8'b01000101: power = 8'd221;
//             8'b01000110: power = 8'd48;
//             8'b01000111: power = 8'd253;
//             8'b01001000: power = 8'd226;
//             8'b01001001: power = 8'd152;
//             8'b01001010: power = 8'd37;
//             8'b01001011: power = 8'd179;
//             8'b01001100: power = 8'd16;
//             8'b01001101: power = 8'd145;
//             8'b01001110: power = 8'd34;
//             8'b01001111: power = 8'd136;
//             8'b01010000: power = 8'd54;
//             8'b01010001: power = 8'd208;
//             8'b01010010: power = 8'd148;
//             8'b01010011: power = 8'd206;
//             8'b01010100: power = 8'd143;
//             8'b01010101: power = 8'd150;
//             8'b01010110: power = 8'd219;
//             8'b01010111: power = 8'd189;
//             8'b01011000: power = 8'd241;
//             8'b01011001: power = 8'd210;
//             8'b01011010: power = 8'd19;
//             8'b01011011: power = 8'd92;
//             8'b01011100: power = 8'd131;
//             8'b01011101: power = 8'd56;
//             8'b01011110: power = 8'd70;
//             8'b01011111: power = 8'd64;
//             8'b01100000: power = 8'd30;
//             8'b01100001: power = 8'd66;
//             8'b01100010: power = 8'd182;
//             8'b01100011: power = 8'd163;
//             8'b01100100: power = 8'd195;
//             8'b01100101: power = 8'd72;
//             8'b01100110: power = 8'd126;
//             8'b01100111: power = 8'd110;
//             8'b01101000: power = 8'd107;
//             8'b01101001: power = 8'd58;
//             8'b01101010: power = 8'd40;
//             8'b01101011: power = 8'd84;
//             8'b01101100: power = 8'd250;
//             8'b01101101: power = 8'd133;
//             8'b01101110: power = 8'd186;
//             8'b01101111: power = 8'd61;
//             8'b01110000: power = 8'd202;
//             8'b01110001: power = 8'd94;
//             8'b01110010: power = 8'd155;
//             8'b01110011: power = 8'd159;
//             8'b01110100: power = 8'd10;
//             8'b01110101: power = 8'd21;
//             8'b01110110: power = 8'd121;
//             8'b01110111: power = 8'd43;
//             8'b01111000: power = 8'd78;
//             8'b01111001: power = 8'd212;
//             8'b01111010: power = 8'd229;
//             8'b01111011: power = 8'd172;
//             8'b01111100: power = 8'd115;
//             8'b01111101: power = 8'd243;
//             8'b01111110: power = 8'd167;
//             8'b01111111: power = 8'd87;
//             8'b10000000: power = 8'd7;
//             8'b10000001: power = 8'd112;
//             8'b10000010: power = 8'd192;
//             8'b10000011: power = 8'd247;
//             8'b10000100: power = 8'd140;
//             8'b10000101: power = 8'd128;
//             8'b10000110: power = 8'd99;
//             8'b10000111: power = 8'd13;
//             8'b10001000: power = 8'd103;
//             8'b10001001: power = 8'd74;
//             8'b10001010: power = 8'd222;
//             8'b10001011: power = 8'd237;
//             8'b10001100: power = 8'd49;
//             8'b10001101: power = 8'd197;
//             8'b10001110: power = 8'd254;
//             8'b10001111: power = 8'd24;
//             8'b10010000: power = 8'd227;
//             8'b10010001: power = 8'd165;
//             8'b10010010: power = 8'd153;
//             8'b10010011: power = 8'd119;
//             8'b10010100: power = 8'd38;
//             8'b10010101: power = 8'd184;
//             8'b10010110: power = 8'd180;
//             8'b10010111: power = 8'd124;
//             8'b10011000: power = 8'd17;
//             8'b10011001: power = 8'd68;
//             8'b10011010: power = 8'd146;
//             8'b10011011: power = 8'd217;
//             8'b10011100: power = 8'd35;
//             8'b10011101: power = 8'd32;
//             8'b10011110: power = 8'd137;
//             8'b10011111: power = 8'd46;
//             8'b10100000: power = 8'd55;
//             8'b10100001: power = 8'd63;
//             8'b10100010: power = 8'd209;
//             8'b10100011: power = 8'd91;
//             8'b10100100: power = 8'd149;
//             8'b10100101: power = 8'd188;
//             8'b10100110: power = 8'd207;
//             8'b10100111: power = 8'd205;
//             8'b10101000: power = 8'd144;
//             8'b10101001: power = 8'd135;
//             8'b10101010: power = 8'd151;
//             8'b10101011: power = 8'd178;
//             8'b10101100: power = 8'd220;
//             8'b10101101: power = 8'd252;
//             8'b10101110: power = 8'd190;
//             8'b10101111: power = 8'd97;
//             8'b10110000: power = 8'd242;
//             8'b10110001: power = 8'd86;
//             8'b10110010: power = 8'd211;
//             8'b10110011: power = 8'd171;
//             8'b10110100: power = 8'd20;
//             8'b10110101: power = 8'd42;
//             8'b10110110: power = 8'd93;
//             8'b10110111: power = 8'd158;
//             8'b10111000: power = 8'd132;
//             8'b10111001: power = 8'd60;
//             8'b10111010: power = 8'd57;
//             8'b10111011: power = 8'd83;
//             8'b10111100: power = 8'd71;
//             8'b10111101: power = 8'd109;
//             8'b10111110: power = 8'd65;
//             8'b10111111: power = 8'd162;
//             8'b11000000: power = 8'd31;
//             8'b11000001: power = 8'd45;
//             8'b11000010: power = 8'd67;
//             8'b11000011: power = 8'd216;
//             8'b11000100: power = 8'd183;
//             8'b11000101: power = 8'd123;
//             8'b11000110: power = 8'd164;
//             8'b11000111: power = 8'd118;
//             8'b11001000: power = 8'd196;
//             8'b11001001: power = 8'd23;
//             8'b11001010: power = 8'd73;
//             8'b11001011: power = 8'd236;
//             8'b11001100: power = 8'd127;
//             8'b11001101: power = 8'd12;
//             8'b11001110: power = 8'd111;
//             8'b11001111: power = 8'd246;
//             8'b11010000: power = 8'd108;
//             8'b11010001: power = 8'd161;
//             8'b11010010: power = 8'd59;
//             8'b11010011: power = 8'd82;
//             8'b11010100: power = 8'd41;
//             8'b11010101: power = 8'd157;
//             8'b11010110: power = 8'd85;
//             8'b11010111: power = 8'd170;
//             8'b11011000: power = 8'd251;
//             8'b11011001: power = 8'd96;
//             8'b11011010: power = 8'd134;
//             8'b11011011: power = 8'd177;
//             8'b11011100: power = 8'd187;
//             8'b11011101: power = 8'd204;
//             8'b11011110: power = 8'd62;
//             8'b11011111: power = 8'd90;
//             8'b11100000: power = 8'd203;
//             8'b11100001: power = 8'd89;
//             8'b11100010: power = 8'd95;
//             8'b11100011: power = 8'd176;
//             8'b11100100: power = 8'd156;
//             8'b11100101: power = 8'd169;
//             8'b11100110: power = 8'd160;
//             8'b11100111: power = 8'd81;
//             8'b11101000: power = 8'd11;
//             8'b11101001: power = 8'd245;
//             8'b11101010: power = 8'd22;
//             8'b11101011: power = 8'd235;
//             8'b11101100: power = 8'd122;
//             8'b11101101: power = 8'd117;
//             8'b11101110: power = 8'd44;
//             8'b11101111: power = 8'd215;
//             8'b11110000: power = 8'd79;
//             8'b11110001: power = 8'd174;
//             8'b11110010: power = 8'd213;
//             8'b11110011: power = 8'd233;
//             8'b11110100: power = 8'd230;
//             8'b11110101: power = 8'd231;
//             8'b11110110: power = 8'd173;
//             8'b11110111: power = 8'd232;
//             8'b11111000: power = 8'd116;
//             8'b11111001: power = 8'd214;
//             8'b11111010: power = 8'd244;
//             8'b11111011: power = 8'd234;
//             8'b11111100: power = 8'd168;
//             8'b11111101: power = 8'd80;
//             8'b11111110: power = 8'd88;
//             8'b11111111: power = 8'd175;
//         endcase
//     end
// endmodule


// // Convert Galois field number from power representation 
// // to poly representation
// module gf8_power2poly(
//     input      [7:0] power,
//     output reg [7:0] poly
//     );

//     always @(*) begin
//         case(power)
//             8'd0: poly = 8'b00000001;
//             8'd1: poly = 8'b00000010;
//             8'd2: poly = 8'b00000100;
//             8'd3: poly = 8'b00001000;
//             8'd4: poly = 8'b00010000;
//             8'd5: poly = 8'b00100000;
//             8'd6: poly = 8'b01000000;
//             8'd7: poly = 8'b10000000;
//             8'd8: poly = 8'b00011101;
//             8'd9: poly = 8'b00111010;
//             8'd10: poly = 8'b01110100;
//             8'd11: poly = 8'b11101000;
//             8'd12: poly = 8'b11001101;
//             8'd13: poly = 8'b10000111;
//             8'd14: poly = 8'b00010011;
//             8'd15: poly = 8'b00100110;
//             8'd16: poly = 8'b01001100;
//             8'd17: poly = 8'b10011000;
//             8'd18: poly = 8'b00101101;
//             8'd19: poly = 8'b01011010;
//             8'd20: poly = 8'b10110100;
//             8'd21: poly = 8'b01110101;
//             8'd22: poly = 8'b11101010;
//             8'd23: poly = 8'b11001001;
//             8'd24: poly = 8'b10001111;
//             8'd25: poly = 8'b00000011;
//             8'd26: poly = 8'b00000110;
//             8'd27: poly = 8'b00001100;
//             8'd28: poly = 8'b00011000;
//             8'd29: poly = 8'b00110000;
//             8'd30: poly = 8'b01100000;
//             8'd31: poly = 8'b11000000;
//             8'd32: poly = 8'b10011101;
//             8'd33: poly = 8'b00100111;
//             8'd34: poly = 8'b01001110;
//             8'd35: poly = 8'b10011100;
//             8'd36: poly = 8'b00100101;
//             8'd37: poly = 8'b01001010;
//             8'd38: poly = 8'b10010100;
//             8'd39: poly = 8'b00110101;
//             8'd40: poly = 8'b01101010;
//             8'd41: poly = 8'b11010100;
//             8'd42: poly = 8'b10110101;
//             8'd43: poly = 8'b01110111;
//             8'd44: poly = 8'b11101110;
//             8'd45: poly = 8'b11000001;
//             8'd46: poly = 8'b10011111;
//             8'd47: poly = 8'b00100011;
//             8'd48: poly = 8'b01000110;
//             8'd49: poly = 8'b10001100;
//             8'd50: poly = 8'b00000101;
//             8'd51: poly = 8'b00001010;
//             8'd52: poly = 8'b00010100;
//             8'd53: poly = 8'b00101000;
//             8'd54: poly = 8'b01010000;
//             8'd55: poly = 8'b10100000;
//             8'd56: poly = 8'b01011101;
//             8'd57: poly = 8'b10111010;
//             8'd58: poly = 8'b01101001;
//             8'd59: poly = 8'b11010010;
//             8'd60: poly = 8'b10111001;
//             8'd61: poly = 8'b01101111;
//             8'd62: poly = 8'b11011110;
//             8'd63: poly = 8'b10100001;
//             8'd64: poly = 8'b01011111;
//             8'd65: poly = 8'b10111110;
//             8'd66: poly = 8'b01100001;
//             8'd67: poly = 8'b11000010;
//             8'd68: poly = 8'b10011001;
//             8'd69: poly = 8'b00101111;
//             8'd70: poly = 8'b01011110;
//             8'd71: poly = 8'b10111100;
//             8'd72: poly = 8'b01100101;
//             8'd73: poly = 8'b11001010;
//             8'd74: poly = 8'b10001001;
//             8'd75: poly = 8'b00001111;
//             8'd76: poly = 8'b00011110;
//             8'd77: poly = 8'b00111100;
//             8'd78: poly = 8'b01111000;
//             8'd79: poly = 8'b11110000;
//             8'd80: poly = 8'b11111101;
//             8'd81: poly = 8'b11100111;
//             8'd82: poly = 8'b11010011;
//             8'd83: poly = 8'b10111011;
//             8'd84: poly = 8'b01101011;
//             8'd85: poly = 8'b11010110;
//             8'd86: poly = 8'b10110001;
//             8'd87: poly = 8'b01111111;
//             8'd88: poly = 8'b11111110;
//             8'd89: poly = 8'b11100001;
//             8'd90: poly = 8'b11011111;
//             8'd91: poly = 8'b10100011;
//             8'd92: poly = 8'b01011011;
//             8'd93: poly = 8'b10110110;
//             8'd94: poly = 8'b01110001;
//             8'd95: poly = 8'b11100010;
//             8'd96: poly = 8'b11011001;
//             8'd97: poly = 8'b10101111;
//             8'd98: poly = 8'b01000011;
//             8'd99: poly = 8'b10000110;
//             8'd100: poly = 8'b00010001;
//             8'd101: poly = 8'b00100010;
//             8'd102: poly = 8'b01000100;
//             8'd103: poly = 8'b10001000;
//             8'd104: poly = 8'b00001101;
//             8'd105: poly = 8'b00011010;
//             8'd106: poly = 8'b00110100;
//             8'd107: poly = 8'b01101000;
//             8'd108: poly = 8'b11010000;
//             8'd109: poly = 8'b10111101;
//             8'd110: poly = 8'b01100111;
//             8'd111: poly = 8'b11001110;
//             8'd112: poly = 8'b10000001;
//             8'd113: poly = 8'b00011111;
//             8'd114: poly = 8'b00111110;
//             8'd115: poly = 8'b01111100;
//             8'd116: poly = 8'b11111000;
//             8'd117: poly = 8'b11101101;
//             8'd118: poly = 8'b11000111;
//             8'd119: poly = 8'b10010011;
//             8'd120: poly = 8'b00111011;
//             8'd121: poly = 8'b01110110;
//             8'd122: poly = 8'b11101100;
//             8'd123: poly = 8'b11000101;
//             8'd124: poly = 8'b10010111;
//             8'd125: poly = 8'b00110011;
//             8'd126: poly = 8'b01100110;
//             8'd127: poly = 8'b11001100;
//             8'd128: poly = 8'b10000101;
//             8'd129: poly = 8'b00010111;
//             8'd130: poly = 8'b00101110;
//             8'd131: poly = 8'b01011100;
//             8'd132: poly = 8'b10111000;
//             8'd133: poly = 8'b01101101;
//             8'd134: poly = 8'b11011010;
//             8'd135: poly = 8'b10101001;
//             8'd136: poly = 8'b01001111;
//             8'd137: poly = 8'b10011110;
//             8'd138: poly = 8'b00100001;
//             8'd139: poly = 8'b01000010;
//             8'd140: poly = 8'b10000100;
//             8'd141: poly = 8'b00010101;
//             8'd142: poly = 8'b00101010;
//             8'd143: poly = 8'b01010100;
//             8'd144: poly = 8'b10101000;
//             8'd145: poly = 8'b01001101;
//             8'd146: poly = 8'b10011010;
//             8'd147: poly = 8'b00101001;
//             8'd148: poly = 8'b01010010;
//             8'd149: poly = 8'b10100100;
//             8'd150: poly = 8'b01010101;
//             8'd151: poly = 8'b10101010;
//             8'd152: poly = 8'b01001001;
//             8'd153: poly = 8'b10010010;
//             8'd154: poly = 8'b00111001;
//             8'd155: poly = 8'b01110010;
//             8'd156: poly = 8'b11100100;
//             8'd157: poly = 8'b11010101;
//             8'd158: poly = 8'b10110111;
//             8'd159: poly = 8'b01110011;
//             8'd160: poly = 8'b11100110;
//             8'd161: poly = 8'b11010001;
//             8'd162: poly = 8'b10111111;
//             8'd163: poly = 8'b01100011;
//             8'd164: poly = 8'b11000110;
//             8'd165: poly = 8'b10010001;
//             8'd166: poly = 8'b00111111;
//             8'd167: poly = 8'b01111110;
//             8'd168: poly = 8'b11111100;
//             8'd169: poly = 8'b11100101;
//             8'd170: poly = 8'b11010111;
//             8'd171: poly = 8'b10110011;
//             8'd172: poly = 8'b01111011;
//             8'd173: poly = 8'b11110110;
//             8'd174: poly = 8'b11110001;
//             8'd175: poly = 8'b11111111;
//             8'd176: poly = 8'b11100011;
//             8'd177: poly = 8'b11011011;
//             8'd178: poly = 8'b10101011;
//             8'd179: poly = 8'b01001011;
//             8'd180: poly = 8'b10010110;
//             8'd181: poly = 8'b00110001;
//             8'd182: poly = 8'b01100010;
//             8'd183: poly = 8'b11000100;
//             8'd184: poly = 8'b10010101;
//             8'd185: poly = 8'b00110111;
//             8'd186: poly = 8'b01101110;
//             8'd187: poly = 8'b11011100;
//             8'd188: poly = 8'b10100101;
//             8'd189: poly = 8'b01010111;
//             8'd190: poly = 8'b10101110;
//             8'd191: poly = 8'b01000001;
//             8'd192: poly = 8'b10000010;
//             8'd193: poly = 8'b00011001;
//             8'd194: poly = 8'b00110010;
//             8'd195: poly = 8'b01100100;
//             8'd196: poly = 8'b11001000;
//             8'd197: poly = 8'b10001101;
//             8'd198: poly = 8'b00000111;
//             8'd199: poly = 8'b00001110;
//             8'd200: poly = 8'b00011100;
//             8'd201: poly = 8'b00111000;
//             8'd202: poly = 8'b01110000;
//             8'd203: poly = 8'b11100000;
//             8'd204: poly = 8'b11011101;
//             8'd205: poly = 8'b10100111;
//             8'd206: poly = 8'b01010011;
//             8'd207: poly = 8'b10100110;
//             8'd208: poly = 8'b01010001;
//             8'd209: poly = 8'b10100010;
//             8'd210: poly = 8'b01011001;
//             8'd211: poly = 8'b10110010;
//             8'd212: poly = 8'b01111001;
//             8'd213: poly = 8'b11110010;
//             8'd214: poly = 8'b11111001;
//             8'd215: poly = 8'b11101111;
//             8'd216: poly = 8'b11000011;
//             8'd217: poly = 8'b10011011;
//             8'd218: poly = 8'b00101011;
//             8'd219: poly = 8'b01010110;
//             8'd220: poly = 8'b10101100;
//             8'd221: poly = 8'b01000101;
//             8'd222: poly = 8'b10001010;
//             8'd223: poly = 8'b00001001;
//             8'd224: poly = 8'b00010010;
//             8'd225: poly = 8'b00100100;
//             8'd226: poly = 8'b01001000;
//             8'd227: poly = 8'b10010000;
//             8'd228: poly = 8'b00111101;
//             8'd229: poly = 8'b01111010;
//             8'd230: poly = 8'b11110100;
//             8'd231: poly = 8'b11110101;
//             8'd232: poly = 8'b11110111;
//             8'd233: poly = 8'b11110011;
//             8'd234: poly = 8'b11111011;
//             8'd235: poly = 8'b11101011;
//             8'd236: poly = 8'b11001011;
//             8'd237: poly = 8'b10001011;
//             8'd238: poly = 8'b00001011;
//             8'd239: poly = 8'b00010110;
//             8'd240: poly = 8'b00101100;
//             8'd241: poly = 8'b01011000;
//             8'd242: poly = 8'b10110000;
//             8'd243: poly = 8'b01111101;
//             8'd244: poly = 8'b11111010;
//             8'd245: poly = 8'b11101001;
//             8'd246: poly = 8'b11001111;
//             8'd247: poly = 8'b10000011;
//             8'd248: poly = 8'b00011011;
//             8'd249: poly = 8'b00110110;
//             8'd250: poly = 8'b01101100;
//             8'd251: poly = 8'b11011000;
//             8'd252: poly = 8'b10101101;
//             8'd253: poly = 8'b01000111;
//             8'd254: poly = 8'b10001110;
//             8'd255: poly = 8'b00000000;
//         endcase
//     end
// endmodule


// // Polynomial multiplication of 2 GF numbers of the same order
// // Modulo reduction is not included
// //
// // XORs: 0
// // ANDs: 0
// module gf8_poly_ab(
//     input      [7:0] poly_a,
//     input      [7:0] poly_b,
//     output     [14:0] poly_out
//     );

//     assign poly_out[0] = poly_a[0] & poly_b[0];
//     assign poly_out[1] = poly_a[0] & poly_b[1] ^ poly_a[1] & poly_b[0];
//     assign poly_out[2] = poly_a[0] & poly_b[2] ^ poly_a[1] & poly_b[1] ^ poly_a[2] & poly_b[0];
//     assign poly_out[3] = poly_a[0] & poly_b[3] ^ poly_a[1] & poly_b[2] ^ poly_a[2] & poly_b[1] ^ poly_a[3] & poly_b[0];
//     assign poly_out[4] = poly_a[0] & poly_b[4] ^ poly_a[1] & poly_b[3] ^ poly_a[2] & poly_b[2] ^ poly_a[3] & poly_b[1] ^ poly_a[4] & poly_b[0];
//     assign poly_out[5] = poly_a[0] & poly_b[5] ^ poly_a[1] & poly_b[4] ^ poly_a[2] & poly_b[3] ^ poly_a[3] & poly_b[2] ^ poly_a[4] & poly_b[1] ^ poly_a[5] & poly_b[0];
//     assign poly_out[6] = poly_a[0] & poly_b[6] ^ poly_a[1] & poly_b[5] ^ poly_a[2] & poly_b[4] ^ poly_a[3] & poly_b[3] ^ poly_a[4] & poly_b[2] ^ poly_a[5] & poly_b[1] ^ poly_a[6] & poly_b[0];
//     assign poly_out[7] = poly_a[0] & poly_b[7] ^ poly_a[1] & poly_b[6] ^ poly_a[2] & poly_b[5] ^ poly_a[3] & poly_b[4] ^ poly_a[4] & poly_b[3] ^ poly_a[5] & poly_b[2] ^ poly_a[6] & poly_b[1] ^ poly_a[7] & poly_b[0];
//     assign poly_out[8] = poly_a[1] & poly_b[7] ^ poly_a[2] & poly_b[6] ^ poly_a[3] & poly_b[5] ^ poly_a[4] & poly_b[4] ^ poly_a[5] & poly_b[3] ^ poly_a[6] & poly_b[2] ^ poly_a[7] & poly_b[1];
//     assign poly_out[9] = poly_a[2] & poly_b[7] ^ poly_a[3] & poly_b[6] ^ poly_a[4] & poly_b[5] ^ poly_a[5] & poly_b[4] ^ poly_a[6] & poly_b[3] ^ poly_a[7] & poly_b[2];
//     assign poly_out[10] = poly_a[3] & poly_b[7] ^ poly_a[4] & poly_b[6] ^ poly_a[5] & poly_b[5] ^ poly_a[6] & poly_b[4] ^ poly_a[7] & poly_b[3];
//     assign poly_out[11] = poly_a[4] & poly_b[7] ^ poly_a[5] & poly_b[6] ^ poly_a[6] & poly_b[5] ^ poly_a[7] & poly_b[4];
//     assign poly_out[12] = poly_a[5] & poly_b[7] ^ poly_a[6] & poly_b[6] ^ poly_a[7] & poly_b[5];
//     assign poly_out[13] = poly_a[6] & poly_b[7] ^ poly_a[7] & poly_b[6];
//     assign poly_out[14] = poly_a[7] & poly_b[7];
// endmodule

// // Modulo reduction by primitive polynomial of a polynomial that was the result of a 
// // poly_mult of 2 GF numbers
// //
// // XORs: 28
// // ANDs: 0
// module gf8_poly_mod(
//     input      [14:0] poly_in,
//     output     [7:0] poly_out
//     );

//     wire [14:0] d = poly_in;
//     wire [8:0] p = 'h11d;

//     wire r_1_13 = d[13];
//     wire r_1_12 = d[12];
//     wire r_1_11 = d[11];
//     wire r_1_10 = (d[10] ^ d[14]);
//     wire r_1_9 = (d[9] ^ d[14]);
//     wire r_1_8 = (d[8] ^ d[14]);
//     wire r_1_7 = d[7];
//     wire r_1_6 = (d[6] ^ d[14]);
//     wire r_2_12 = r_1_12;
//     wire r_2_11 = r_1_11;
//     wire r_2_10 = r_1_10;
//     wire r_2_9 = (r_1_9 ^ r_1_13);
//     wire r_2_8 = (r_1_8 ^ r_1_13);
//     wire r_2_7 = (r_1_7 ^ r_1_13);
//     wire r_2_6 = r_1_6;
//     wire r_2_5 = (d[5] ^ r_1_13);
//     wire r_3_11 = r_2_11;
//     wire r_3_10 = r_2_10;
//     wire r_3_9 = r_2_9;
//     wire r_3_8 = (r_2_8 ^ r_2_12);
//     wire r_3_7 = (r_2_7 ^ r_2_12);
//     wire r_3_6 = (r_2_6 ^ r_2_12);
//     wire r_3_5 = r_2_5;
//     wire r_3_4 = (d[4] ^ r_2_12);
//     wire r_4_10 = r_3_10;
//     wire r_4_9 = r_3_9;
//     wire r_4_8 = r_3_8;
//     wire r_4_7 = (r_3_7 ^ r_3_11);
//     wire r_4_6 = (r_3_6 ^ r_3_11);
//     wire r_4_5 = (r_3_5 ^ r_3_11);
//     wire r_4_4 = r_3_4;
//     wire r_4_3 = (d[3] ^ r_3_11);
//     wire r_5_9 = r_4_9;
//     wire r_5_8 = r_4_8;
//     wire r_5_7 = r_4_7;
//     wire r_5_6 = (r_4_6 ^ r_4_10);
//     wire r_5_5 = (r_4_5 ^ r_4_10);
//     wire r_5_4 = (r_4_4 ^ r_4_10);
//     wire r_5_3 = r_4_3;
//     wire r_5_2 = (d[2] ^ r_4_10);
//     wire r_6_8 = r_5_8;
//     wire r_6_7 = r_5_7;
//     wire r_6_6 = r_5_6;
//     wire r_6_5 = (r_5_5 ^ r_5_9);
//     wire r_6_4 = (r_5_4 ^ r_5_9);
//     wire r_6_3 = (r_5_3 ^ r_5_9);
//     wire r_6_2 = r_5_2;
//     wire r_6_1 = (d[1] ^ r_5_9);
//     wire r_7_7 = r_6_7;
//     wire r_7_6 = r_6_6;
//     wire r_7_5 = r_6_5;
//     wire r_7_4 = (r_6_4 ^ r_6_8);
//     wire r_7_3 = (r_6_3 ^ r_6_8);
//     wire r_7_2 = (r_6_2 ^ r_6_8);
//     wire r_7_1 = r_6_1;
//     wire r_7_0 = (d[0] ^ r_6_8);

//     assign poly_out = {r_7_7,r_7_6,r_7_5,r_7_4,r_7_3,r_7_2,r_7_1,r_7_0};
// endmodule

// // Traditional GF multiplier
// module gf8_poly_mult(
//     input      [7:0] poly_a,
//     input      [7:0] poly_b,
//     output     [7:0] poly_out
//     );

//     wire [14:0] poly_ab;

//     gf8_poly_ab u_gf_poly_ab(
//         poly_a, 
//         poly_b,
//         poly_ab
//     );

//     gf8_poly_mod u_gf_poly_mod(
//         poly_ab,
//         poly_out
//     );

// endmodule


// Mastrovito GF multiplier
//
// XORs: 77
// ANDs: 64
module gf8_poly_mult_mastrovito(
    input      [7:0] poly_a,
    input      [7:0] poly_b,
    output     [7:0] poly_out
    );

    wire [7:0] a = poly_a;
    wire [7:0] b = poly_b;
    wire [8:0] p = 'h11d;

    wire m_1_1 = a[0];
    wire m_1_2 = (a[1] ^ a[7]);
    wire m_1_3 = (a[2] ^ a[7]);
    wire m_1_4 = (a[3] ^ a[7]);
    wire m_1_5 = a[4];
    wire m_1_6 = a[5];
    wire m_1_7 = a[6];
    wire m_2_1 = a[7];
    wire m_2_2 = (m_1_1 ^ m_1_7);
    wire m_2_3 = (m_1_2 ^ m_1_7);
    wire m_2_4 = (m_1_3 ^ m_1_7);
    wire m_2_5 = m_1_4;
    wire m_2_6 = m_1_5;
    wire m_2_7 = m_1_6;
    wire m_3_1 = m_1_7;
    wire m_3_2 = (m_2_1 ^ m_2_7);
    wire m_3_3 = (m_2_2 ^ m_2_7);
    wire m_3_4 = (m_2_3 ^ m_2_7);
    wire m_3_5 = m_2_4;
    wire m_3_6 = m_2_5;
    wire m_3_7 = m_2_6;
    wire m_4_1 = m_2_7;
    wire m_4_2 = (m_3_1 ^ m_3_7);
    wire m_4_3 = (m_3_2 ^ m_3_7);
    wire m_4_4 = (m_3_3 ^ m_3_7);
    wire m_4_5 = m_3_4;
    wire m_4_6 = m_3_5;
    wire m_4_7 = m_3_6;
    wire m_5_1 = m_3_7;
    wire m_5_2 = (m_4_1 ^ m_4_7);
    wire m_5_3 = (m_4_2 ^ m_4_7);
    wire m_5_4 = (m_4_3 ^ m_4_7);
    wire m_5_5 = m_4_4;
    wire m_5_6 = m_4_5;
    wire m_5_7 = m_4_6;
    wire m_6_1 = m_4_7;
    wire m_6_2 = (m_5_1 ^ m_5_7);
    wire m_6_3 = (m_5_2 ^ m_5_7);
    wire m_6_4 = (m_5_3 ^ m_5_7);
    wire m_6_5 = m_5_4;
    wire m_6_6 = m_5_5;
    wire m_6_7 = m_5_6;
    wire m_7_1 = m_5_7;
    wire m_7_2 = (m_6_1 ^ m_6_7);
    wire m_7_3 = (m_6_2 ^ m_6_7);
    wire m_7_4 = (m_6_3 ^ m_6_7);
    wire m_7_5 = m_6_4;
    wire m_7_6 = m_6_5;
    wire m_7_7 = m_6_6;

    assign poly_out[0] = (a[0] & b[0]) ^ (a[7] & b[1]) ^ (m_1_7 & b[2]) ^ (m_2_7 & b[3]) ^ (m_3_7 & b[4]) ^ (m_4_7 & b[5]) ^ (m_5_7 & b[6]) ^ (m_6_7 & b[7]);
    assign poly_out[1] = (a[1] & b[0]) ^ (m_1_1 & b[1]) ^ (m_2_1 & b[2]) ^ (m_3_1 & b[3]) ^ (m_4_1 & b[4]) ^ (m_5_1 & b[5]) ^ (m_6_1 & b[6]) ^ (m_7_1 & b[7]);
    assign poly_out[2] = (a[2] & b[0]) ^ (m_1_2 & b[1]) ^ (m_2_2 & b[2]) ^ (m_3_2 & b[3]) ^ (m_4_2 & b[4]) ^ (m_5_2 & b[5]) ^ (m_6_2 & b[6]) ^ (m_7_2 & b[7]);
    assign poly_out[3] = (a[3] & b[0]) ^ (m_1_3 & b[1]) ^ (m_2_3 & b[2]) ^ (m_3_3 & b[3]) ^ (m_4_3 & b[4]) ^ (m_5_3 & b[5]) ^ (m_6_3 & b[6]) ^ (m_7_3 & b[7]);
    assign poly_out[4] = (a[4] & b[0]) ^ (m_1_4 & b[1]) ^ (m_2_4 & b[2]) ^ (m_3_4 & b[3]) ^ (m_4_4 & b[4]) ^ (m_5_4 & b[5]) ^ (m_6_4 & b[6]) ^ (m_7_4 & b[7]);
    assign poly_out[5] = (a[5] & b[0]) ^ (m_1_5 & b[1]) ^ (m_2_5 & b[2]) ^ (m_3_5 & b[3]) ^ (m_4_5 & b[4]) ^ (m_5_5 & b[5]) ^ (m_6_5 & b[6]) ^ (m_7_5 & b[7]);
    assign poly_out[6] = (a[6] & b[0]) ^ (m_1_6 & b[1]) ^ (m_2_6 & b[2]) ^ (m_3_6 & b[3]) ^ (m_4_6 & b[4]) ^ (m_5_6 & b[5]) ^ (m_6_6 & b[6]) ^ (m_7_6 & b[7]);
    assign poly_out[7] = (a[7] & b[0]) ^ (m_1_7 & b[1]) ^ (m_2_7 & b[2]) ^ (m_3_7 & b[3]) ^ (m_4_7 & b[4]) ^ (m_5_7 & b[5]) ^ (m_6_7 & b[6]) ^ (m_7_7 & b[7]);
endmodule

// module gf8_inverse(
//     input      [7:0] poly,
//     output     [7:0] inverse
//     );
//     wire [7:0]power;
//     wire [7:0] inv_power;
//     gf8_poly2power u_pwr(
//         .poly(poly),
//         .power(power)
//     );
//     assign inv_power = (power == 8'b0) ? 8'd0 : (8'd255 - power);
//     gf8_power2poly u_poly(
//         .power(inv_power),
//         .poly(inverse)
//     );
// endmodule


// // ============================================================================
// // Module: GF(2^8) Squarer
// // Polynomial: P(x) = 1 + x^2 + x^3 + x^4 + x^8
// // Operation: Out = In^2 mod P(x)
// // Logic: Derived by reducing x^8, x^10, x^12, x^14
// // ============================================================================
// module gf8_sq_poly (
//     input  wire [7:0] in,
//     output wire [7:0] out
// );
//     // Reduction Logic based on P(x) = 1 + x^2 + x^3 + x^4 + x^8
//     // Computed manually:
//     // out[0] corresponds to x^0 term
//     // out[7] corresponds to x^7 term
    
//     assign out[0] = in[0] ^ in[4] ^ in[6] ^ in[7];
//     assign out[1] = in[7];
//     assign out[2] = in[1] ^ in[4] ^ in[5] ^ in[6];
//     assign out[3] = in[4] ^ in[6];
//     assign out[4] = in[2] ^ in[4] ^ in[5] ^ in[7];
//     assign out[5] = in[5];
//     assign out[6] = in[3] ^ in[5] ^ in[6];
//     assign out[7] = in[6];

// endmodule

// // 輔助模組：直接算出 In^(2^N)
// // 這全是 XOR 邏輯，延遲極低
// module gf8_multi_sq #(
//     parameter N = 1 // default square once
// ) (
//     input  wire [7:0] in,
//     output wire [7:0] out
// );
//     wire [7:0] stages [N:0];
//     assign stages[0] = in;

//     genvar i;
//     generate
//         for (i = 0; i < N; i = i + 1) begin : gen_sq
//             gf8_sq_poly u_sq (
//                 .in (stages[i]),
//                 .out(stages[i+1])
//             );
//         end
//     endgenerate

//     assign out = stages[N];
// endmodule

// module gf8_inv_poly (
//     input  wire [7:0] poly,
//     output wire [7:0] inverse
// );

//     // ===============================================================
//     // Optimization Strategy: Itoh-Tsujii Algorithm (Chain for 7 ones)
//     // Target: poly^254
//     // Path: 1 -> 3 -> 7 -> 63 -> 127 -> 254
//     // Multiplier Depth: 4 (Reduced from 6)
//     // ===============================================================

//     // Intermediate signals
//     wire [7:0] p2;      // poly^2
//     wire [7:0] p3;      // poly^3
//     wire [7:0] p6, p7;  // poly^6, poly^7
//     wire [7:0] p56, p63;// poly^56, poly^63
//     wire [7:0] p126, p127; // poly^126, poly^127
//     wire [7:0] p254;    // poly^254 (Result)

//     // ------------------------------------------------
//     // Step 1: Form poly^3 (2 ones)
//     // Logic: p3 = p2 * poly
//     // ------------------------------------------------
//     gf8_sq_poly sq_u1 (.in(poly), .out(p2));

//     gf8_poly_mult_mastrovito mult_u1 (
//         .poly_a  (p2),
//         .poly_b  (poly),
//         .poly_out(p3)
//     );

//     // ------------------------------------------------
//     // Step 2: Form poly^7 (3 ones)
//     // Logic: p7 = p6 * poly
//     //        p6 = (p3)^2
//     // ------------------------------------------------
//     gf8_sq_poly sq_u2 (.in(p3), .out(p6));

//     gf8_poly_mult_mastrovito mult_u2 (
//         .poly_a  (p6),
//         .poly_b  (poly),
//         .poly_out(p7)
//     );

//     // ------------------------------------------------
//     // Step 3: Form poly^63 (6 ones) - THE BIG JUMP
//     // Logic: p63 = p56 * p7
//     //        p56 = (p7)^8  <-- Requires x^8 (3 squarers)
//     // ------------------------------------------------
    
//     // Calculate p7^8 (which is (x^7)^(2^3))
//     gf8_multi_sq #(.N(3)) sq_pow8 (
//         .in (p7),
//         .out(p56)
//     );

//     gf8_poly_mult_mastrovito mult_u3 (
//         .poly_a  (p56),
//         .poly_b  (p7),
//         .poly_out(p63)
//     );

//     // ------------------------------------------------
//     // Step 4: Form poly^127 (7 ones)
//     // Logic: p127 = p126 * poly
//     //        p126 = (p63)^2
//     // ------------------------------------------------
//     gf8_sq_poly sq_u3 (.in(p63), .out(p126));

//     gf8_poly_mult_mastrovito mult_u4 (
//         .poly_a  (p126),
//         .poly_b  (poly),
//         .poly_out(p127)
//     );

//     // ------------------------------------------------
//     // Final Step: Form poly^254
//     // Logic: p254 = (p127)^2
//     // ------------------------------------------------
//     gf8_sq_poly sq_u4 (.in(p127), .out(p254));

//     assign inverse = p254;

// endmodule

module gf8_inv_poly (
    input  wire [7:0] poly,
    output reg  [7:0] inverse
);

    // GF(2^8) Inverse Lookup Table
    // Polynomial: P(x) = 1 + x^2 + x^3 + x^4 + x^8 (0x11D)
    // Size: 256 entries x 8 bits
    // Implementation: Synthesizer will likely infer a ROM or optimized Logic
    
    always @(*) begin
        case (poly)
            // =========================================================
            // PASTE THE PYTHON OUTPUT HERE
            // =========================================================
             8'h00: inverse = 8'h00;
            8'h01: inverse = 8'h01;
            8'h02: inverse = 8'h8e;
            8'h03: inverse = 8'hf4;
            8'h04: inverse = 8'h47;
            8'h05: inverse = 8'ha7;
            8'h06: inverse = 8'h7a;
            8'h07: inverse = 8'hba;
            8'h08: inverse = 8'had;
            8'h09: inverse = 8'h9d;
            8'h0a: inverse = 8'hdd;
            8'h0b: inverse = 8'h98;
            8'h0c: inverse = 8'h3d;
            8'h0d: inverse = 8'haa;
            8'h0e: inverse = 8'h5d;
            8'h0f: inverse = 8'h96;
            8'h10: inverse = 8'hd8;
            8'h11: inverse = 8'h72;
            8'h12: inverse = 8'hc0;
            8'h13: inverse = 8'h58;
            8'h14: inverse = 8'he0;
            8'h15: inverse = 8'h3e;
            8'h16: inverse = 8'h4c;
            8'h17: inverse = 8'h66;
            8'h18: inverse = 8'h90;
            8'h19: inverse = 8'hde;
            8'h1a: inverse = 8'h55;
            8'h1b: inverse = 8'h80;
            8'h1c: inverse = 8'ha0;
            8'h1d: inverse = 8'h83;
            8'h1e: inverse = 8'h4b;
            8'h1f: inverse = 8'h2a;
            8'h20: inverse = 8'h6c;
            8'h21: inverse = 8'hed;
            8'h22: inverse = 8'h39;
            8'h23: inverse = 8'h51;
            8'h24: inverse = 8'h60;
            8'h25: inverse = 8'h56;
            8'h26: inverse = 8'h2c;
            8'h27: inverse = 8'h8a;
            8'h28: inverse = 8'h70;
            8'h29: inverse = 8'hd0;
            8'h2a: inverse = 8'h1f;
            8'h2b: inverse = 8'h4a;
            8'h2c: inverse = 8'h26;
            8'h2d: inverse = 8'h8b;
            8'h2e: inverse = 8'h33;
            8'h2f: inverse = 8'h6e;
            8'h30: inverse = 8'h48;
            8'h31: inverse = 8'h89;
            8'h32: inverse = 8'h6f;
            8'h33: inverse = 8'h2e;
            8'h34: inverse = 8'ha4;
            8'h35: inverse = 8'hc3;
            8'h36: inverse = 8'h40;
            8'h37: inverse = 8'h5e;
            8'h38: inverse = 8'h50;
            8'h39: inverse = 8'h22;
            8'h3a: inverse = 8'hcf;
            8'h3b: inverse = 8'ha9;
            8'h3c: inverse = 8'hab;
            8'h3d: inverse = 8'h0c;
            8'h3e: inverse = 8'h15;
            8'h3f: inverse = 8'he1;
            8'h40: inverse = 8'h36;
            8'h41: inverse = 8'h5f;
            8'h42: inverse = 8'hf8;
            8'h43: inverse = 8'hd5;
            8'h44: inverse = 8'h92;
            8'h45: inverse = 8'h4e;
            8'h46: inverse = 8'ha6;
            8'h47: inverse = 8'h04;
            8'h48: inverse = 8'h30;
            8'h49: inverse = 8'h88;
            8'h4a: inverse = 8'h2b;
            8'h4b: inverse = 8'h1e;
            8'h4c: inverse = 8'h16;
            8'h4d: inverse = 8'h67;
            8'h4e: inverse = 8'h45;
            8'h4f: inverse = 8'h93;
            8'h50: inverse = 8'h38;
            8'h51: inverse = 8'h23;
            8'h52: inverse = 8'h68;
            8'h53: inverse = 8'h8c;
            8'h54: inverse = 8'h81;
            8'h55: inverse = 8'h1a;
            8'h56: inverse = 8'h25;
            8'h57: inverse = 8'h61;
            8'h58: inverse = 8'h13;
            8'h59: inverse = 8'hc1;
            8'h5a: inverse = 8'hcb;
            8'h5b: inverse = 8'h63;
            8'h5c: inverse = 8'h97;
            8'h5d: inverse = 8'h0e;
            8'h5e: inverse = 8'h37;
            8'h5f: inverse = 8'h41;
            8'h60: inverse = 8'h24;
            8'h61: inverse = 8'h57;
            8'h62: inverse = 8'hca;
            8'h63: inverse = 8'h5b;
            8'h64: inverse = 8'hb9;
            8'h65: inverse = 8'hc4;
            8'h66: inverse = 8'h17;
            8'h67: inverse = 8'h4d;
            8'h68: inverse = 8'h52;
            8'h69: inverse = 8'h8d;
            8'h6a: inverse = 8'hef;
            8'h6b: inverse = 8'hb3;
            8'h6c: inverse = 8'h20;
            8'h6d: inverse = 8'hec;
            8'h6e: inverse = 8'h2f;
            8'h6f: inverse = 8'h32;
            8'h70: inverse = 8'h28;
            8'h71: inverse = 8'hd1;
            8'h72: inverse = 8'h11;
            8'h73: inverse = 8'hd9;
            8'h74: inverse = 8'he9;
            8'h75: inverse = 8'hfb;
            8'h76: inverse = 8'hda;
            8'h77: inverse = 8'h79;
            8'h78: inverse = 8'hdb;
            8'h79: inverse = 8'h77;
            8'h7a: inverse = 8'h06;
            8'h7b: inverse = 8'hbb;
            8'h7c: inverse = 8'h84;
            8'h7d: inverse = 8'hcd;
            8'h7e: inverse = 8'hfe;
            8'h7f: inverse = 8'hfc;
            8'h80: inverse = 8'h1b;
            8'h81: inverse = 8'h54;
            8'h82: inverse = 8'ha1;
            8'h83: inverse = 8'h1d;
            8'h84: inverse = 8'h7c;
            8'h85: inverse = 8'hcc;
            8'h86: inverse = 8'he4;
            8'h87: inverse = 8'hb0;
            8'h88: inverse = 8'h49;
            8'h89: inverse = 8'h31;
            8'h8a: inverse = 8'h27;
            8'h8b: inverse = 8'h2d;
            8'h8c: inverse = 8'h53;
            8'h8d: inverse = 8'h69;
            8'h8e: inverse = 8'h02;
            8'h8f: inverse = 8'hf5;
            8'h90: inverse = 8'h18;
            8'h91: inverse = 8'hdf;
            8'h92: inverse = 8'h44;
            8'h93: inverse = 8'h4f;
            8'h94: inverse = 8'h9b;
            8'h95: inverse = 8'hbc;
            8'h96: inverse = 8'h0f;
            8'h97: inverse = 8'h5c;
            8'h98: inverse = 8'h0b;
            8'h99: inverse = 8'hdc;
            8'h9a: inverse = 8'hbd;
            8'h9b: inverse = 8'h94;
            8'h9c: inverse = 8'hac;
            8'h9d: inverse = 8'h09;
            8'h9e: inverse = 8'hc7;
            8'h9f: inverse = 8'ha2;
            8'ha0: inverse = 8'h1c;
            8'ha1: inverse = 8'h82;
            8'ha2: inverse = 8'h9f;
            8'ha3: inverse = 8'hc6;
            8'ha4: inverse = 8'h34;
            8'ha5: inverse = 8'hc2;
            8'ha6: inverse = 8'h46;
            8'ha7: inverse = 8'h05;
            8'ha8: inverse = 8'hce;
            8'ha9: inverse = 8'h3b;
            8'haa: inverse = 8'h0d;
            8'hab: inverse = 8'h3c;
            8'hac: inverse = 8'h9c;
            8'had: inverse = 8'h08;
            8'hae: inverse = 8'hbe;
            8'haf: inverse = 8'hb7;
            8'hb0: inverse = 8'h87;
            8'hb1: inverse = 8'he5;
            8'hb2: inverse = 8'hee;
            8'hb3: inverse = 8'h6b;
            8'hb4: inverse = 8'heb;
            8'hb5: inverse = 8'hf2;
            8'hb6: inverse = 8'hbf;
            8'hb7: inverse = 8'haf;
            8'hb8: inverse = 8'hc5;
            8'hb9: inverse = 8'h64;
            8'hba: inverse = 8'h07;
            8'hbb: inverse = 8'h7b;
            8'hbc: inverse = 8'h95;
            8'hbd: inverse = 8'h9a;
            8'hbe: inverse = 8'hae;
            8'hbf: inverse = 8'hb6;
            8'hc0: inverse = 8'h12;
            8'hc1: inverse = 8'h59;
            8'hc2: inverse = 8'ha5;
            8'hc3: inverse = 8'h35;
            8'hc4: inverse = 8'h65;
            8'hc5: inverse = 8'hb8;
            8'hc6: inverse = 8'ha3;
            8'hc7: inverse = 8'h9e;
            8'hc8: inverse = 8'hd2;
            8'hc9: inverse = 8'hf7;
            8'hca: inverse = 8'h62;
            8'hcb: inverse = 8'h5a;
            8'hcc: inverse = 8'h85;
            8'hcd: inverse = 8'h7d;
            8'hce: inverse = 8'ha8;
            8'hcf: inverse = 8'h3a;
            8'hd0: inverse = 8'h29;
            8'hd1: inverse = 8'h71;
            8'hd2: inverse = 8'hc8;
            8'hd3: inverse = 8'hf6;
            8'hd4: inverse = 8'hf9;
            8'hd5: inverse = 8'h43;
            8'hd6: inverse = 8'hd7;
            8'hd7: inverse = 8'hd6;
            8'hd8: inverse = 8'h10;
            8'hd9: inverse = 8'h73;
            8'hda: inverse = 8'h76;
            8'hdb: inverse = 8'h78;
            8'hdc: inverse = 8'h99;
            8'hdd: inverse = 8'h0a;
            8'hde: inverse = 8'h19;
            8'hdf: inverse = 8'h91;
            8'he0: inverse = 8'h14;
            8'he1: inverse = 8'h3f;
            8'he2: inverse = 8'he6;
            8'he3: inverse = 8'hf0;
            8'he4: inverse = 8'h86;
            8'he5: inverse = 8'hb1;
            8'he6: inverse = 8'he2;
            8'he7: inverse = 8'hf1;
            8'he8: inverse = 8'hfa;
            8'he9: inverse = 8'h74;
            8'hea: inverse = 8'hf3;
            8'heb: inverse = 8'hb4;
            8'hec: inverse = 8'h6d;
            8'hed: inverse = 8'h21;
            8'hee: inverse = 8'hb2;
            8'hef: inverse = 8'h6a;
            8'hf0: inverse = 8'he3;
            8'hf1: inverse = 8'he7;
            8'hf2: inverse = 8'hb5;
            8'hf3: inverse = 8'hea;
            8'hf4: inverse = 8'h03;
            8'hf5: inverse = 8'h8f;
            8'hf6: inverse = 8'hd3;
            8'hf7: inverse = 8'hc9;
            8'hf8: inverse = 8'h42;
            8'hf9: inverse = 8'hd4;
            8'hfa: inverse = 8'he8;
            8'hfb: inverse = 8'h75;
            8'hfc: inverse = 8'h7f;
            8'hfd: inverse = 8'hff;
            8'hfe: inverse = 8'h7e;
            8'hff: inverse = 8'hfd;

            default: inverse = 8'h00;
        endcase
    end

endmodule