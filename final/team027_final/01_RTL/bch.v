module bch(
	input clk,
	input rstn,
	input mode,
	input [1:0] code,
	input set,
	input [63:0] idata,
	output ready,
	output finish,
	output [9:0] odata
);

localparam S_IDLE = 3'b000;
localparam S_INPUT = 3'b001;
localparam S_SOFT_DECODE_FIND_TWO_MIN = 3'b010;
localparam S_SOFT_DECODE_GEN_TEST_PATTERN = 3'b011;
localparam S_HARD_DECODE = 3'b100;
localparam S_SOFT_DECODE_PREPARE_SOFT_SCORE = 3'b101;
localparam S_SOFT_DECODE_EVAL_SCORE = 3'b110;
localparam S_OUTPUT = 3'b111;

reg [2:0] state_nxt;
reg [2:0] state_cur;

always @(posedge clk) begin
	if (!rstn) begin
		state_cur <= S_IDLE;
	end else begin
		state_cur <= state_nxt;
	end
end

wire mode_w;
wire [1:0] code_w;

reg mode_r;
reg [1:0] code_r;

assign mode_w = (set) ? mode : mode_r;
assign code_w = (set) ? code : code_r;

always @(posedge clk) begin
	if (!rstn) begin
		mode_r <= 0;
		code_r <= 0;
	end else begin
		mode_r <= mode_w;
		code_r <= code_w;
	end
end

