`timescale 1ns/10ps
module IOTDF( clk, rst, in_en, iot_in, fn_sel, busy, valid, iot_out);
input          clk;
input          rst;
input          in_en;
input  [7:0]   iot_in;
input  [2:0]   fn_sel;
output         busy;
output         valid;
output [127:0] iot_out;

localparam F1 = 3'b001; // DES Encryption
localparam F2 = 3'b010; // DES Decryption
localparam F3 = 3'b011; // CRC_gen
localparam F4 = 3'b100; // Sorting

// reg [127:0] data_r, iot_out_r;
reg [127:0] iot_out_r;
reg valid_r;
reg [3:0] cur_data_cnt_cur;
wire [4:0] cur_data_cnt_nxt;
reg [6:0] total_data_cnt_cur;
wire [6:0] total_data_cnt_nxt;

assign cur_data_cnt_nxt = (in_en || total_data_cnt_cur > 0) ? cur_data_cnt_cur + 4'd1 : cur_data_cnt_cur;
assign total_data_cnt_nxt = (cur_data_cnt_nxt == 5'd16) ? total_data_cnt_cur + 1'b1 : total_data_cnt_cur;

// assign busy = (total_data_cnt_cur == 7'd64) ? 1'b1 : 1'b0;
wire DES_en = (fn_sel == F1 || fn_sel == F2) ? 1'b1 : 1'b0;
wire DES_exec_on = total_data_cnt_cur[0] & 1'b1;
assign busy = (DES_en && (((DES_exec_on) && cur_data_cnt_cur <= 4'd14) || ((total_data_cnt_cur[0] ^ 1'b1) && cur_data_cnt_cur == 4'd15))) ? 1'b1 : 1'b0;
assign valid = valid_r;
assign iot_out = iot_out_r;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    cur_data_cnt_cur <= 4'b0;
    total_data_cnt_cur <= 7'b0;
  end else begin
    cur_data_cnt_cur <= (cur_data_cnt_nxt >= 5'd16) ? 4'd0 : cur_data_cnt_nxt;
    total_data_cnt_cur <= total_data_cnt_nxt;
  end
end

// always @(posedge clk or posedge rst) begin
//   if (rst) begin
//     data_r <= 128'b0;
//   end else begin
//     if (in_en) begin
//       case (cur_data_cnt_cur)
//         4'd15:   data_r[127:120] <= iot_in;
//         4'd14:   data_r[119:112] <= iot_in;
//         4'd13:   data_r[111:104] <= iot_in;
//         4'd12:   data_r[103:96]  <= iot_in;
//         4'd11:   data_r[95:88]   <= iot_in;
//         4'd10:   data_r[87:80]   <= iot_in;
//         4'd9:    data_r[79:72]   <= iot_in;
//         4'd8:    data_r[71:64]   <= iot_in;
//         4'd7:    data_r[63:56]   <= iot_in;
//         4'd6:    data_r[55:48]   <= iot_in;
//         4'd5:    data_r[47:40]   <= iot_in;
//         4'd4:    data_r[39:32]   <= iot_in;
//         4'd3:    data_r[31:24]   <= iot_in;
//         4'd2:    data_r[23:16]   <= iot_in;
//         4'd1:     data_r[15:8]    <= iot_in;
//         4'd0:     data_r[7:0]     <= iot_in;
//         default:   data_r <= data_r;
//       endcase
//     end
//   end
// end



/* F1, F2 */
/* F1: DES Encryption, input_text_w is plain text and output_text_w is ciphertext */
/* F2: DES Decryption, input_text_w is ciphertext and output_text_w is plain text */
wire [63:0] main_key_w, input_text_w, output_text_w;

assign main_key_w = {iot_out_r[127:64]};

/* PC1 */
wire [55:0] cipher_key_w;
// wire [63:0] temp_key_w = iot_out_r[127:64];
// assign cipher_key_w = {temp_key_w[7], temp_key_w[15], temp_key_w[23], temp_key_w[31],
//                        temp_key_w[39], temp_key_w[47], temp_key_w[55], temp_key_w[63],
//                        temp_key_w[6], temp_key_w[14], temp_key_w[22], temp_key_w[30],
//                        temp_key_w[38], temp_key_w[46], temp_key_w[54], temp_key_w[62],
//                        temp_key_w[5], temp_key_w[13], temp_key_w[21], temp_key_w[29],
//                        temp_key_w[37], temp_key_w[45], temp_key_w[53], temp_key_w[61],
//                        temp_key_w[4], temp_key_w[12], temp_key_w[20], temp_key_w[28],
//                        temp_key_w[1], temp_key_w[9], temp_key_w[17], temp_key_w[25],
//                        temp_key_w[33], temp_key_w[41], temp_key_w[49], temp_key_w[57],
//                        temp_key_w[2], temp_key_w[10], temp_key_w[18], temp_key_w[26],
//                        temp_key_w[34], temp_key_w[42], temp_key_w[50], temp_key_w[58],
//                        temp_key_w[3], temp_key_w[11], temp_key_w[19], temp_key_w[27],
//                        temp_key_w[35], temp_key_w[43], temp_key_w[51], temp_key_w[59],
//                        temp_key_w[36], temp_key_w[44], temp_key_w[52], temp_key_w[60]};
assign cipher_key_w = {main_key_w[7], main_key_w[15], main_key_w[23], main_key_w[31],
                       main_key_w[39], main_key_w[47], main_key_w[55], main_key_w[63],
                       main_key_w[6], main_key_w[14], main_key_w[22], main_key_w[30],
                       main_key_w[38], main_key_w[46], main_key_w[54], main_key_w[62],
                       main_key_w[5], main_key_w[13], main_key_w[21], main_key_w[29],
                       main_key_w[37], main_key_w[45], main_key_w[53], main_key_w[61],
                       main_key_w[4], main_key_w[12], main_key_w[20], main_key_w[28],
                       main_key_w[1], main_key_w[9], main_key_w[17], main_key_w[25],
                       main_key_w[33], main_key_w[41], main_key_w[49], main_key_w[57],
                       main_key_w[2], main_key_w[10], main_key_w[18], main_key_w[26],
                       main_key_w[34], main_key_w[42], main_key_w[50], main_key_w[58],
                       main_key_w[3], main_key_w[11], main_key_w[19], main_key_w[27],
                       main_key_w[35], main_key_w[43], main_key_w[51], main_key_w[59],
                       main_key_w[36], main_key_w[44], main_key_w[52], main_key_w[60]};

wire [27:0] left_key_w[0:16], right_key_w[0:16];
// wire [27:0] left_key_w, right_key_w;
assign left_key_w[16] = cipher_key_w[55:28];
assign right_key_w[16] = cipher_key_w[27:0];
// wire [27:0] left_key, right_key;
// reg [4:0] left_shift_num, right_shift_num;
reg  [3:0] round_cnt_cur;
wire [3:0] round_cnt_nxt;

/* Shifting Rules: 1, 2, 9, 16 -> 1 shift; others -> 2 shifts */
/* Shifting Num: 1, 2, 4, 6, 8, 10, 12, 14, 15, 17, 19, 21, 23, 25, 27, 28(0) */
// always @(*) begin
//   case (cur_data_cnt_cur)
//     4'd0: begin
//       if (fn_sel == F1) begin
//         left_shift_num =  5'd1;
//         right_shift_num = 5'd27;
//       end else begin
//         left_shift_num = 5'd0;
//         right_shift_num = 5'd0;
//       end
//     end 
//     4'd1: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd2;
//         right_shift_num = 5'd26;
//       end else begin
//         left_shift_num = 5'd27;
//         right_shift_num = 5'd1;
//       end
//     end
//     4'd2: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd4;
//         right_shift_num = 5'd24;
//       end else begin
//         left_shift_num = 5'd25;
//         right_shift_num = 5'd3;
//       end
//     end
//     4'd3: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd6;
//         right_shift_num = 5'd22;
//       end else begin
//         left_shift_num = 5'd23;
//         right_shift_num = 5'd5;
//       end
//     end
//     4'd4: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd8;
//         right_shift_num = 5'd20;
//       end else begin
//         left_shift_num = 5'd21;
//         right_shift_num = 5'd7;
//       end
//     end
//     4'd5: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd10;
//         right_shift_num = 5'd18;
//       end else begin
//         left_shift_num = 5'd19;
//         right_shift_num = 5'd9;
//       end
//     end
//     4'd6: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd12;
//         right_shift_num = 5'd16;
//       end else begin
//         left_shift_num = 5'd17;
//         right_shift_num = 5'd11;
//       end
//     end
//     4'd7: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd14;
//         right_shift_num = 5'd14;
//       end else begin
//         left_shift_num = 5'd15;
//         right_shift_num = 5'd13;
//       end
//     end
//     4'd8: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd15;
//         right_shift_num = 5'd13;
//       end else begin
//         left_shift_num = 5'd14;
//         right_shift_num = 5'd14;
//       end
//     end
//     4'd9: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd17;
//         right_shift_num = 5'd11;
//       end else begin
//         left_shift_num = 5'd12;
//         right_shift_num = 5'd16;
//       end
//     end
//     4'd10: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd19;
//         right_shift_num = 5'd9;
//       end else begin
//         left_shift_num = 5'd10;
//         right_shift_num = 5'd18;
//       end
//     end
//     4'd11: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd21;
//         right_shift_num = 5'd7;
//       end else begin
//         left_shift_num = 5'd8;
//         right_shift_num = 5'd20;
//       end
//     end
//     4'd12: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd23;
//         right_shift_num = 5'd5;
//       end else begin
//         left_shift_num = 5'd6;
//         right_shift_num = 5'd22;
//       end
//     end
//     4'd13: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd25;
//         right_shift_num = 5'd3;
//       end else begin
//         left_shift_num = 5'd4;
//         right_shift_num = 5'd24;
//       end
//     end
//     4'd14: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd27;
//         right_shift_num = 5'd1;
//       end else begin
//         left_shift_num = 5'd2;
//         right_shift_num = 5'd26;
//       end
//     end
//     4'd15: begin
//       if (fn_sel == F1) begin
//         left_shift_num = 5'd0;
//         right_shift_num = 5'd0;
//       end else begin
//         left_shift_num = 5'd1;
//         right_shift_num = 5'd27;
//       end
//     end
//     default: begin
//       left_shift_num = 5'd0;
//       right_shift_num = 5'd0;
//     end
//   endcase
// end

// assign left_key = (left_key_w << left_shift_num) | (left_key_w >> (right_shift_num));
// assign right_key = (right_key_w << left_shift_num) | (right_key_w >> (right_shift_num));
genvar j;
// generate
//   for (j = 1; j <= 16; j = j + 1) begin : key_shift
//     if ( (j == 1) || (j == 2) || (j == 9) || (j == 16) ) begin
//       assign left_key_w[j] = {left_key_w[j-1][26:0], left_key_w[j-1][27]};
//       assign right_key_w[j] = {right_key_w[j-1][26:0], right_key_w[j-1][27]};
//     end else begin
//       assign left_key_w[j] = {left_key_w[j-1][25:0], left_key_w[j-1][27:26]};
//       assign right_key_w[j] = {right_key_w[j-1][25:0], right_key_w[j-1][27:26]};
//     end
//   end
// endgenerate
assign left_key_w[0]  = {left_key_w[16][26:0], left_key_w[16][27]};
assign right_key_w[0] = {right_key_w[16][26:0], right_key_w[16][27]};

assign left_key_w[1]  = {left_key_w[16][25:0], left_key_w[16][27:26]};
assign right_key_w[1] = {right_key_w[16][25:0], right_key_w[16][27:26]};

assign left_key_w[2]  = {left_key_w[16][23:0], left_key_w[16][27:24]};
assign right_key_w[2] = {right_key_w[16][23:0], right_key_w[16][27:24]};

assign left_key_w[3]  = {left_key_w[16][21:0], left_key_w[16][27:22]};
assign right_key_w[3] = {right_key_w[16][21:0], right_key_w[16][27:22]};

assign left_key_w[4]  = {left_key_w[16][19:0], left_key_w[16][27:20]};
assign right_key_w[4] = {right_key_w[16][19:0], right_key_w[16][27:20]};

assign left_key_w[5]  = {left_key_w[16][17:0], left_key_w[16][27:18]};
assign right_key_w[5] = {right_key_w[16][17:0], right_key_w[16][27:18]};

assign left_key_w[6]  = {left_key_w[16][15:0], left_key_w[16][27:16]};
assign right_key_w[6] = {right_key_w[16][15:0], right_key_w[16][27:16]};

assign left_key_w[7]  = {left_key_w[16][13:0], left_key_w[16][27:14]};
assign right_key_w[7] = {right_key_w[16][13:0], right_key_w[16][27:14]};

assign left_key_w[8]  = {left_key_w[16][12:0], left_key_w[16][27:13]};
assign right_key_w[8] = {right_key_w[16][12:0], right_key_w[16][27:13]};

assign left_key_w[9]  = {left_key_w[16][10:0], left_key_w[16][27:11]};
assign right_key_w[9] = {right_key_w[16][10:0], right_key_w[16][27:11]};

assign left_key_w[10]  = {left_key_w[16][8:0], left_key_w[16][27:9]};
assign right_key_w[10] = {right_key_w[16][8:0], right_key_w[16][27:9]};

assign left_key_w[11]  = {left_key_w[16][6:0], left_key_w[16][27:7]};
assign right_key_w[11] = {right_key_w[16][6:0], right_key_w[16][27:7]};

assign left_key_w[12]  = {left_key_w[16][4:0], left_key_w[16][27:5]};
assign right_key_w[12] = {right_key_w[16][4:0], right_key_w[16][27:5]};

assign left_key_w[13]  = {left_key_w[16][2:0], left_key_w[16][27:3]};
assign right_key_w[13] = {right_key_w[16][2:0], right_key_w[16][27:3]};

assign left_key_w[14]  = {left_key_w[16][0], left_key_w[16][27:1]};
assign right_key_w[14] = {right_key_w[16][0], right_key_w[16][27:1]};

assign left_key_w[15]  = left_key_w[16];
assign right_key_w[15] = right_key_w[16];

/* Decryption uses the round keys in reverse order */
// wire [47:0] round_key_w [0:15];
// generate
//   for (j = 0; j <= 15; j = j + 1) begin : key_pc2
//     assign round_key_w[j] = (fn_sel == F1)  ? pc2( {left_key_w[j+1], right_key_w[j+1]} ) : 
//                             (fn_sel == F2)  ? pc2( {left_key_w[16 - j], right_key_w[16 - j]} ) :
//                             48'b0;
//   end
// endgenerate
reg [47:0] round_key_w;
always @(*) begin
  if (fn_sel == F1) begin
    round_key_w = pc2( {left_key_w[round_cnt_cur], right_key_w[round_cnt_cur]} );
    // round_key_w = pc2( {left_key, right_key} );
  end else if (fn_sel == F2) begin
    round_key_w = pc2( {left_key_w[~round_cnt_cur], right_key_w[~round_cnt_cur]} );
    // round_key_w = pc2( {left_key, right_key} );
  end else begin
    round_key_w = 48'b0;
  end
end


assign input_text_w = {iot_out_r[63:0]};
// assign input_text_w = {data_r[63:0]};

wire [63:0] init_permute_w;
assign init_permute_w = {input_text_w[6], input_text_w[14], input_text_w[22], input_text_w[30],
                         input_text_w[38], input_text_w[46], input_text_w[54], input_text_w[62],
                         input_text_w[4], input_text_w[12], input_text_w[20], input_text_w[28],
                         input_text_w[36], input_text_w[44], input_text_w[52], input_text_w[60],
                         input_text_w[2], input_text_w[10], input_text_w[18], input_text_w[26],
                         input_text_w[34], input_text_w[42], input_text_w[50], input_text_w[58],
                         input_text_w[0], input_text_w[8], input_text_w[16], input_text_w[24],
                         input_text_w[32], input_text_w[40], input_text_w[48], input_text_w[56],
                         input_text_w[7], input_text_w[15], input_text_w[23], input_text_w[31],
                         input_text_w[39], input_text_w[47], input_text_w[55], input_text_w[63],
                         input_text_w[5], input_text_w[13], input_text_w[21], input_text_w[29],
                         input_text_w[37], input_text_w[45], input_text_w[53], input_text_w[61],
                         input_text_w[3], input_text_w[11], input_text_w[19], input_text_w[27],
                         input_text_w[35], input_text_w[43], input_text_w[51], input_text_w[59],
                         input_text_w[1], input_text_w[9], input_text_w[17], input_text_w[25],
                         input_text_w[33], input_text_w[41], input_text_w[49], input_text_w[57]};

wire [31:0] left_w [0:16], right_w [0:16];
wire [63:0] pre_output_w;
wire [63:0] pre_output_w_2;
wire [127:0] iot_out_w; /* use iot_out_r to temporarily store intermidiate result between each round */
wire [31:0] f_function_in_left_w, f_function_in_right_w, f_function_out_w;
wire [47:0] f_function_round_key_w;


assign round_cnt_nxt = (DES_en && (DES_exec_on)) ? round_cnt_cur + 1'b1 : 4'b0;
always @(posedge clk or posedge rst) begin
  if (rst) begin
    round_cnt_cur <= 4'b0;
  end else begin
    round_cnt_cur <= round_cnt_nxt;
  end
end

assign left_w[0] = init_permute_w[63:32];
assign right_w[0] = init_permute_w[31:0];

assign f_function_in_right_w = (round_cnt_cur == 4'd0) ? right_w[0] : iot_out_r[63:32];
assign f_function_in_left_w  = (round_cnt_cur == 4'd0) ? left_w[0]  : iot_out_r[31:0];
assign f_function_round_key_w = round_key_w;

assign iot_out_w[127:64] = iot_out_r[127:64];
f_function f_inst0 (
  .right (f_function_in_right_w),
  .round_key (f_function_round_key_w),
  .f_function_out ( f_function_out_w )
);
assign iot_out_w[63:32] = f_function_in_left_w ^ f_function_out_w;
assign iot_out_w[31:0]  = f_function_in_right_w;

assign pre_output_w = {iot_out_w[63:32], iot_out_w[31:0]};

// genvar k;
// generate
//   for (k = 1; k <= 15; k = k + 1) begin : des_rounds
//     assign left_w[k] = right_w[k-1];
//     assign right_w[k] = left_w[k-1] ^ f_function( right_w[k-1], round_key_w[k-1] );
//   end
// endgenerate
// assign right_w[16] = right_w[15];
// assign left_w[16] = left_w[15] ^ f_function( right_w[15], round_key_w[15] );

// assign pre_output_w_2 = {left_w[16], right_w[16]};

assign output_text_w = {pre_output_w[24], pre_output_w[56], pre_output_w[16], pre_output_w[48],
                        pre_output_w[8],  pre_output_w[40], pre_output_w[0],  pre_output_w[32],
                        pre_output_w[25], pre_output_w[57], pre_output_w[17], pre_output_w[49],
                        pre_output_w[9],  pre_output_w[41], pre_output_w[1],  pre_output_w[33],
                        pre_output_w[26], pre_output_w[58], pre_output_w[18], pre_output_w[50],
                        pre_output_w[10], pre_output_w[42], pre_output_w[2],  pre_output_w[34],
                        pre_output_w[27], pre_output_w[59], pre_output_w[19], pre_output_w[51],
                        pre_output_w[11], pre_output_w[43], pre_output_w[3],  pre_output_w[35],
                        pre_output_w[28], pre_output_w[60], pre_output_w[20], pre_output_w[52],
                        pre_output_w[12], pre_output_w[44], pre_output_w[4],  pre_output_w[36],
                        pre_output_w[29], pre_output_w[61], pre_output_w[21], pre_output_w[53],
                        pre_output_w[13], pre_output_w[45], pre_output_w[5],  pre_output_w[37],
                        pre_output_w[30], pre_output_w[62], pre_output_w[22], pre_output_w[54],
                        pre_output_w[14], pre_output_w[46], pre_output_w[6],  pre_output_w[38],
                        pre_output_w[31], pre_output_w[63], pre_output_w[23], pre_output_w[55],
                        pre_output_w[15], pre_output_w[47], pre_output_w[7],  pre_output_w[39]};

// wire [63:0] output_text_w_2;
// assign output_text_w_2 = {pre_output_w_2[24], pre_output_w_2[56], pre_output_w_2[16], pre_output_w_2[48],
//                         pre_output_w_2[8],  pre_output_w_2[40], pre_output_w_2[0],  pre_output_w_2[32],
//                         pre_output_w_2[25], pre_output_w_2[57], pre_output_w_2[17], pre_output_w_2[49],
//                         pre_output_w_2[9],  pre_output_w_2[41], pre_output_w_2[1],  pre_output_w_2[33],
//                         pre_output_w_2[26], pre_output_w_2[58], pre_output_w_2[18], pre_output_w_2[50],
//                         pre_output_w_2[10], pre_output_w_2[42], pre_output_w_2[2],  pre_output_w_2[34],
//                         pre_output_w_2[27], pre_output_w_2[59], pre_output_w_2[19], pre_output_w_2[51],
//                         pre_output_w_2[11], pre_output_w_2[43], pre_output_w_2[3],  pre_output_w_2[35],
//                         pre_output_w_2[28], pre_output_w_2[60], pre_output_w_2[20], pre_output_w_2[52],
//                         pre_output_w_2[12], pre_output_w_2[44], pre_output_w_2[4],  pre_output_w_2[36],
//                         pre_output_w_2[29], pre_output_w_2[61], pre_output_w_2[21], pre_output_w_2[53],
//                         pre_output_w_2[13], pre_output_w_2[45], pre_output_w_2[5],  pre_output_w_2[37],
//                         pre_output_w_2[30], pre_output_w_2[62], pre_output_w_2[22], pre_output_w_2[54],
//                         pre_output_w_2[14], pre_output_w_2[46], pre_output_w_2[6],  pre_output_w_2[38],
//                         pre_output_w_2[31], pre_output_w_2[63], pre_output_w_2[23], pre_output_w_2[55],
//                         pre_output_w_2[15], pre_output_w_2[47], pre_output_w_2[7],  pre_output_w_2[39]};

function automatic [47:0] pc2;
  input [55:0] data_in;
  begin
    pc2 = {data_in[42], data_in[39], data_in[45], data_in[32],
           data_in[55], data_in[51], data_in[53], data_in[28],
           data_in[41], data_in[50], data_in[35], data_in[46],
           data_in[33], data_in[37], data_in[44], data_in[52],
           data_in[30], data_in[48], data_in[40], data_in[49],
           data_in[29], data_in[36], data_in[43], data_in[54],
           data_in[15], data_in[4],  data_in[25], data_in[19],
           data_in[9],  data_in[1],  data_in[26], data_in[16],
           data_in[5],  data_in[11], data_in[23], data_in[8],
           data_in[12], data_in[7],  data_in[17], data_in[0],
           data_in[22], data_in[3],  data_in[10], data_in[14],
           data_in[6],  data_in[20], data_in[27], data_in[24]};
  end
endfunction

/* F3 */
/* CRC checksum, polynomial: x^3 + x^2 + 1 */
wire [7:0]  CrcIn  = iot_in;

wire [3:0] pos = cur_data_cnt_cur;

reg [7:0] M2, M1, M0;
always @(*) begin
  case (pos)
    4'd0 :  begin M2=8'hCB; M1=8'h2E; M0=8'h97; end
    4'd1 :  begin M2=8'hE5; M1=8'h97; M0=8'hCB; end
    4'd2 :  begin M2=8'h72; M1=8'hCB; M0=8'hE5; end
    4'd3 :  begin M2=8'hB9; M1=8'hE5; M0=8'h72; end
    4'd4 :  begin M2=8'h5C; M1=8'h72; M0=8'hB9; end
    4'd5 :  begin M2=8'h2E; M1=8'hB9; M0=8'h5C; end
    4'd6 :  begin M2=8'h97; M1=8'h5C; M0=8'h2E; end
    4'd7 :  begin M2=8'hCB; M1=8'h2E; M0=8'h97; end
    4'd8 :  begin M2=8'hE5; M1=8'h97; M0=8'hCB; end
    4'd9 :  begin M2=8'h72; M1=8'hCB; M0=8'hE5; end
    4'd10:  begin M2=8'hB9; M1=8'hE5; M0=8'h72; end
    4'd11:  begin M2=8'h5C; M1=8'h72; M0=8'hB9; end
    4'd12:  begin M2=8'h2E; M1=8'hB9; M0=8'h5C; end
    4'd13:  begin M2=8'h97; M1=8'h5C; M0=8'h2E; end
    4'd14:  begin M2=8'hCB; M1=8'h2E; M0=8'h97; end
    default/*15*/: begin M2=8'hE5; M1=8'h97; M0=8'hCB; end
  endcase
end

wire c2 = ^(CrcIn & M2);
wire c1 = ^(CrcIn & M1);
wire c0 = ^(CrcIn & M0);

reg [2:0] crc_r;
always @(posedge clk or posedge rst) begin
  if (rst) begin
    crc_r <= 3'b000;
  end else if ((fn_sel == F3) && in_en) begin
    crc_r <= (pos == 4'd0) ? {c2,c1,c0} : (crc_r ^ {c2,c1,c0});
  end
end

// reg [6:0] crc_r;
// wire [6:0] crc_nxt;
// wire crc_xor = CrcIn[7] ^ CrcIn[0];
// assign crc_nxt = {crc_r[0] ^ crc_xor,
//                   crc_r[6:1] ^ CrcIn[6:1]};
// always @(posedge clk or posedge rst) begin
//   if (rst) begin
//     crc_r <= 7'b0;
//   end else if ((fn_sel == F3) && in_en) begin
//     if (pos == 4'd15) begin
//       crc_r[6:3] <= 4'd0;
//       crc_r[2] <= (crc_nxt[6] ^ crc_nxt[5]) ^ (crc_nxt[4] ^ crc_nxt[1]);
//       crc_r[1] <= (crc_nxt[6] ^ crc_nxt[3]) ^ (crc_nxt[1] ^ crc_nxt[0]);
//       crc_r[0] <= (crc_nxt[6] ^ crc_nxt[5]) ^ (crc_nxt[2] ^ crc_nxt[0]);
//     end else if (pos == 4'd0) begin
//       crc_r[6] <= crc_xor;
//       crc_r[5:0] <= CrcIn[6:1];
//     end else begin
//       // crc_r[6] <= crc_r[0] ^ CrcIn[7] ^ CrcIn[0];
//       // crc_r[5:0] <= crc_r[6:1] ^ CrcIn[6:1];
//       crc_r <= crc_nxt;
//     end
//   end
// end

/* F4 */
/* Higher bit -> Larger value */
wire [127:0] sort_result_w = (cur_data_cnt_cur == 4'd0) ? 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF : iot_out_r;
reg [7:0] sort_data_w;
reg [127:0] sort_result_nxt;
always @(*) begin
  if (in_en) begin
    sort_data_w = iot_in;
  end else begin
    sort_data_w = 8'hFF;
  end
end

/* Binary Insertion Sort */
/*
 * 0 1 2 3 4 5 6 7 8 9 A B C D E F
 * if d <= r[7] then search 0~6 else 8~F, 0~6: if d <= r[3] then 0~2 else 4~6
 * else search 8~F, 8~F: if d <= r[B] then 8~A else C~F
 * 0~2 -> 1: 0~0 else 2~2, if d <= r[0] then insert at 0 else at 1, if d <= r[2] then insert at 2 else at 3
 * 4~7 -> 5: 4~4 else 6~7, if d <= r[4] then insert at 4 else at 5, if d <= r[6] then insert at 6 else at 7
 * 8~A -> 9: 8~8 else 9~A, if d <= r[8] then insert at 8 else at 9, if d <= r[10] then insert at 10 else at 11
 * B~F -> C: B~B else D~F, if d <= r[12] then insert at 12 else at 13, if d <= r[14] then insert at 14 else
 */
always @(*) begin
  if (sort_data_w <= sort_result_w[63:56]) begin
    if (sort_data_w <= sort_result_w[31:24]) begin
      if (sort_data_w <= sort_result_w[15:8]) begin
        if (sort_data_w <= sort_result_w[7:0]) begin
          // insert at 0
          sort_result_nxt = {sort_result_w[119:0], sort_data_w};
        end else begin
          // insert at 1
          sort_result_nxt = {sort_result_w[119:8], sort_data_w, sort_result_w[7:0]};
        end
      end else begin
        if (sort_data_w <= sort_result_w[23:16]) begin
          // insert at 2
          sort_result_nxt = {sort_result_w[119:16], sort_data_w, sort_result_w[15:0]};
        end else begin
          // insert at 3
          sort_result_nxt = {sort_result_w[119:24], sort_data_w, sort_result_w[23:0]};
        end
      end
    end else begin
      if (sort_data_w <= sort_result_w[47:40]) begin
        if (sort_data_w <= sort_result_w[39:32]) begin
          // insert at 4
          sort_result_nxt = {sort_result_w[119:32], sort_data_w, sort_result_w[31:0]};
        end else begin
          // insert at 5
          sort_result_nxt = {sort_result_w[119:40], sort_data_w, sort_result_w[39:0]};
        end
      end else begin
        if (sort_data_w <= sort_result_w[55:48]) begin
          // insert at 6
          sort_result_nxt = {sort_result_w[119:48], sort_data_w, sort_result_w[47:0]};
        end else begin
          // insert at 7
          sort_result_nxt = {sort_result_w[119:56], sort_data_w, sort_result_w[55:0]};
        end
      end
    end
  end else begin
    if (sort_data_w <= sort_result_w[95:88]) begin
      if (sort_data_w <= sort_result_w[79:72]) begin
        if (sort_data_w <= sort_result_w[71:64]) begin
          // insert at 8
          sort_result_nxt = {sort_result_w[119:64], sort_data_w, sort_result_w[63:0]};
        end else begin
          // insert at 9
          sort_result_nxt = {sort_result_w[119:72], sort_data_w, sort_result_w[71:0]};
        end
      end else begin
        if (sort_data_w <= sort_result_w[87:80]) begin
          // insert at 10
          sort_result_nxt = {sort_result_w[119:80], sort_data_w, sort_result_w[79:0]};
        end else begin
          // insert at 11
          sort_result_nxt = {sort_result_w[119:88], sort_data_w, sort_result_w[87:0]};
        end
      end
    end else begin
      if (sort_data_w <= sort_result_w[111:104]) begin
        if (sort_data_w <= sort_result_w[103:96]) begin
          // insert at 12
          sort_result_nxt = {sort_result_w[119:96], sort_data_w, sort_result_w[95:0]};
        end else begin
          // insert at 13
          sort_result_nxt = {sort_result_w[119:104], sort_data_w, sort_result_w[103:0]};
        end
      end else begin
        if (sort_data_w <= sort_result_w[119:112]) begin
          // insert at 14
          sort_result_nxt = {sort_result_w[119:112], sort_data_w, sort_result_w[111:0]};
        end else begin
          // insert at 15
          sort_result_nxt = {sort_data_w, sort_result_w[119:0]};
        end
      end
    end
  end
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    iot_out_r <= 128'b0;
  end else begin
    case (fn_sel)
      F1, F2: begin
        if (DES_exec_on) begin
          if (cur_data_cnt_cur == 4'd15)
            iot_out_r <= {iot_out_r[127:64], output_text_w}; // DES
          else if (cur_data_cnt_cur == 4'd0)
            iot_out_r <= {iot_out_r[127:64], iot_out_w[63:0]}; // DES
          else begin
            iot_out_r <= iot_out_w;
          end
        end else begin
          iot_out_r[cur_data_cnt_cur*8 +: 8] <= iot_in;
          // case (cur_data_cnt_cur)
          //   4'd15:   iot_out_r[127:120] <= iot_in;
          //   4'd14:   iot_out_r[119:112] <= iot_in;
          //   4'd13:   iot_out_r[111:104] <= iot_in;
          //   4'd12:   iot_out_r[103:96]  <= iot_in;
          //   4'd11:   iot_out_r[95:88]   <= iot_in;
          //   4'd10:   iot_out_r[87:80]   <= iot_in;
          //   4'd9:    iot_out_r[79:72]   <= iot_in;
          //   4'd8:    iot_out_r[71:64]   <= iot_in;
          //   4'd7:    iot_out_r[63:56]   <= iot_in;
          //   4'd6:    iot_out_r[55:48]   <= iot_in;
          //   4'd5:    iot_out_r[47:40]   <= iot_in;
          //   4'd4:    iot_out_r[39:32]   <= iot_in;
          //   4'd3:    iot_out_r[31:24]   <= iot_in;
          //   4'd2:    iot_out_r[23:16]   <= iot_in;
          //   4'd1:    iot_out_r[15:8]    <= iot_in;
          //   4'd0:    iot_out_r[7:0]     <= iot_in;
          //   default:   iot_out_r <= iot_out_r;
          // endcase
        end
      end
      F3: begin
          // iot_out_r <= {121'b0, crc_r};
          iot_out_r <= {125'b0, crc_r};
      end
      F4: begin
        iot_out_r <= sort_result_nxt;
      end
      default: iot_out_r <= 128'b0;
    endcase
  end
end

always @(posedge clk or posedge rst) begin
  if (rst) begin
    valid_r <= 1'b0;
  end else begin
    if (DES_en) begin
      valid_r <= ( (cur_data_cnt_cur == 4'd15) && (DES_exec_on) ) ? 1'b1 : 1'b0;
    end else if (fn_sel == F4) begin
      valid_r <= ( (cur_data_cnt_cur == 4'd15) ) ? 1'b1 : 1'b0;
    end else begin
      valid_r <= ( (cur_data_cnt_cur == 4'd0) && total_data_cnt_cur > 7'd0 ) ? 1'b1 : 1'b0;
    end
  end
end

endmodule


module f_function (
  input [31:0] right,
  input [47:0] round_key,
  output reg [31:0] f_function_out
  );

  wire  [63:0]  sbox_LUTs [0:7][0:3];
  reg  [47:0] expanded_right_r;
  reg  [47:0] xor_result_r;
  reg  [1:0]  row[0:7];
  reg  [3:0]  col[0:7];
  reg  [3:0]  s_box_output_r [0:7];
  reg  [31:0] s_box_concat_r;
  integer i;

  assign sbox_LUTs[0][0] = {4'd14,4'd4,4'd13,4'd1,4'd2,4'd15,4'd11,4'd8,4'd3,4'd10,4'd6,4'd12,4'd5,4'd9,4'd0,4'd7};
  assign sbox_LUTs[0][1] = {4'd0,4'd15,4'd7,4'd4,4'd14,4'd2,4'd13,4'd1,4'd10,4'd6,4'd12,4'd11,4'd9,4'd5,4'd3,4'd8};
  assign sbox_LUTs[0][2] = {4'd4,4'd1,4'd14,4'd8,4'd13,4'd6,4'd2,4'd11,4'd15,4'd12,4'd9,4'd7,4'd3,4'd10,4'd5,4'd0};
  assign sbox_LUTs[0][3] = {4'd15,4'd12,4'd8,4'd2,4'd4,4'd9,4'd1,4'd7,4'd5,4'd11,4'd3,4'd14,4'd10,4'd0,4'd6,4'd13};
  
  assign sbox_LUTs[1][0] = {4'd15,4'd1,4'd8,4'd14,4'd6,4'd11,4'd3,4'd4,4'd9,4'd7,4'd2,4'd13,4'd12,4'd0,4'd5,4'd10};
  assign sbox_LUTs[1][1] = {4'd3,4'd13,4'd4,4'd7,4'd15,4'd2,4'd8,4'd14,4'd12,4'd0,4'd1,4'd10,4'd6,4'd9,4'd11,4'd5};
  assign sbox_LUTs[1][2] = {4'd0,4'd14,4'd7,4'd11,4'd10,4'd4,4'd13,4'd1,4'd5,4'd8,4'd12,4'd6,4'd9,4'd3,4'd2,4'd15};
  assign sbox_LUTs[1][3] = {4'd13,4'd8,4'd10,4'd1,4'd3,4'd15,4'd4,4'd2,4'd11,4'd6,4'd7,4'd12,4'd0,4'd5,4'd14,4'd9};
  
  assign sbox_LUTs[2][0] = {4'd10,4'd0,4'd9,4'd14,4'd6,4'd3,4'd15,4'd5,4'd1,4'd13,4'd12,4'd7,4'd11,4'd4,4'd2,4'd8};
  assign sbox_LUTs[2][1] = {4'd13,4'd7,4'd0,4'd9,4'd3,4'd4,4'd6,4'd10,4'd2,4'd8,4'd5,4'd14,4'd12,4'd11,4'd15,4'd1};
  assign sbox_LUTs[2][2] = {4'd13,4'd6,4'd4,4'd9,4'd8,4'd15,4'd3,4'd0,4'd11,4'd1,4'd2,4'd12,4'd5,4'd10,4'd14,4'd7};
  assign sbox_LUTs[2][3] = {4'd1,4'd10,4'd13,4'd0,4'd6,4'd9,4'd8,4'd7,4'd4,4'd15,4'd14,4'd3,4'd11,4'd5,4'd2,4'd12};
  
  assign sbox_LUTs[3][0] = {4'd7,4'd13,4'd14,4'd3,4'd0,4'd6,4'd9,4'd10,4'd1,4'd2,4'd8,4'd5,4'd11,4'd12,4'd4,4'd15};
  assign sbox_LUTs[3][1] = {4'd13,4'd8,4'd11,4'd5,4'd6,4'd15,4'd0,4'd3,4'd4,4'd7,4'd2,4'd12,4'd1,4'd10,4'd14,4'd9};
  assign sbox_LUTs[3][2] = {4'd10,4'd6,4'd9,4'd0,4'd12,4'd11,4'd7,4'd13,4'd15,4'd1,4'd3,4'd14,4'd5,4'd2,4'd8,4'd4};
  assign sbox_LUTs[3][3] = {4'd3,4'd15,4'd0,4'd6,4'd10,4'd1,4'd13,4'd8,4'd9,4'd4,4'd5,4'd11,4'd12,4'd7,4'd2,4'd14};
  
  assign sbox_LUTs[4][0] = {4'd2,4'd12,4'd4,4'd1,4'd7,4'd10,4'd11,4'd6,4'd8,4'd5,4'd3,4'd15,4'd13,4'd0,4'd14,4'd9};
  assign sbox_LUTs[4][1] = {4'd14,4'd11,4'd2,4'd12,4'd4,4'd7,4'd13,4'd1,4'd5,4'd0,4'd15,4'd10,4'd3,4'd9,4'd8,4'd6};
  assign sbox_LUTs[4][2] = {4'd4,4'd2,4'd1,4'd11,4'd10,4'd13,4'd7,4'd8,4'd15,4'd9,4'd12,4'd5,4'd6,4'd3,4'd0,4'd14};
  assign sbox_LUTs[4][3] = {4'd11,4'd8,4'd12,4'd7,4'd1,4'd14,4'd2,4'd13,4'd6,4'd15,4'd0,4'd9,4'd10,4'd4,4'd5,4'd3};
  
  assign sbox_LUTs[5][0] = {4'd12,4'd1,4'd10,4'd15,4'd9,4'd2,4'd6,4'd8,4'd0,4'd13,4'd3,4'd4,4'd14,4'd7,4'd5,4'd11};
  assign sbox_LUTs[5][1] = {4'd10,4'd15,4'd4,4'd2,4'd7,4'd12,4'd9,4'd5,4'd6,4'd1,4'd13,4'd14,4'd0,4'd11,4'd3,4'd8};
  assign sbox_LUTs[5][2] = {4'd9,4'd14,4'd15,4'd5,4'd2,4'd8,4'd12,4'd3,4'd7,4'd0,4'd4,4'd10,4'd1,4'd13,4'd11,4'd6};
  assign sbox_LUTs[5][3] = {4'd4,4'd3,4'd2,4'd12,4'd9,4'd5,4'd15,4'd10,4'd11,4'd14,4'd1,4'd7,4'd6,4'd0,4'd8,4'd13};
  
  assign sbox_LUTs[6][0] = {4'd4,4'd11,4'd2,4'd14,4'd15,4'd0,4'd8,4'd13,4'd3,4'd12,4'd9,4'd7,4'd5,4'd10,4'd6,4'd1};
  assign sbox_LUTs[6][1] = {4'd13,4'd0,4'd11,4'd7,4'd4,4'd9,4'd1,4'd10,4'd14,4'd3,4'd5,4'd12,4'd2,4'd15,4'd8,4'd6};
  assign sbox_LUTs[6][2] = {4'd1,4'd4,4'd11,4'd13,4'd12,4'd3,4'd7,4'd14,4'd10,4'd15,4'd6,4'd8,4'd0,4'd5,4'd9,4'd2};
  assign sbox_LUTs[6][3] = {4'd6,4'd11,4'd13,4'd8,4'd1,4'd4,4'd10,4'd7,4'd9,4'd5,4'd0,4'd15,4'd14,4'd2,4'd3,4'd12};
  
  assign sbox_LUTs[7][0] = {4'd13,4'd2,4'd8,4'd4,4'd6,4'd15,4'd11,4'd1,4'd10,4'd9,4'd3,4'd14,4'd5,4'd0,4'd12,4'd7};
  assign sbox_LUTs[7][1] = {4'd1,4'd15,4'd13,4'd8,4'd10,4'd3,4'd7,4'd4,4'd12,4'd5,4'd6,4'd11,4'd0,4'd14,4'd9,4'd2};
  assign sbox_LUTs[7][2] = {4'd7,4'd11,4'd4,4'd1,4'd9,4'd12,4'd14,4'd2,4'd0,4'd6,4'd10,4'd13,4'd15,4'd3,4'd5,4'd8};
  assign sbox_LUTs[7][3] = {4'd2,4'd1,4'd14,4'd7,4'd4,4'd10,4'd8,4'd13,4'd15,4'd12,4'd9,4'd0,4'd3,4'd5,4'd6,4'd11};

  function automatic [47:0] expansion;
    input [31:0] data_in;
    begin
      expansion = {data_in[0], data_in[31], data_in[30], data_in[29],
                  data_in[28], data_in[27], data_in[28], data_in[27],
                  data_in[26], data_in[25], data_in[24], data_in[23],
                  data_in[24], data_in[23], data_in[22], data_in[21],
                  data_in[20], data_in[19], data_in[20], data_in[19],
                  data_in[18], data_in[17], data_in[16], data_in[15],
                  data_in[16], data_in[15], data_in[14], data_in[13],
                  data_in[12], data_in[11], data_in[12], data_in[11],
                  data_in[10], data_in[9], data_in[8], data_in[7],
                  data_in[8], data_in[7], data_in[6], data_in[5],
                  data_in[4], data_in[3], data_in[4], data_in[3],
                  data_in[2], data_in[1], data_in[0], data_in[31]};
    end
  endfunction

  always @(*) begin
    expanded_right_r = expansion(right);
    xor_result_r = expanded_right_r ^ round_key;

    // s_box_output_r[0] = sbox_LUTs[0][ {xor_result_r[47], xor_result_r[42]} ][ xor_result_r[46:43] ];
    // s_box_output_r[1] = sbox_LUTs[1][ {xor_result_r[41], xor_result_r[36]} ][ xor_result_r[40:37] ];
    // s_box_output_r[2] = sbox_LUTs[2][ {xor_result_r[35], xor_result_r[30]} ][ xor_result_r[34:31] ];
    // s_box_output_r[3] = sbox_LUTs[3][ {xor_result_r[29], xor_result_r[24]} ][ xor_result_r[28:25] ];
    // s_box_output_r[4] = sbox_LUTs[4][ {xor_result_r[23], xor_result_r[18]} ][ xor_result_r[22:19] ];
    // s_box_output_r[5] = sbox_LUTs[5][ {xor_result_r[17], xor_result_r[12]} ][ xor_result_r[16:13] ];
    // s_box_output_r[6] = sbox_LUTs[6][ {xor_result_r[11], xor_result_r[6]}  ][ xor_result_r[10:7] ];
    // s_box_output_r[7] = sbox_LUTs[7][ {xor_result_r[5], xor_result_r[0]}  ][ xor_result_r[4:1] ];
    for (i = 0; i < 8; i = i + 1) begin
      row[i] = {xor_result_r[47 - i*6], xor_result_r[42 - i*6]};
      col[i] = xor_result_r[46 - i*6 -:4];
    end

    for (i = 0; i < 8; i = i + 1) begin
      case (col[i])
        4'd0: s_box_output_r[i] = sbox_LUTs[i][row[i]][63:60];
        4'd1: s_box_output_r[i] = sbox_LUTs[i][row[i]][59:56];
        4'd2: s_box_output_r[i] = sbox_LUTs[i][row[i]][55:52];
        4'd3: s_box_output_r[i] = sbox_LUTs[i][row[i]][51:48];
        4'd4: s_box_output_r[i] = sbox_LUTs[i][row[i]][47:44];
        4'd5: s_box_output_r[i] = sbox_LUTs[i][row[i]][43:40];
        4'd6: s_box_output_r[i] = sbox_LUTs[i][row[i]][39:36];
        4'd7: s_box_output_r[i] = sbox_LUTs[i][row[i]][35:32];
        4'd8: s_box_output_r[i] = sbox_LUTs[i][row[i]][31:28];
        4'd9: s_box_output_r[i] = sbox_LUTs[i][row[i]][27:24];
        4'd10: s_box_output_r[i] = sbox_LUTs[i][row[i]][23:20];
        4'd11: s_box_output_r[i] = sbox_LUTs[i][row[i]][19:16];
        4'd12: s_box_output_r[i] = sbox_LUTs[i][row[i]][15:12];
        4'd13: s_box_output_r[i] = sbox_LUTs[i][row[i]][11:8];
        4'd14: s_box_output_r[i] = sbox_LUTs[i][row[i]][7:4];
        4'd15: s_box_output_r[i] = sbox_LUTs[i][row[i]][3:0];
        default: s_box_output_r[i] = 4'b0;
      endcase
    end

    s_box_concat_r = {s_box_output_r[0], s_box_output_r[1], s_box_output_r[2], s_box_output_r[3],
                      s_box_output_r[4], s_box_output_r[5], s_box_output_r[6], s_box_output_r[7]};

    f_function_out = {s_box_concat_r[16], s_box_concat_r[25], s_box_concat_r[12], s_box_concat_r[11],
                      s_box_concat_r[3],  s_box_concat_r[20], s_box_concat_r[4],  s_box_concat_r[15],
                      s_box_concat_r[31], s_box_concat_r[17], s_box_concat_r[9],  s_box_concat_r[6],
                      s_box_concat_r[27], s_box_concat_r[14], s_box_concat_r[1],  s_box_concat_r[22],
                      s_box_concat_r[30], s_box_concat_r[24], s_box_concat_r[8],  s_box_concat_r[18],
                      s_box_concat_r[0],  s_box_concat_r[5],  s_box_concat_r[29], s_box_concat_r[23],
                      s_box_concat_r[13], s_box_concat_r[19], s_box_concat_r[2],  s_box_concat_r[26],
                      s_box_concat_r[10], s_box_concat_r[21], s_box_concat_r[28], s_box_concat_r[7]};
  end
endmodule