wire [9:0] codeword_len;
assign codeword_len = (code_r == 2'd1) ? 10'd63 :
											(code_r == 2'd2) ? 10'd255 : 10'd1023;

reg [9:0] wr_addr_r;
wire [9:0] wr_addr_w;
reg [9:0] rd_addr_r;
wire [9:0] rd_addr_w;

assign wr_addr_w = (state_cur == S_INPUT) ? wr_addr_r + 10'd8 : (state_cur == S_IDLE) ? 10'd0 : wr_addr_r;
assign rd_addr_w = (state_cur == S_INPUT || (state_cur == S_HARD_DECODE && rd_addr_r < codeword_len)) ? rd_addr_r + 10'd1 : (state_cur == S_IDLE) ? 10'd1023 : rd_addr_r;
// assign rd_addr_w = (wr_addr_r > rd_addr_r) ? rd_addr_r + 10'd1 : rd_addr_r;
wire data_we_w = (state_cur == S_INPUT) ? 1'b1 : 1'b0;

always @(posedge clk) begin
	if (!rstn) begin
		wr_addr_r <= 10'd0;
		rd_addr_r <= 10'd1023;
	end else begin
		wr_addr_r <= wr_addr_w;
		rd_addr_r <= rd_addr_w;
	end
end

reg [7:0] mem_bank_0 [0:127];
reg [7:0] mem_bank_1 [0:127];
reg [7:0] mem_bank_2 [0:127];
reg [7:0] mem_bank_3 [0:127];
reg [7:0] mem_bank_4 [0:127];
reg [7:0] mem_bank_5 [0:127];
reg [7:0] mem_bank_6 [0:127];
reg [7:0] mem_bank_7 [0:127];
wire [63:0] soft_decode_input_llr;
wire hard_decode_input_bit;
wire [6:0] wr_row_addr = wr_addr_r[9:3];

integer i;
always @(posedge clk) begin
	if (!rstn) begin
		for (i = 0; i < 128; i = i + 1) begin
				mem_bank_0[i] <= 8'd0;
				mem_bank_1[i] <= 8'd0;
				mem_bank_2[i] <= 8'd0;
				mem_bank_3[i] <= 8'd0;
				mem_bank_4[i] <= 8'd0;
				mem_bank_5[i] <= 8'd0;
				mem_bank_6[i] <= 8'd0;
				mem_bank_7[i] <= 8'd0;
		end
	end else if (data_we_w) begin
		mem_bank_0[wr_row_addr] <= idata[63:56];
		mem_bank_1[wr_row_addr] <= idata[55:48];
		mem_bank_2[wr_row_addr] <= idata[47:40];
		mem_bank_3[wr_row_addr] <= idata[39:32];
		mem_bank_4[wr_row_addr] <= idata[31:24];
		mem_bank_5[wr_row_addr] <= idata[23:16];
		mem_bank_6[wr_row_addr] <= idata[15:8];
		mem_bank_7[wr_row_addr] <= idata[7:0];
	end
end
wire [9:0] rd_addrs;
assign rd_addrs = wr_addr_r - 10'd8;
wire [6:0] rd_row_addr = rd_addrs[9:3];

wire [7:0] read_data [0:7];
assign read_data[0] = mem_bank_0[rd_row_addr];
assign read_data[1] = mem_bank_1[rd_row_addr];
assign read_data[2] = mem_bank_2[rd_row_addr];
assign read_data[3] = mem_bank_3[rd_row_addr];
assign read_data[4] = mem_bank_4[rd_row_addr];
assign read_data[5] = mem_bank_5[rd_row_addr];
assign read_data[6] = mem_bank_6[rd_row_addr];
assign read_data[7] = mem_bank_7[rd_row_addr];

assign soft_decode_input_llr = {
    read_data[0] == 0 ? 8'd128 : read_data[0],
    read_data[1],
    read_data[2],
    read_data[3],
    read_data[4],
    read_data[5],
    read_data[6],
    read_data[7]
};

function [7:0] get_mem_data;
	input [9:0] addr;
	reg [6:0] row;
	reg [2:0] col;
	begin
		row = addr[9:3]; // Row address (0-127)
		col = addr[2:0]; // Bank select (0-7)
		
		case (col)
			3'd0: get_mem_data = mem_bank_0[row];
			3'd1: get_mem_data = mem_bank_1[row];
			3'd2: get_mem_data = mem_bank_2[row];
			3'd3: get_mem_data = mem_bank_3[row];
			3'd4: get_mem_data = mem_bank_4[row];
			3'd5: get_mem_data = mem_bank_5[row];
			3'd6: get_mem_data = mem_bank_6[row];
			3'd7: get_mem_data = mem_bank_7[row];
			default: get_mem_data = 8'd0;
		endcase
	end
endfunction

// Hard Decision bit
wire hard_decode_done;
// data_storage_unit #(1024) u_data_storage_unit (
//     .clk(clk),
//     .rstn(rstn),
//     .we(data_we_w),
//     .wr_addr(wr_addr_r),		// 8 bytes at a time
//     .llr_in(idata),					// 8 bytes at a time
//     .rd_addr(rd_addr_r),    // 1 bit at a time
//     .hard_bit_out(hard_decode_input_bit),
//     .rd_byte_out(soft_decode_input_llr)
// );

// Soft Decision logic
// Step 1: Find two minimum LLRs
reg [1:0] find_two_min_pipeline_level_r;
wire [1:0] find_two_min_pipeline_level_w;
assign find_two_min_pipeline_level_w = (state_cur == S_SOFT_DECODE_FIND_TWO_MIN) ? find_two_min_pipeline_level_r + 1'b1 : 2'd0;
always @(posedge clk) begin
	if (!rstn) begin
		find_two_min_pipeline_level_r <= 2'd0;
	end else begin
		find_two_min_pipeline_level_r <= find_two_min_pipeline_level_w;
	end
end

wire [7:0] global_min_1st;
wire [7:0] global_min_2nd;
wire [9:0] global_idx_1st;
wire [9:0] global_idx_2nd;
wire bch_find_two_min_en = (((state_cur == S_SOFT_DECODE_FIND_TWO_MIN && find_two_min_pipeline_level_r < 2'd1) || state_cur == S_INPUT)) ? 1'b1 : 1'b0;
wire [9:0] llr_addr_for_bch_find_two_min = wr_addr_r;
wire [63:0] find_two_min_llr_data_in = {idata[63:56]==0?8'd128:idata[63:56], idata[55:48], idata[47:40], idata[39:32],
																				idata[31:24], idata[23:16], idata[15:8], idata[7:0]};
bch_find_two_min u_bch_find_two_min (
  .clk(clk),
  .rstn(rstn),
  .en(bch_find_two_min_en),
	.refresh(state_cur == S_IDLE),
  .llr_in(find_two_min_llr_data_in),
  .llr_addr(llr_addr_for_bch_find_two_min),
  .global_min_1st(global_min_1st),
  .global_min_2nd(global_min_2nd),
  .global_idx_1st(global_idx_1st),
  .global_idx_2nd(global_idx_2nd)
);

// wire [9:0] llr_min1 = (code_r == 2'd3) ? 10'd1023-global_idx_1st : ((code_r == 2'd2) ? 10'd255-global_idx_1st : 10'd63-global_idx_1st);
// wire [9:0] llr_min2 = (code_r == 2'd3) ? 10'd1023-global_idx_2nd : ((code_r == 2'd2) ? 10'd255-global_idx_2nd : 10'd63-global_idx_2nd);
wire [9:0] llr_min1 = codeword_len - global_idx_1st;
wire [9:0] llr_min2 = codeword_len - global_idx_2nd;
wire prepare_soft_score_done;

// Step 2: Generate test pattern
wire tp_done;
wire tp_hard_decode_input_bit[0:7];
reg [1:0] tp_cnt_r;
wire [1:0] tp_cnt_w;
assign tp_cnt_w = tp_cnt_r + 1'b1;
always @(posedge clk) begin
  if (!rstn) begin
    tp_cnt_r <= 2'd0;
	end else if (state_cur == S_IDLE) begin
		tp_cnt_r <= 2'd0;		
	end else if (mode_r == 1'b1 && prepare_soft_score_done) begin
    tp_cnt_r <= tp_cnt_w;
  end
end

// wire [1023:0] tp_llr_in;
// genvar j;
// generate
//   for (j = 0; j < 1024; j = j + 1) begin : LLR_IN_ASSIGN
//     assign tp_llr_in[j] = mem[j][7];
//   end
// endgenerate

wire test_pattern_gen_en = (state_cur == S_SOFT_DECODE_GEN_TEST_PATTERN);


reg [10:0] tp_idx_r;
wire [10:0] tp_idx_w;
assign tp_idx_w = tp_idx_r + 4'd8;
always @(posedge clk) begin
	if (!rstn) begin
		tp_idx_r <= 11'd0;
	end else if (tp_done) begin
		tp_idx_r <= 11'd0;
	end else if (test_pattern_gen_en) begin
		tp_idx_r <= tp_idx_w;
	end
end

wire [63:0] tp_current_bytes; 
assign tp_current_bytes = {
	mem_bank_7[tp_idx_r[9:3]],
	mem_bank_6[tp_idx_r[9:3]],
	mem_bank_5[tp_idx_r[9:3]],
	mem_bank_4[tp_idx_r[9:3]],
	mem_bank_3[tp_idx_r[9:3]],
	mem_bank_2[tp_idx_r[9:3]],
	mem_bank_1[tp_idx_r[9:3]],
	mem_bank_0[tp_idx_r[9:3]] // 假設 tp_idx_r 也是 8 對齊
};

bch_test_pattern_generator u_bch_test_pattern_generator (
  .clk(clk),
  .rstn(rstn),
  .en(test_pattern_gen_en),
  .code(code_r),
  .tp_cnt(tp_cnt_r),
	.tp_idx_r(tp_idx_r),
  .llr_current_8_bytes(tp_current_bytes),
  .global_idx_1st(global_idx_1st),
  .global_idx_2nd(global_idx_2nd),
//   .global_idx_1st(llr_min1),
//   .global_idx_2nd(llr_min2),
  .test_pattern_out_0(tp_hard_decode_input_bit[0]),
  .test_pattern_out_1(tp_hard_decode_input_bit[1]),
  .test_pattern_out_2(tp_hard_decode_input_bit[2]),
  .test_pattern_out_3(tp_hard_decode_input_bit[3]),
  .test_pattern_out_4(tp_hard_decode_input_bit[4]),
  .test_pattern_out_5(tp_hard_decode_input_bit[5]),
  .test_pattern_out_6(tp_hard_decode_input_bit[6]),
  .test_pattern_out_7(tp_hard_decode_input_bit[7]),
  .done(tp_done)
);

// Hard Decoding Kernel
wire [9:0] hard_decode_output[0:3];
wire hard_decode_valid[0:3];
// assign hard_decode_input_bit = (mode_r == 1'b0) ? read_data[7] : tp_hard_decode_input_bit;
wire [7:0] hard_decode_input_bits = (mode_r == 1'b0) ? {read_data[0][7], read_data[1][7], read_data[2][7], read_data[3][7], 
          																							read_data[4][7], read_data[5][7], read_data[6][7], read_data[7][7]} : 
																											 {tp_hard_decode_input_bit[0], tp_hard_decode_input_bit[1], tp_hard_decode_input_bit[2], tp_hard_decode_input_bit[3],
																												tp_hard_decode_input_bit[4], tp_hard_decode_input_bit[5], tp_hard_decode_input_bit[6], tp_hard_decode_input_bit[7]};
// wire [7:0] hard_decode_input_bits = (mode_r == 1'b0) ? {mem[rd_addrs[0]][7], mem[rd_addrs[1]][7], mem[rd_addrs[2]][7], mem[rd_addrs[3]][7], 
//           																							mem[rd_addrs[4]][7], mem[rd_addrs[5]][7], mem[rd_addrs[6]][7], mem[rd_addrs[7]][7]} : 
// 																											 {tp_hard_decode_input_bit[0], tp_hard_decode_input_bit[1], tp_hard_decode_input_bit[2], tp_hard_decode_input_bit[3],
// 																												tp_hard_decode_input_bit[4], tp_hard_decode_input_bit[5], tp_hard_decode_input_bit[6], tp_hard_decode_input_bit[7]};
// wire hard_decode_en = (u_hard_decode.state_cur == u_hard_decode.S_SYNDROME || state_cur == S_INPUT) ? 1'b1 : 1'b0;
wire hard_decode_en = ((state_cur == S_HARD_DECODE || (!mode_r && state_cur == S_INPUT && (rd_addr_r != 10'd1023)) || state_cur == S_SOFT_DECODE_GEN_TEST_PATTERN)) ? 1'b1 : 1'b0;
wire hard_decode_success;
wire [2:0] valid_sum;
bch_hard_decode u_hard_decode (
	.clk(clk),
	.rstn(rstn),
	.en(hard_decode_en),
	.mode(mode_r),
	.code(code_r),
	// .input_bit(hard_decode_input_bit),
	.idata(hard_decode_input_bits),
	.error_location_0(hard_decode_output[0]), // biggest index
	.error_location_1(hard_decode_output[1]),
	.error_location_2(hard_decode_output[2]),
	.error_location_3(hard_decode_output[3]),
	.valid_out_0(hard_decode_valid[0]),
  .valid_out_1(hard_decode_valid[1]),
  .valid_out_2(hard_decode_valid[2]),
  .valid_out_3(hard_decode_valid[3]),
  .valid_sum(valid_sum),
	.done(hard_decode_done),
	.success(hard_decode_success)
);

reg hard_decode_done_r, hard_decode_success_r;
always @(posedge clk) begin
	if (!rstn) begin
		hard_decode_done_r <= 1'b0;
		hard_decode_success_r <= 1'b0;
	end else if (hard_decode_done) begin
		hard_decode_done_r <= hard_decode_done;
		hard_decode_success_r <= hard_decode_success;
	end else if (state_cur == S_SOFT_DECODE_GEN_TEST_PATTERN || state_cur == S_IDLE) begin
		hard_decode_done_r <= 1'b0;
		hard_decode_success_r <= 1'b0;
	end
end

// reg [9:0] exception_location_r[0:1];
// wire [9:0] exception_location_w[0:1];
wire cp_flip_bit = (llr_min1 < llr_min2) ? 1'b1 : 1'b0;
wire exception_location_en = (hard_decode_output[0] == 10'd1023 && hard_decode_valid[0] && valid_sum == 3'd1);
reg exception_location_en_r;
always @(posedge clk) begin
	if (!rstn) begin
		exception_location_en_r <= 1'b0;
	end else if (state_cur == S_HARD_DECODE && exception_location_en_r == 1'b0) begin
		exception_location_en_r <= exception_location_en;
	end else if (state_cur == S_IDLE) begin
		exception_location_en_r <= 1'b0;
	end
end
// always @(posedge clk) begin
// 	if (!rstn) begin
// 		exception_location_r[0] <= 10'd1023;
// 		exception_location_r[1] <= 10'd1023;
// 	end else if (exception_location_en) begin
// 		case (tp_cnt_r)
// 			2'b00: begin
// 				exception_location_r[0] <= 10'd1023;
// 				exception_location_r[1] <= 10'd1023;
// 			end
// 			2'b01: begin
// 				exception_location_r[0] <= llr_min1;
// 				exception_location_r[1] <= 10'd1023;
// 			end
// 			2'b10: begin
// 				exception_location_r[0] <= llr_min2;
// 				exception_location_r[1] <= 10'd1023;
// 			end
// 			2'b11: begin
// 				exception_location_r[0] <= cp_flip_bit ? llr_min1 : llr_min2;
// 				exception_location_r[1] <= cp_flip_bit ? llr_min2 : llr_min1;
// 			end
// 		endcase
// 	end
// end


// Output logic
reg [2:0] hard_decode_error_location_cnt_r;
wire [2:0] hard_decode_error_location_cnt_w;
assign hard_decode_error_location_cnt_w = hard_decode_error_location_cnt_r + valid_sum;
always @(posedge clk) begin
	if (!rstn) begin
		hard_decode_error_location_cnt_r <= 3'b0;
	end else if (state_cur == S_HARD_DECODE && exception_location_en_r) begin
		case (tp_cnt_r)
			2'b00: hard_decode_error_location_cnt_r <= 3'd1;
			2'b01: hard_decode_error_location_cnt_r <= 3'd1;
			2'b10: hard_decode_error_location_cnt_r <= 3'd1;
			2'b11: hard_decode_error_location_cnt_r <= 3'd2;
		endcase
	end else if (state_cur == S_HARD_DECODE && valid_sum > 0) begin
		hard_decode_error_location_cnt_r <= hard_decode_error_location_cnt_w;
	end else if (state_cur == S_SOFT_DECODE_GEN_TEST_PATTERN || state_cur == S_IDLE) begin
		hard_decode_error_location_cnt_r <= 3'b0;
	end
end

reg [9:0] hard_decode_error_location_r[0:3];
wire [1:0] hard_decode_error_location_base_addr;
assign hard_decode_error_location_base_addr = 3'd4 - valid_sum - hard_decode_error_location_cnt_r;
wire [1:0] hard_decode_error_location_base_addrs[0:3];
assign hard_decode_error_location_base_addrs[0] = hard_decode_error_location_base_addr;
assign hard_decode_error_location_base_addrs[1] = hard_decode_error_location_base_addr + 2'd1;
assign hard_decode_error_location_base_addrs[2] = hard_decode_error_location_base_addr + 2'd2;
assign hard_decode_error_location_base_addrs[3] = hard_decode_error_location_base_addr + 2'd3;

always @(posedge clk) begin
	if (!rstn) begin
		hard_decode_error_location_r[0] <= 10'd1023;
		hard_decode_error_location_r[1] <= 10'd1023;
		hard_decode_error_location_r[2] <= 10'd1023;
		hard_decode_error_location_r[3] <= 10'd1023;
	end else if (tp_done) begin
		hard_decode_error_location_r[0] <= 10'd1023;
		hard_decode_error_location_r[1] <= 10'd1023;
		hard_decode_error_location_r[2] <= 10'd1023;
		hard_decode_error_location_r[3] <= 10'd1023;
	end else if (exception_location_en) begin
		case (tp_cnt_r)
			2'b00: begin
				hard_decode_error_location_r[3] <= 10'd1023;
				hard_decode_error_location_r[2] <= 10'd1023;
			end
			2'b01: begin
				hard_decode_error_location_r[3] <= llr_min1;
				hard_decode_error_location_r[2] <= 10'd1023;
			end
			2'b10: begin
				hard_decode_error_location_r[3] <= llr_min2;
				hard_decode_error_location_r[2] <= 10'd1023;
			end
			2'b11: begin
				hard_decode_error_location_r[3] <= cp_flip_bit ? llr_min2 : llr_min1;
				hard_decode_error_location_r[2] <= cp_flip_bit ? llr_min1 : llr_min2;
			end
		endcase
	end else if (valid_sum > 0) begin
    /* idx in reg3 > 2 > 1 > 0 */
    if (hard_decode_valid[0]) begin
      hard_decode_error_location_r[hard_decode_error_location_base_addrs[0]] <= hard_decode_output[0];
    end
    if (hard_decode_valid[1]) begin
      hard_decode_error_location_r[hard_decode_error_location_base_addrs[1]] <= hard_decode_output[1];
    end
    if (hard_decode_valid[2]) begin
      hard_decode_error_location_r[hard_decode_error_location_base_addrs[2]] <= hard_decode_output[2];
    end
    if (hard_decode_valid[3]) begin
      hard_decode_error_location_r[hard_decode_error_location_base_addrs[3]] <= hard_decode_output[3];
    end
	end
end
reg [2:0] output_cnt_r;
wire [2:0] output_cnt_w;
assign output_cnt_w = output_cnt_r + 1'b1;
always @(posedge clk) begin
	if (!rstn) begin
		output_cnt_r <= 3'd0;
	end else if (state_cur == S_OUTPUT) begin
		output_cnt_r <= output_cnt_w;
	end else begin
		output_cnt_r <= 3'd0;
	end
end
wire [1:0] output_addr = output_cnt_r + 3'd4 - hard_decode_error_location_cnt_r;



wire input_end = (code_r == 2'd1) ? (wr_addr_r == 10'd56) :
					(code_r == 2'd2) ? (wr_addr_r == 10'd248) : (wr_addr_r == 10'd1016);

// step 4: Winner Decision unit
// wire [9:0] llr_min1 = (code_r == 2'd3) ? 10'd1023-global_idx_1st : ((code_r == 2'd2) ? 10'd255-global_idx_1st : 10'd63-global_idx_1st);
// wire [9:0] llr_min2 = (code_r == 2'd3) ? 10'd1023-global_idx_2nd : ((code_r == 2'd2) ? 10'd255-global_idx_2nd : 10'd63-global_idx_2nd);
// wire [9:0] llr_addr_data1 = (code_r == 2'd3) ? 10'd1023-hard_decode_error_location_r[3] : ((code_r == 2'd2) ? 10'd255-hard_decode_error_location_r[3] : 10'd63-hard_decode_error_location_r[3]);
// wire [9:0] llr_addr_data2 = (code_r == 2'd3) ? 10'd1023-hard_decode_error_location_r[2] : ((code_r == 2'd2) ? 10'd255-hard_decode_error_location_r[2] : 10'd63-hard_decode_error_location_r[2]);
// wire [9:0] llr_addr_data3 = (code_r == 2'd3) ? 10'd1023-hard_decode_error_location_r[1] : ((code_r == 2'd2) ? 10'd255-hard_decode_error_location_r[1] : 10'd63-hard_decode_error_location_r[1]);
// wire [9:0] llr_addr_data4 = (code_r == 2'd3) ? 10'd1023-hard_decode_error_location_r[0] : ((code_r == 2'd2) ? 10'd255-hard_decode_error_location_r[0] : 10'd63-hard_decode_error_location_r[0]);
wire [9:0] llr_addr_data1 = codeword_len - hard_decode_error_location_r[3];
wire [9:0] llr_addr_data2 = codeword_len - hard_decode_error_location_r[2];
wire [9:0] llr_addr_data3 = codeword_len - hard_decode_error_location_r[1];
wire [9:0] llr_addr_data4 = codeword_len - hard_decode_error_location_r[0];

reg [7:0] soft_score_data_regs [0:3];
reg [2:0] fetch_cnt;
// 1. 只有一個 MUX 負責選地址
reg [9:0] target_read_addr;
always @(*) begin
	case(fetch_cnt) // 一個新的計數器
		3'd0: target_read_addr = llr_addr_data1;
		3'd1: target_read_addr = llr_addr_data2;
		3'd2: target_read_addr = llr_addr_data3;
		3'd3: target_read_addr = llr_addr_data4;
		default: target_read_addr = 10'd0;
	endcase
end

// 2. 只有呼叫一次 get_mem_data
wire [7:0] current_mem_data = get_mem_data(target_read_addr);

// 3. 依序存入暫存器
assign prepare_soft_score_done = (state_cur == S_SOFT_DECODE_PREPARE_SOFT_SCORE) && (fetch_cnt == hard_decode_error_location_cnt_r);
always @(posedge clk) begin
	if (!rstn) begin
		fetch_cnt <= 3'd0;
		soft_score_data_regs[0] <= 8'hFF;
		soft_score_data_regs[1] <= 8'hFF;
		soft_score_data_regs[2] <= 8'hFF;
		soft_score_data_regs[3] <= 8'hFF;
	end else if ((state_cur == S_SOFT_DECODE_PREPARE_SOFT_SCORE || state_cur == S_HARD_DECODE) && fetch_cnt < 3'd4 && fetch_cnt < hard_decode_error_location_cnt_r) begin
		soft_score_data_regs[fetch_cnt] <= current_mem_data;
		fetch_cnt <= fetch_cnt + 1'b1;
	end else if (state_cur == S_IDLE || state_cur == S_SOFT_DECODE_GEN_TEST_PATTERN) begin
		fetch_cnt <= 3'd0;
		soft_score_data_regs[0] <= 8'hFF;
		soft_score_data_regs[1] <= 8'hFF;
		soft_score_data_regs[2] <= 8'hFF;
		soft_score_data_regs[3] <= 8'hFF;
	end 
end

// wire [7:0] llr_data1_ans = get_mem_data(llr_addr_data1);
// wire [7:0] llr_data2_ans = get_mem_data(llr_addr_data2);
// wire [7:0] llr_data3_ans = get_mem_data(llr_addr_data3);
// wire [7:0] llr_data4_ans = get_mem_data(llr_addr_data4);

wire soft_score_done;
wire soft_score_valid;
wire [9:0] odata_soft_score;
Soft_score u_soft_score(
	.clk(clk),
	.rst_n(rstn),
	.start(prepare_soft_score_done), 
	.refresh(exception_location_en_r),         // error location is valid
	.min_idx1(llr_min1),
	.min_idx2(llr_min2),
	.pat_idx(tp_cnt_r),
	.llr_data_min_idx1(global_min_1st),
	.llr_data_min_idx2(global_min_2nd),
	.llr_data1(soft_score_data_regs[0]),
	.llr_data2(soft_score_data_regs[1]),
	.llr_data3(soft_score_data_regs[2]),
	.llr_data4(soft_score_data_regs[3]),
	.finish(state_nxt == S_IDLE),
	.pat0_locs_0(hard_decode_error_location_r[3]),
	.pat0_locs_1(hard_decode_error_location_r[2]),
	.pat0_locs_2(hard_decode_error_location_r[1]),
	.pat0_locs_3(hard_decode_error_location_r[0]),
	.pat_valid(hard_decode_success_r),
	.out_can_go(state_cur == S_OUTPUT),
	.error(odata_soft_score),    // best error location
	.valid(soft_score_valid),
	.ending(soft_score_done)      // best error is valid    
);

reg soft_score_valid_r;
reg [9:0] odata_soft_score_r;
always @(posedge clk) begin
	if (!rstn) begin
		odata_soft_score_r <= 10'd0;
		soft_score_valid_r <= 1'b0;
	end else begin
		odata_soft_score_r <= odata_soft_score;
		soft_score_valid_r <= soft_score_valid;
	end
end

reg [9:0] odata_r;
always @(posedge clk) begin
	if (!rstn) begin
		odata_r <= 10'd0;
	end else if (state_cur == S_OUTPUT) begin
		odata_r <= (mode_r && !exception_location_en_r) ? odata_soft_score_r : hard_decode_error_location_r[output_addr];
	end else begin
		odata_r <= 10'd0;
	end
end

reg finish_r;
always @(posedge clk) begin
	if (!rstn) begin
		finish_r <= 1'b0;
	end else if (state_cur == S_OUTPUT) begin
		finish_r <= (mode_r && !exception_location_en_r) ? soft_score_valid_r : 1'b1;
	end else begin
		finish_r <= 1'b0;
	end
end

// assign odata = (state_cur == S_OUTPUT) ? ((mode_r && !exception_location_en_r)? odata_soft_score_r : hard_decode_error_location_r[output_addr]) : 10'd0;
// assign finish = (state_cur == S_OUTPUT) ? ((mode_r && !exception_location_en_r)? soft_score_valid_r :1'b1):1'b0;
assign odata = odata_r;
assign finish = finish_r;


// assign finish = (state_cur == S_OUTPUT);

always @(*) begin
	case (state_cur)
		S_IDLE: begin
			if (set) begin
				state_nxt = S_INPUT;
			end else begin
				state_nxt = S_IDLE;
			end
		end
		S_INPUT: begin
			if (input_end) begin
				if (mode_r == 1'b0) begin
					state_nxt = S_HARD_DECODE;
				end else begin
					state_nxt = S_SOFT_DECODE_FIND_TWO_MIN;
				end
			end else begin
				state_nxt = S_INPUT;
			end
		end
		S_SOFT_DECODE_FIND_TWO_MIN: begin
			if (find_two_min_pipeline_level_r == 2'd1) begin
				state_nxt = S_SOFT_DECODE_GEN_TEST_PATTERN;
			end else begin
				state_nxt = S_SOFT_DECODE_FIND_TWO_MIN;
			end
		end
		S_SOFT_DECODE_GEN_TEST_PATTERN: begin
      if (tp_done) begin
				state_nxt = S_HARD_DECODE;
			end else begin
				state_nxt = S_SOFT_DECODE_GEN_TEST_PATTERN;
			end
		end
		S_HARD_DECODE: begin
			if (exception_location_en_r) begin
				state_nxt = S_OUTPUT;
			end else if (hard_decode_done) begin
				state_nxt = (mode_r == 1'b1) ? S_SOFT_DECODE_PREPARE_SOFT_SCORE : S_OUTPUT;
			end else begin
				state_nxt = S_HARD_DECODE;
			end
		end
		S_SOFT_DECODE_PREPARE_SOFT_SCORE: begin
			if (prepare_soft_score_done) begin
				state_nxt = (tp_cnt_r == 2'd3) ? S_SOFT_DECODE_EVAL_SCORE : S_SOFT_DECODE_GEN_TEST_PATTERN;
			end else begin
				state_nxt = S_SOFT_DECODE_PREPARE_SOFT_SCORE;
			end
		end
		S_SOFT_DECODE_EVAL_SCORE: begin
			// Placeholder for soft decode states
			state_nxt = S_OUTPUT;
		end
		S_OUTPUT: begin
			if (((!mode_r || exception_location_en_r) && output_cnt_w == hard_decode_error_location_cnt_r) || (mode_r && soft_score_done) ) begin
				state_nxt = S_IDLE;
			end else begin
				state_nxt = S_OUTPUT;
			end
		end
		default: begin
			state_nxt = S_IDLE;
		end
	endcase
end

assign ready = (state_cur == S_INPUT);

endmodule

module bch_hard_decode (
	input clk,
	input rstn,
	input en,
	input mode,
	input [1:0] code,
	// input input_bit,
	input [7:0] idata,
	output reg [9:0] error_location_0,
	output reg [9:0] error_location_1,
	output reg [9:0] error_location_2,
	output reg [9:0] error_location_3,
	output reg valid_out_0,
  output reg valid_out_1,
  output reg valid_out_2,
  output reg valid_out_3,
  output [2:0] valid_sum,
	output done,
	output success
);

	localparam S_IDLE = 3'b000;
	localparam S_SYNDROME = 3'b001;
	localparam S_APB = 3'b010;
	localparam S_CHIEN_SEARCH = 3'b011;
	localparam S_DONE = 3'b100;
	
	reg [2:0] state_nxt;
	reg [2:0] state_cur;

	always @(posedge clk) begin
		if (!rstn) begin
			state_cur <= S_IDLE;
		end else begin
			state_cur <= state_nxt;
		end
	end

	wire [10:0] codeword_len;
	assign codeword_len = (code == 2'd1) ? 11'd64 :
												(code == 2'd2) ? 11'd256 : 11'd1024;

	wire sc_valid;
	wire sc_en;

	// Step 1: Syndrome Calculation
	wire mode_syn = (state_cur == S_SYNDROME || (en && state_cur == S_IDLE)) ? 1'b1 : 1'b0;

	reg [10:0] syndrome_cnt_r;
	wire [10:0] syndrome_cnt_w;
	assign syndrome_cnt_w = syndrome_cnt_r + 4'd8;
	always @(posedge clk) begin
		if (!rstn) begin
			syndrome_cnt_r <= 11'b0;
		end else if (mode_syn && en) begin
			syndrome_cnt_r <= syndrome_cnt_w;
		end else begin
			syndrome_cnt_r <= 11'b0;
		end
	end

	wire syndrome_en = (state_cur == S_SYNDROME) ? 1'b1 : 1'b0;
	wire [9:0] s_out [0:7];
	// bch_syndrome_calculator #(1) u_s1 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0000000010), // alpha^1
	// 	.s_out(s_out[0])
	// );

	// bch_syndrome_calculator #(1) u_s2 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0000000100), // alpha^2
	// 	.s_out(s_out[1])
	// );

	// bch_syndrome_calculator #(2) u_s3 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0000001000), // alpha^3
	// 	.s_out(s_out[2])
	// );

	// bch_syndrome_calculator #(2) u_s4 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0000010000), // alpha^4
	// 	.s_out(s_out[3])
	// );

	// bch_syndrome_calculator #(3) u_s5 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0000100000), // alpha^5
	// 	.s_out(s_out[4])
	// );

	// bch_syndrome_calculator #(3) u_s6 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0001000000), // alpha^6
	// 	.s_out(s_out[5])
	// );

	// bch_syndrome_calculator #(4) u_s7 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0010000000), // alpha^7
	// 	.s_out(s_out[6])
	// );

	// bch_syndrome_calculator #(4) u_s8 (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(syndrome_en),
	// 	.code(code),
	// 	.input_bit(input_bit),
	// 	.alpha_t(10'b0100000000), // alpha^8
	// 	.s_out(s_out[7])
	// );

	// Step 2: Algorithm PB
	wire APB_start = state_cur == S_APB;
	wire APB_done;
	wire [9:0] sigma [0:7];
	AlgorithmPB u_APB(
		.clk(clk),
		.rstn(rstn),
		.start(APB_start),
		.code_mode(code),     // 1: (63,51), 2: (255,239), 3: (1023,983)
		.S1(s_out[0]),
		.S2(s_out[1]),
		.S3(s_out[2]),
		.S4(s_out[3]),
		.S5(s_out[4]),
		.S6(s_out[5]),
		.S7(s_out[6]),
		.S8(s_out[7]),
		.sigma_1(sigma[0]),
		.sigma_2(sigma[1]),
		.sigma_3(sigma[2]),
		.sigma_4(sigma[3]),
		.sigma_5(sigma[4]),
		.sigma_6(sigma[5]),
		.sigma_7(sigma[6]),
		.sigma_8(sigma[7]),
		.done(APB_done)
	);

	reg [10:0] chien_cnt_r;
	wire [10:0] chien_cnt_w;
	wire [10:0] codeword_len_plus_1;
	
	// assign codeword_len_plus_1 = codeword_len + 10'd1;
	assign chien_cnt_w = chien_cnt_r - 4'd8;
	always @(posedge clk) begin
		if (!rstn) begin
			chien_cnt_r <= codeword_len;
		end else if (state_cur == S_CHIEN_SEARCH) begin
			chien_cnt_r <= chien_cnt_w;
		end else begin
			chien_cnt_r <= codeword_len;
		end
	end
	
	wire load_chien = (state_cur == S_CHIEN_SEARCH) ? 1'b1 : 1'b0;
	// wire [7:0] rx_data = {idata[63], idata[55], idata[47], idata[39], idata[31], idata[23], idata[15], idata[7]};
	wire [7:0] rx_data = idata;
	wire [7:0] local_err_loc, local_err_loc_w;
	wire skip_first = (chien_cnt_r == codeword_len) ? 1'b1 : 1'b0;
	assign sc_en = en && (state_cur == S_SYNDROME || state_cur == S_CHIEN_SEARCH || state_cur == S_IDLE) ? 1'b1 : 1'b0;
	Multi_BCH_Dec_Top u_bch_sc (
		.clk(clk),
		.rst_n(rstn),
		.code(code), 
		// Control
		.en(sc_en),
		.refresh(state_cur == S_DONE),
		.mode_syn(mode_syn),       // 1=Syndrome, 0=Chien
		.load_chien((APB_done && (state_cur != S_CHIEN_SEARCH))),
		.skip_first(skip_first),
		// Data
		.rx_data(rx_data),
		.lam1(sigma[0]), .lam2(sigma[1]), .lam3(sigma[2]), .lam4(sigma[3]),
		
		// Output
		.syn1(s_out[0]), .syn2(s_out[1]), .syn3(s_out[2]), .syn4(s_out[3]), .syn5(s_out[4]), .syn6(s_out[5]), .syn7(s_out[6]), .syn8(s_out[7]),
		.err_vector(local_err_loc_w),
		.valid(sc_valid)
	);

	assign local_err_loc = (sc_valid) ? local_err_loc_w : 8'b0;

  reg [2:0] psum [0:7]; // psum[k] = count(err_vector[0] ~ err_vector[k-1])
	wire [1:0] local_err_loc_67_sum, local_err_loc_45_sum, local_err_loc_23_sum;
	wire [2:0] local_err_loc_4567_sum, local_err_loc_123_sum;
	assign local_err_loc_23_sum = local_err_loc[2] + local_err_loc[3];
	assign local_err_loc_45_sum = local_err_loc[4] + local_err_loc[5];
	assign local_err_loc_67_sum = local_err_loc[6] + local_err_loc[7];
	assign local_err_loc_4567_sum = local_err_loc_45_sum + local_err_loc_67_sum;
	assign local_err_loc_123_sum = local_err_loc[1] + local_err_loc_23_sum;
	always @(*) begin
    psum[0] = local_err_loc_123_sum + local_err_loc_4567_sum;
    psum[1] = local_err_loc_23_sum + local_err_loc_4567_sum;
    psum[2] = local_err_loc[3] + local_err_loc_4567_sum;
    psum[3] = local_err_loc_4567_sum;
    psum[4] = local_err_loc[5] + local_err_loc_67_sum;
    psum[5] = {1'b0, local_err_loc_67_sum};
    psum[6] = {2'b00, local_err_loc[7]};
    psum[7] = 0;
  end
  // always @(*) begin
  //   psum[0] = 0;
  //   psum[1] = local_err_loc[0];
  //   psum[2] = local_err_loc[0] + local_err_loc[1];
  //   psum[3] = local_err_loc[0] + local_err_loc[1] + local_err_loc[2];
  //   psum[4] = local_err_loc[0] + local_err_loc[1] + local_err_loc[2] + local_err_loc[3];
  //   psum[5] = psum[4] + local_err_loc[4];
  //   psum[6] = psum[5] + local_err_loc[5];
  //   psum[7] = psum[6] + local_err_loc[6];
  // end

  reg [7:0] is_1st, is_2nd, is_3rd, is_4th;
  integer k;
  always @(*) begin
    for (k=0; k<8; k=k+1) begin
      is_1st[k] = local_err_loc[k] && (psum[k] == 0);
      is_2nd[k] = local_err_loc[k] && (psum[k] == 1);
      is_3rd[k] = local_err_loc[k] && (psum[k] == 2);
      is_4th[k] = local_err_loc[k] && (psum[k] == 3);
    end
  end

  function automatic [3:0] encode_8to3;
    input [7:0] sel;
    begin
      case (1'b1)
        sel[0]: encode_8to3 = 4'd7;
        sel[1]: encode_8to3 = 4'd6;
        sel[2]: encode_8to3 = 4'd5;
        sel[3]: encode_8to3 = 4'd4;
        sel[4]: encode_8to3 = 4'd3;
        sel[5]: encode_8to3 = 4'd2;
        sel[6]: encode_8to3 = 4'd1;
        sel[7]: encode_8to3 = 4'd0;
        default: encode_8to3 = 4'd0;
      endcase
    end
  endfunction



  reg [2:0] error_location_cnt_r;
  wire [2:0] error_location_cnt_w;
  assign error_location_cnt_w = error_location_cnt_r + valid_sum;
  always @(posedge clk) begin
    if (!rstn) begin
      error_location_cnt_r <= 3'd0;
    end else if (state_cur == S_CHIEN_SEARCH) begin
      error_location_cnt_r <= error_location_cnt_w;
    end else if (state_cur == S_DONE) begin
      error_location_cnt_r <= 3'd0;
    end
  end

	
	// Step 3: Chien Search
	wire sigma_non_zero [0:7];
	assign sigma_non_zero[0] = sigma[0] > 0;
	assign sigma_non_zero[1] = sigma[1] > 0;
	assign sigma_non_zero[2] = sigma[2] > 0;
	assign sigma_non_zero[3] = sigma[3] > 0;
	assign sigma_non_zero[4] = sigma[4] > 0;
	assign sigma_non_zero[5] = sigma[5] > 0;
	assign sigma_non_zero[6] = sigma[6] > 0;
	assign sigma_non_zero[7] = sigma[7] > 0;

	wire [1:0] sigma_coeff_t2 = {sigma_non_zero[1], sigma_non_zero[0]};
	wire [3:0] sigma_coeff_t4 = {sigma_non_zero[3], sigma_non_zero[2], sigma_non_zero[1], sigma_non_zero[0]};

	wire sigma_more_than_t_flag = (sigma_non_zero[4] || sigma_non_zero[5] || sigma_non_zero[6] || sigma_non_zero[7]);
	wire sigma_deg_more_than_t = (code == 2'd3) ? sigma_more_than_t_flag : (sigma_non_zero[2] || sigma_non_zero[3] || sigma_more_than_t_flag);

	reg [2:0] sigma_degree_r;
	always @(posedge clk) begin
		if (!rstn) begin
			sigma_degree_r <= 3'd0;
		end else if (APB_done) begin
			if (code == 2'd3) begin
				casez (sigma_coeff_t4)
					4'b1???: sigma_degree_r <= 3'd4;
					4'b01??: sigma_degree_r <= 3'd3;
					4'b001?: sigma_degree_r <= 3'd2;
					4'b0001: sigma_degree_r <= 3'd1;
					4'b0000: sigma_degree_r <= 3'd0;
					default: sigma_degree_r <= 3'd0;
				endcase
			end else begin
				casez (sigma_coeff_t2)
					2'b1?: sigma_degree_r <= 3'd2;
					2'b01: sigma_degree_r <= 3'd1;
					2'b00: sigma_degree_r <= 3'd0;
					default: sigma_degree_r <= 3'd0;
				endcase
			end
		end else if (state_cur == S_SYNDROME) begin
			sigma_degree_r <= 3'd0;
		end
	end

  wire is_1st_total = (state_cur == S_CHIEN_SEARCH) ? |is_1st : 1'b0;
  wire is_2nd_total = (state_cur == S_CHIEN_SEARCH) ? |is_2nd : 1'b0;
  wire is_3rd_total = (state_cur == S_CHIEN_SEARCH) ? |is_3rd : 1'b0;
  wire is_4th_total = (state_cur == S_CHIEN_SEARCH) ? |is_4th : 1'b0;
  assign valid_sum = (sigma_degree_r == 3'd0 && state_cur == S_CHIEN_SEARCH) ? 3'd1 : (is_1st_total + is_2nd_total) + (is_3rd_total + is_4th_total);
  wire [9:0] error_location_0_w;
  always @(*) begin
    if (is_1st_total) begin
      valid_out_0 = 1'b1;
      error_location_0 = chien_cnt_r + {6'd0, encode_8to3(is_1st)};
    end else if (sigma_degree_r == 3'd0 && !sigma_deg_more_than_t) begin
      valid_out_0 = 1'b1;
      error_location_0 = 10'd1023;
    end else begin
      valid_out_0 = 0;
      error_location_0 = 10'd0;
    end
    if (is_2nd_total) begin
      valid_out_1 = 1'b1;
      error_location_1 = chien_cnt_r + {6'd0, encode_8to3(is_2nd)};
    end else begin
      valid_out_1 = 0;
      error_location_1 = 10'd0;
    end
    if (is_3rd_total) begin
      valid_out_2 = 1'b1;
      error_location_2 = chien_cnt_r + {6'd0, encode_8to3(is_3rd)};
    end else begin
      valid_out_2 = 0;
      error_location_2 = 10'd0;
    end
    if (is_4th_total) begin
      valid_out_3 = 1'b1;
      error_location_3 = chien_cnt_r + {6'd0, encode_8to3(is_4th)};
    end else begin
      valid_out_3 = 0;
      error_location_3 = 10'd0;
    end
  end

	// wire chien_en = (state_cur == S_CHIEN_SEARCH) ? 1'b1 : 1'b0;
	// wire chien_valid;
	
	// reg [9:0] chien_cnt_r;
	// wire [9:0] chien_cnt_w;
	// assign chien_cnt_w = chien_cnt_r + 1'b1;
	// always @(posedge clk) begin
	// 	if (!rstn) begin
	// 		chien_cnt_r <= 0;
	// 	end else if (chien_en) begin
	// 		chien_cnt_r <= chien_cnt_w;
	// 	end else begin
	// 		chien_cnt_r <= 0;
	// 	end
	// end
	
  // wire [9:0] chien_error_location_w;
	// bch_chien_searcher u_chien_searcher (
	// 	.clk(clk),
	// 	.rstn(rstn),
	// 	.en(chien_en),
	// 	.code(code),
	// 	.poly_coef0(10'b0000000001), // x^0 coefficient is always 1
	// 	.poly_coef1(sigma[0]),
	// 	.poly_coef2(sigma[1]),
	// 	.poly_coef3(sigma[2]),
	// 	.poly_coef4(sigma[3]),
	// 	.err_location_out(chien_error_location_w),
	// 	.valid(chien_valid)
	// 	);
  
  // assign error_location = (sigma_degree_r == 3'd0) ? 10'd1023 : chien_error_location_w;

	// reg [2:0] error_location_cnt_r;
	// wire [2:0] error_location_cnt_w;
	// assign error_location_cnt_w = error_location_cnt_r + 1'b1;
	// always @(posedge clk) begin
	// 	if (!rstn) begin
	// 		error_location_cnt_r <= 0;
	// 	end else if (chien_valid) begin
	// 		error_location_cnt_r <= error_location_cnt_w;
	// 	end else if (state_cur != S_CHIEN_SEARCH) begin
	// 		error_location_cnt_r <= 0;
	// 	end
	// end
	wire all_errors_found = (error_location_cnt_r >= sigma_degree_r); /* if no err -> cnt_r = 1 */

	// assign valid_out = (state_cur == S_CHIEN_SEARCH && sigma_degree_r == 3'd0) ? 1'b1 : chien_valid;
  
	assign done = (state_cur == S_DONE);
	assign success = all_errors_found && (!sigma_deg_more_than_t);

	always @(*) begin
		case (state_cur)
			S_IDLE: begin
				if (en) begin
					state_nxt = S_SYNDROME;
				end else begin
					state_nxt = S_IDLE;
				end
			end
			S_SYNDROME: begin
				if (syndrome_cnt_w == codeword_len) begin
					state_nxt = S_APB;
				end else begin
					state_nxt = S_SYNDROME;
				end
			end
			S_APB: begin
				if (APB_done) begin
					state_nxt = S_CHIEN_SEARCH;
				end else begin
					state_nxt = S_APB;
				end
			end
			S_CHIEN_SEARCH: begin
				if ((chien_cnt_r == 0) || all_errors_found || sigma_deg_more_than_t) begin
					state_nxt = S_DONE;
				end else begin
					state_nxt = S_CHIEN_SEARCH;
				end
			end
			S_DONE: begin
				if (mode == 1'b0) begin
					state_nxt = S_IDLE;
				end else begin
					state_nxt = S_SYNDROME;
				end
			end
			default: begin
				state_nxt = S_IDLE;
			end
		endcase
	end

endmodule

module bch_syndrome_calculator # (
	parameter T = 1 // for 3-4, only need gf_10 multiplier
 )
 (
	input clk,
	input rstn,
	input en,
	input [1:0] code,
	input input_bit,
	input [9:0] alpha_t,
	output [9:0] s_out
);
	reg [9:0] syndrome_cur;
	wire [9:0] syndrome_nxt;
	always @(posedge clk) begin
		if (!rstn) begin
			syndrome_cur <= 0;
		end else if (en) begin
			syndrome_cur <= syndrome_nxt;
		end else begin
			syndrome_cur <= 0;
		end
	end

	wire [9:0] mult_a = syndrome_cur;
	wire [9:0] mult_b = alpha_t;
	wire [9:0] mult_out;

	generate
		if (T >= 3 && T <= 4) begin: gf_10_mult
			gf10_poly_mult_mastrovito u_gf10_mult (
				.poly_a(mult_a),
				.poly_b(mult_b),
				.poly_out(mult_out)
			);
		end else begin: gf_6_8_10_mult
			bch_gf_multiplier u_gf_mult (
				.code(code),
				.a(mult_a),
				.b(mult_b),
				.gf_mult_out(mult_out)
			);
		end
	endgenerate

	assign syndrome_nxt = mult_out  ^ {9'b0, input_bit}; // gf add;
	assign s_out = syndrome_nxt;

endmodule

module bch_gf_multiplier (
	input [1:0] code,
	input [9:0] a, // polynomial
	input [9:0] b, // polynomial
	output reg [9:0] gf_mult_out
);
	wire [5:0] out6;
	wire [7:0] out8;
	wire [9:0] out10;

	gf6_poly_mult_mastrovito  u_m6  (.poly_a(a[5:0]), .poly_b(b[5:0]), .poly_out(out6));
	gf8_poly_mult_mastrovito  u_m8  (.poly_a(a[7:0]), .poly_b(b[7:0]), .poly_out(out8));
	gf10_poly_mult_mastrovito u_m10 (.poly_a(a[9:0]), .poly_b(b[9:0]), .poly_out(out10));

	always @(*) begin
			case(code)
					2'd1: gf_mult_out = {4'b0, out6};
					2'd2: gf_mult_out = {2'b0, out8};
					2'd3: gf_mult_out = out10;
					default: gf_mult_out = 0;
			endcase
	end

endmodule

module bch_gf_inverse (
	input [1:0] code,
	input [9:0] poly_in,
	output reg [9:0] gf_inverse_out
);
	wire [5:0] out6;
	wire [7:0] out8;
	wire [9:0] out10;

	gf6_inv_poly u_inv6 (
		.poly(poly_in[5:0]),
		.inverse(out6)
	);

	gf8_inv_poly u_inv8 (
		.poly(poly_in[7:0]),
		.inverse(out8)
	);

	gf10_inv_poly u_inv10 (
		.poly(poly_in[9:0]),
		.inverse(out10)
	);

	always @(*) begin
			case(code)
					2'd1: gf_inverse_out = {4'b0, out6};
					2'd2: gf_inverse_out = {2'b0, out8};
					2'd3: gf_inverse_out = out10;
					default: gf_inverse_out = 0;
			endcase
	end
endmodule

module bch_chien_searcher (
	input clk,
	input rstn,
	input en,
	input [1:0] code,
	input [9:0] poly_coef0,
	input [9:0] poly_coef1,
	input [9:0] poly_coef2,
	input [9:0] poly_coef3, // for t=4
	input [9:0] poly_coef4, // for t=4
	output reg [9:0] err_location_out, // error location
	output reg valid
);

	reg [9:0] error_location_r;
	wire [9:0] error_location_w;
	assign error_location_w = error_location_r + 1'b1;
	always @(posedge clk) begin
		if (!rstn) begin
			error_location_r <= 0; // alpha^0
		end else if (en) begin
			error_location_r <= error_location_w;
		end else begin
			error_location_r <= 0;
		end
	end

	reg [9:0] acc_mult_r [0:3];
	wire [9:0] acc_mult_w [0:3];
	always @(posedge clk) begin
		if (!rstn) begin
			acc_mult_r[0] <= poly_coef1;
			acc_mult_r[1] <= poly_coef2;
			acc_mult_r[2] <= poly_coef3;
			acc_mult_r[3] <= poly_coef4;
		end else if (en) begin
			acc_mult_r[0] <= acc_mult_w[0];
			acc_mult_r[1] <= acc_mult_w[1];
			acc_mult_r[2] <= acc_mult_w[2];
			acc_mult_r[3] <= acc_mult_w[3];
		end else begin
			acc_mult_r[0] <= poly_coef1;
			acc_mult_r[1] <= poly_coef2;
			acc_mult_r[2] <= poly_coef3;
			acc_mult_r[3] <= poly_coef4;
		end
	end

	wire [9:0] gf_inverse_alpha[0:3];
	assign gf_inverse_alpha[0] = (code == 2'd1) ? 10'b100001 : // alpha^-1, GF(2^6)
														(code == 2'd2) ? 10'b10001110 : // alpha^-1, GF(2^8)
														10'b1000000100;                  // alpha^-1, GF(2^10)
	assign gf_inverse_alpha[1] = (code == 2'd1) ? 10'b110001 : // alpha^-2
														(code == 2'd2) ? 10'b01000111 : // alpha^-2
														10'b0100000010;                  // alpha^-2
	assign gf_inverse_alpha[2] = 10'b0010000001; // alpha^-3, GF(2^10)
	assign gf_inverse_alpha[3] = 10'b1001000100; // alpha^-4, GF(2^10)
	// bch_gf_inverse u_gf_inv1 (
	// 	.code(code),
	// 	.poly_in(10'b0000000010), // alpha^1
	// 	.gf_inverse_out(gf_inverse_alpha[0])
	// );
	// bch_gf_inverse u_gf_inv2 (
	// 	.code(code),
	// 	.poly_in(10'b0000000100), // alpha^2
	// 	.gf_inverse_out(gf_inverse_alpha[1])
	// );
	// bch_gf_inverse u_gf_inv3 (
	// 	.code(code),
	// 	.poly_in(10'b0000001000), // alpha^3
	// 	.gf_inverse_out(gf_inverse_alpha[2])
	// );
	// bch_gf_inverse u_gf_inv4 (
	// 	.code(code),
	// 	.poly_in(10'b0000010000), // alpha^4
	// 	.gf_inverse_out(gf_inverse_alpha[3])
	// );

	bch_gf_multiplier u_gf_mult1 (
		.code(code),
		.a(acc_mult_r[0]),
		.b(gf_inverse_alpha[0]), // alpha^-1
		.gf_mult_out(acc_mult_w[0])
	);
	bch_gf_multiplier u_gf_mult2 (
		.code(code),
		.a(acc_mult_r[1]),
		.b(gf_inverse_alpha[1]), // alpha^-2
		.gf_mult_out(acc_mult_w[1])
	);
	gf10_poly_mult_mastrovito u_gf_mult_3 (
		.poly_a(acc_mult_r[2]),
		.poly_b(gf_inverse_alpha[2]), // alpha^-3
		.poly_out(acc_mult_w[2])
	);
	gf10_poly_mult_mastrovito u_gf_mult_4 (
		.poly_a(acc_mult_r[3]),
		.poly_b(gf_inverse_alpha[3]), // alpha^-4
		.poly_out(acc_mult_w[3])
	);

	wire [9:0] gf_add_t2 = acc_mult_r[0] ^ acc_mult_r[1];
	wire [9:0] gf_add_t4 = gf_add_t2 ^ acc_mult_r[2] ^ acc_mult_r[3];
	wire err_found = (code == 2'd3) ? (gf_add_t4 == poly_coef0) : (gf_add_t2 == poly_coef0);

	always @(*) begin
		if (en) begin
			if (err_found) begin
				err_location_out = error_location_r;
				valid = 1'b1;
			end else begin
				err_location_out = 10'b0;
				valid = 1'b0;
			end
		end else begin
			err_location_out = 10'b0;
			valid = 1'b0;
		end
	end

endmodule

// module data_storage_unit #(
//     parameter N = 1023
// )(
//     input clk,
//     input rstn,
//     // Write Interface (For Input State)
//     input we,
//     input [9:0] wr_addr, 				// address to write LLR (8 bytes at a time)
//     input [63:0] llr_in,
//     // Read Interface (For Syndrome Calculator)
//     input [9:0] rd_addr,
//     output hard_bit_out, 				// for syndrome calculation
//     output [63:0] rd_byte_out
// );
//   	reg [7:0] mem [0:N-1];
// 		wire [9:0] wr_addrs [0:7];
// 	  assign wr_addrs[0] = wr_addr;
// 	  assign wr_addrs[1] = wr_addr + 10'd1;
// 	  assign wr_addrs[2] = wr_addr + 10'd2;
// 	  assign wr_addrs[3] = wr_addr + 10'd3;
// 	  assign wr_addrs[4] = wr_addr + 10'd4;
// 	  assign wr_addrs[5] = wr_addr + 10'd5;
// 	  assign wr_addrs[6] = wr_addr + 10'd6;
// 	  assign wr_addrs[7] = wr_addr + 10'd7;
// 	  integer i;
//     always @(posedge clk) begin
// 				if (!rstn) begin
// 						for (i = 0; i < N; i = i + 1) begin
// 								mem[i] <= 8'b0;
// 						end
// 				end else if (we) begin
//             mem[wr_addrs[0]] <= llr_in[63:56];
//             mem[wr_addrs[1]] <= llr_in[55:48];
// 						mem[wr_addrs[2]] <= llr_in[47:40];
// 						mem[wr_addrs[3]] <= llr_in[39:32];
// 						mem[wr_addrs[4]] <= llr_in[31:24];
// 						mem[wr_addrs[5]] <= llr_in[23:16];
// 						mem[wr_addrs[6]] <= llr_in[15:8];
// 						mem[wr_addrs[7]] <= llr_in[7:0];
//         end
//     end

//     assign rd_byte_out = {mem[rd_addr], mem[rd_addr + 10'd1], mem[rd_addr + 10'd2], mem[rd_addr + 10'd3],
//                            mem[rd_addr + 10'd4], mem[rd_addr + 10'd5], mem[rd_addr + 10'd6], mem[rd_addr + 10'd7]};
//     wire [7:0] read_data = mem[rd_addr];
    
//     // Hard Decision bit
//     wire original_bit = read_data[7]; 
//     assign hard_bit_out = original_bit;

    
// endmodule

module bch_test_pattern_generator (
  input clk,
  input rstn,
  input en,
  input [1:0] code,
  input [63:0] llr_current_8_bytes,
	input [10:0] tp_idx_r,
  input [1:0] tp_cnt,
  input [9:0] global_idx_1st,
  input [9:0] global_idx_2nd,
  output test_pattern_out_0,
	output test_pattern_out_1,
	output test_pattern_out_2,
	output test_pattern_out_3,
	output test_pattern_out_4,
	output test_pattern_out_5,
	output test_pattern_out_6,
	output test_pattern_out_7,
  output done
);
  

	wire [9:0] tp_addrs [0:7];
	assign tp_addrs[0] = tp_idx_r;
	assign tp_addrs[1] = tp_idx_r + 10'd1;
	assign tp_addrs[2] = tp_idx_r + 10'd2;
	assign tp_addrs[3] = tp_idx_r + 10'd3;
	assign tp_addrs[4] = tp_idx_r + 10'd4;
	assign tp_addrs[5] = tp_idx_r + 10'd5;
	assign tp_addrs[6] = tp_idx_r + 10'd6;
	assign tp_addrs[7] = tp_idx_r + 10'd7;

	wire [7:0] rx_data = {llr_current_8_bytes[63], llr_current_8_bytes[55], llr_current_8_bytes[47], llr_current_8_bytes[39], 
												llr_current_8_bytes[31], llr_current_8_bytes[23], llr_current_8_bytes[15], llr_current_8_bytes[7]};

  // always @(*) begin
  //   if (en) begin
  //     test_pattern_out = llr_in;
  //     case (tp_cnt)
  //       2'd1: begin
  //         test_pattern_out[global_idx_1st] = ~llr_in[global_idx_1st];
  //       end
  //       2'd2: begin
  //         test_pattern_out[global_idx_2nd] = ~llr_in[global_idx_2nd];
  //       end
  //       2'd3: begin
  //         test_pattern_out[global_idx_1st] = ~llr_in[global_idx_1st];
  //         test_pattern_out[global_idx_2nd] = ~llr_in[global_idx_2nd];
  //       end
  //       default: begin
  //         test_pattern_out = llr_in;
  //       end
  //     endcase
  //   end else begin
  //     test_pattern_out = llr_in;
  //   end
  // end

	reg test_pattern_outs[0:7];
	assign test_pattern_out_0 = test_pattern_outs[0];
	assign test_pattern_out_1 = test_pattern_outs[1];
	assign test_pattern_out_2 = test_pattern_outs[2];
	assign test_pattern_out_3 = test_pattern_outs[3];
	assign test_pattern_out_4 = test_pattern_outs[4];
	assign test_pattern_out_5 = test_pattern_outs[5];
	assign test_pattern_out_6 = test_pattern_outs[6];
	assign test_pattern_out_7 = test_pattern_outs[7];
	integer i;
  always @(*) begin
		for (i=0; i<8; i=i+1) begin
			case (tp_cnt)
				2'd0: begin
					test_pattern_outs[i] = rx_data[i];
				end
				2'd1: begin
					if (tp_addrs[i] == global_idx_1st) begin
						test_pattern_outs[i] = ~rx_data[i];
					end else begin
						test_pattern_outs[i] = rx_data[i];
					end
				end
				2'd2: begin
					if (tp_addrs[i] == global_idx_2nd) begin
						test_pattern_outs[i] = ~rx_data[i];
					end else begin
						test_pattern_outs[i] = rx_data[i];
					end
				end
				2'd3: begin
					if (tp_addrs[i] == global_idx_1st || tp_addrs[i] == global_idx_2nd) begin
						test_pattern_outs[i] = ~rx_data[i];
					end else begin
						test_pattern_outs[i] = rx_data[i];
					end
				end
				default: begin
					test_pattern_outs[i] = rx_data[i];
				end
			endcase
		end
  end

	// reg test_pattern_out_r [0:7];
	// always @(posedge clk) begin
	// 	if (!rstn) begin
	// 		test_pattern_out_r[0] <= 1'b0;
	// 		test_pattern_out_r[1] <= 1'b0;
	// 		test_pattern_out_r[2] <= 1'b0;
	// 		test_pattern_out_r[3] <= 1'b0;
	// 		test_pattern_out_r[4] <= 1'b0;
	// 		test_pattern_out_r[5] <= 1'b0;
	// 		test_pattern_out_r[6] <= 1'b0;
	// 		test_pattern_out_r[7] <= 1'b0;
	// 	end else if (en) begin
	// 		test_pattern_out_r[0] <= test_pattern_outs[0];
	// 		test_pattern_out_r[1] <= test_pattern_outs[1];
	// 		test_pattern_out_r[2] <= test_pattern_outs[2];
	// 		test_pattern_out_r[3] <= test_pattern_outs[3];
	// 		test_pattern_out_r[4] <= test_pattern_outs[4];
	// 		test_pattern_out_r[5] <= test_pattern_outs[5];
	// 		test_pattern_out_r[6] <= test_pattern_outs[6];
	// 		test_pattern_out_r[7] <= test_pattern_outs[7];
	// 	end else begin
	// 		test_pattern_out_r[0] <= 1'b0;
	// 		test_pattern_out_r[1] <= 1'b0;
	// 		test_pattern_out_r[2] <= 1'b0;
	// 		test_pattern_out_r[3] <= 1'b0;
	// 		test_pattern_out_r[4] <= 1'b0;
	// 		test_pattern_out_r[5] <= 1'b0;
	// 		test_pattern_out_r[6] <= 1'b0;
	// 		test_pattern_out_r[7] <= 1'b0;
	// 	end
	// end

	// assign test_pattern_out_0 = test_pattern_out_r[0];
	// assign test_pattern_out_1 = test_pattern_out_r[1];
	// assign test_pattern_out_2 = test_pattern_out_r[2];
	// assign test_pattern_out_3 = test_pattern_out_r[3];
	// assign test_pattern_out_4 = test_pattern_out_r[4];
	// assign test_pattern_out_5 = test_pattern_out_r[5];
	// assign test_pattern_out_6 = test_pattern_out_r[6];
	// assign test_pattern_out_7 = test_pattern_out_r[7];

  wire [10:0] codeword_len;
  assign codeword_len = (code == 2'd1) ? 11'd64 :
                        (code == 2'd2) ? 11'd256 : 11'd1024;

	// reg done_r;
	// always @(posedge clk) begin
	// 	if (!rstn) begin
	// 		done_r <= 1'b0;
	// 	end else if (tp_idx_r == codeword_len) begin
	// 		done_r <= 1'b1;
	// 	end else begin
	// 		done_r <= 1'b0;
	// 	end
	// end
  // assign done = done_r;
	assign done = (tp_idx_r == codeword_len) ? 1'b1 : 1'b0;												

endmodule