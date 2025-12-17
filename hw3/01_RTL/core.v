
module core (                       //Don't modify interface
	input      		i_clk,
	input      		i_rst_n,
	input    	  	i_in_valid,
	input 	[31: 0] i_in_data,

	output			o_in_ready,

	output	[ 7: 0]	o_out_data1,
	output	[ 7: 0]	o_out_data2,
	output	[ 7: 0]	o_out_data3,
	output	[ 7: 0]	o_out_data4,

	output	[11: 0] o_out_addr1,
	output	[11: 0] o_out_addr2,
	output	[11: 0] o_out_addr3,
	output	[11: 0] o_out_addr4,

	output 			o_out_valid1,
	output 			o_out_valid2,
	output 			o_out_valid3,
	output 			o_out_valid4,

	output 			o_exe_finish
);

reg rst_1, rst_2;
wire rst_n;
assign rst_n = rst_2;
always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		rst_1 <= 1'b0;
		rst_2 <= 1'b0;
	end else begin
		rst_1 <= 1'b1;
		rst_2 <= rst_1;
	end
end


/* Image: 64x64, each pixel 8 bits
 * Sram: 512x8, 8 banks
 * CEN | WEN | DataOut   | Mode
 * H   | X   | Last Data | Standby
 * L   | L   | Data In   | Write
 * L   | H   | Sram Data | Read
 *
 * Barcode
 * Value  | 128C         | Pattern       | Width
 * ----------------------------------------------
 *   1	  | 01           | 11001101100   | 222122
 *   2	  | 02           | 11001100110   | 222221
 *   3	  | 03 					 | 10010011000   | 121223
 *   105	| Start Code C | 11010011100   | 211232
 *   _ 		| Stop Code    | 1100011101011 | 2331112
 */

localparam S_IDLE = 3'b000;
localparam S_LOAD_IMG = 3'b001;
// localparam S_EXEC_BARCODE = 3'b010;
localparam S_OUTPUT_BARCODE = 3'b010;
localparam S_LOAD_WEIGHT = 3'b011;
localparam S_EXEC_CONV = 3'b100;
// localparam S_OUTPUT_RESULT = 3'b101;
localparam S_FINISH = 3'b101;

reg [2:0] state, next_state;

/* Input Registers */
reg [31:0] i_in_data_reg;
reg        i_in_valid_reg;

/* Image SRAM */
reg [11:0] base_addr;
wire [11:0] next_base_addr;
reg input_sram_en; /* 1234, 5678 then loop */
wire [8:0] img_sram_addr [0:7]; // 8 banks
reg [8:0] img_in_sram_addr[0:1]; // For loading input image
// reg [7:0] img_sram_din [0:7];
wire [7:0] img_sram_dout [0:7];
wire img_sram_wen [0:7];

/* Barcode 
 * cnt -> the number of consecutive same bits
 * cnt0 -> [0:56], cnt1 -> [1:57], cnt2 -> [2:58], cnt3 -> [3:59], cnt4 -> [4:60], cnt5 -> [5:61], cnt6 -> [6:62], cnt7 -> [7:63]
 */
// localparam BARCODE_01_SYMBOL = 11'b00110110011; // Reversed
// localparam BARCODE_02_SYMBOL = 11'b01100110011; // Reversed
// localparam BARCODE_03_SYMBOL = 11'b00011001001; // Reversed
// localparam BARCODE_START_SYMBOL = 11'b00111001011; // Reversed
// localparam BARCODE_STOP_SYMBOL  = 13'b1101011100011; // Reversed
localparam BARCODE_01_SYMBOL = 11'b11001101100; // Normal
localparam BARCODE_02_SYMBOL = 11'b11001100110; // Normal
localparam BARCODE_03_SYMBOL = 11'b10010011000; // Normal
localparam BARCODE_START_SYMBOL = 11'b11010011100; // Normal
localparam BARCODE_STOP_SYMBOL  = 13'b1100011101011; // Normal

reg [5:0] barcode_col_counter;
wire [5:0] next_barcode_col_counter;
reg [3:0] barcode_range_counter[0:7], next_barcode_range_counter[0:7];
reg [63:0] barcode_row_shift_reg;
wire [3:0] lsb_four_bits;

reg barcode_valid_config_r, barcode_found_r, barcode_found_w;
wire barcode_valid_config_w;
reg [1:0] kernel_size_r, stride_size_r, dilation_size_r, kernel_size_w, stride_size_w, dilation_size_w;

/* Weight */
reg [7:0] window_buffer [0:4][0:7]; // 5 rows, 8 banks
reg [3:0] conv_weight_base_addr;
wire [3:0] next_conv_weight_base_addr;
reg [7:0] conv_weight [0:8]; // 3x3 kernel, 8 bits each, sign bit + 7 bits fraction
wire [3:0] conv_weight_addr_0, conv_weight_addr_1, conv_weight_addr_2, conv_weight_addr_3;

wire conv_in_valid[0:3];
wire [11:0] conv_in_addr[0:3], conv_out_addr[0:3];
reg [7:0] conv_data_0 [0:8], conv_data_1 [0:8], conv_data_2 [0:8], conv_data_3 [0:8];
wire [7:0] conv_out[0:3];
wire conv_out_valid[0:3];

// reg [13:0] conv_pixel_count;
// wire [13:0] next_conv_pixel_count;
wire conv_finish;

/* Convolution */
/* Prepare data window for 4 convolutions in parallel 
* 64 pixels per row, 64 rows total
*/
reg column_mapping_ctrl, column_mapping_ctrl_next;
reg [6:0] conv_scan_row, conv_scan_row_next;
reg [5:0] conv_scan_col, conv_scan_col_next;
reg [2:0] conv_addr_offset[0:7], next_conv_addr_offset[0:7];

reg [7:0] conv_downsampled_out [0:3];
reg conv_downsampled_valid [0:3];
reg [11:0] conv_downsampled_addr [0:3];

reg [7:0] conv_out_data_reg [0:3];
reg conv_out_valid_reg [0:3];
reg [11:0] conv_out_addr_reg [0:3];

integer a, b;
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		for (a = 0; a < 5; a = a + 1) begin
			for (b = 0; b < 8; b = b + 1) begin
				window_buffer[a][b] <= 8'd0;
			end
		end
	end else begin
		if (state == S_EXEC_CONV) begin
			/* New Row 
			 * If col == 0, pad two zeros at the leftmost
			 * x x S0 S1 S2 S3 S4 S5
			 * Else, no padding
			 * S2 S3 S4 S5 S6 S7 S0 S1 (column_mapping_ctrl == 1)
			 * S6 S7 S0 S1 S2 S3 S4 S5 (column_mapping_ctrl == 0)
			 * S2 S3 S4 S5 S6 S7 S0 S1
			 * S6 S7 S0 S1 S2 S3 S4 S5
			 */
			if (conv_scan_col == 6'd0 ) begin
				if (conv_scan_row >= 7'd65) begin
					for (b = 0; b < 6; b = b + 1) begin
						window_buffer[4][b+2] <= 8'd0;
					end
				end else if (conv_scan_row >= 6'd1) begin
					for (b = 0; b < 6; b = b + 1) begin
						window_buffer[4][b+2] <= img_sram_dout[b];
					end
				end
			end else begin
				if (column_mapping_ctrl == 1'b1) begin
					/* Load New Row */
					if (conv_scan_row >= 7'd65) begin
						for (b = 0; b < 8; b = b + 1) begin
							window_buffer[4][b] <= 8'd0;
						end
					end else if (conv_scan_row >= 7'd1) begin
						window_buffer[4][0] <= img_sram_dout[2];
						window_buffer[4][1] <= img_sram_dout[3];
						window_buffer[4][2] <= img_sram_dout[4];
						window_buffer[4][3] <= img_sram_dout[5];
						window_buffer[4][4] <= img_sram_dout[6];
						window_buffer[4][5] <= img_sram_dout[7];
						window_buffer[4][6] <= (conv_scan_col != 6'd60) ? img_sram_dout[0] : 8'd0;
						window_buffer[4][7] <= (conv_scan_col != 6'd60) ? img_sram_dout[1] : 8'd0;
					end
				end else begin
					/* Load New Row */
					if (conv_scan_row >= 7'd65) begin
						for (b = 0; b < 8; b = b + 1) begin
							window_buffer[4][b] <= 8'd0;
						end
					end else if (conv_scan_row >= 7'd1) begin
						window_buffer[4][0] <= img_sram_dout[6];
						window_buffer[4][1] <= img_sram_dout[7];
						window_buffer[4][2] <= img_sram_dout[0];
						window_buffer[4][3] <= img_sram_dout[1];
						window_buffer[4][4] <= img_sram_dout[2];
						window_buffer[4][5] <= img_sram_dout[3];
						window_buffer[4][6] <= img_sram_dout[4];
						window_buffer[4][7] <= img_sram_dout[5];
					end
				end
			end

			if (conv_scan_row == 6'd0) begin
				/* Clean Up */
				for (a = 0; a < 4; a = a + 1) begin
					for (b = 0; b < 8; b = b + 1) begin
						window_buffer[a][b] <= 8'd0;
					end
				end
			end else begin
				/* Shift Up */
				for (a = 0; a < 4; a = a + 1) begin
					for (b = 0; b < 8; b = b + 1) begin
						window_buffer[a][b] <= window_buffer[a+1][b];
					end
				end
			end
			
		end else begin
			for (a = 0; a < 5; a = a + 1) begin
				for (b = 0; b < 8; b = b + 1) begin
					window_buffer[a][b] <= 8'd0;
				end
			end
		end
	end
end

localparam CONV_DATA_PRELOAD_CYCLES = 3'd3;
localparam CONV_DATA_ROW_ADJUSTMENT = CONV_DATA_PRELOAD_CYCLES + 3'd1;
/* assign conv_in_valid */
assign conv_in_valid[0] = (conv_scan_row > CONV_DATA_PRELOAD_CYCLES) ? 1'b1 : 1'b0;
assign conv_in_valid[1] = (conv_scan_row > CONV_DATA_PRELOAD_CYCLES) ? 1'b1 : 1'b0;
assign conv_in_valid[2] = (conv_scan_row > CONV_DATA_PRELOAD_CYCLES) ? 1'b1 : 1'b0;
assign conv_in_valid[3] = (conv_scan_row > CONV_DATA_PRELOAD_CYCLES) ? 1'b1 : 1'b0;

/* assign conv_in_addr */
assign conv_in_addr[0] = (conv_scan_row - CONV_DATA_ROW_ADJUSTMENT) << 6 | (conv_scan_col);
assign conv_in_addr[1] = (conv_scan_row - CONV_DATA_ROW_ADJUSTMENT) << 6 | (conv_scan_col) | 1'b1;
assign conv_in_addr[2] = (conv_scan_row - CONV_DATA_ROW_ADJUSTMENT) << 6 | (conv_scan_col) | 2'b10;
assign conv_in_addr[3] = (conv_scan_row - CONV_DATA_ROW_ADJUSTMENT) << 6 | (conv_scan_col) | 2'b11;

always @(*) begin
	/* assign conv_data 
	 * conv_0 center at (2, 2)
	 * conv_1 center at (2, 3)
	 * conv_2 center at (2, 4)
	 * conv_3 center at (2, 5)
	 * data_0 to left-top, data_8 to right-bottom
	 */
	if (dilation_size_r == 2'b01) begin
		/* Dilation 1 */
		conv_data_0[0] = window_buffer[1][1];
		conv_data_0[1] = window_buffer[1][2];
		conv_data_0[2] = window_buffer[1][3];
		conv_data_0[3] = window_buffer[2][1];
		conv_data_0[4] = window_buffer[2][2];
		conv_data_0[5] = window_buffer[2][3];
		conv_data_0[6] = window_buffer[3][1];
		conv_data_0[7] = window_buffer[3][2];
		conv_data_0[8] = window_buffer[3][3];

		conv_data_1[0] = window_buffer[1][2];
		conv_data_1[1] = window_buffer[1][3];
		conv_data_1[2] = window_buffer[1][4];
		conv_data_1[3] = window_buffer[2][2];
		conv_data_1[4] = window_buffer[2][3];
		conv_data_1[5] = window_buffer[2][4];
		conv_data_1[6] = window_buffer[3][2];
		conv_data_1[7] = window_buffer[3][3];
		conv_data_1[8] = window_buffer[3][4];

		conv_data_2[0] = window_buffer[1][3];
		conv_data_2[1] = window_buffer[1][4];
		conv_data_2[2] = window_buffer[1][5];
		conv_data_2[3] = window_buffer[2][3];
		conv_data_2[4] = window_buffer[2][4];
		conv_data_2[5] = window_buffer[2][5];
		conv_data_2[6] = window_buffer[3][3];
		conv_data_2[7] = window_buffer[3][4];
		conv_data_2[8] = window_buffer[3][5];

		conv_data_3[0] = window_buffer[1][4];
		conv_data_3[1] = window_buffer[1][5];
		conv_data_3[2] = window_buffer[1][6];
		conv_data_3[3] = window_buffer[2][4];
		conv_data_3[4] = window_buffer[2][5];
		conv_data_3[5] = window_buffer[2][6];
		conv_data_3[6] = window_buffer[3][4];
		conv_data_3[7] = window_buffer[3][5];
		conv_data_3[8] = window_buffer[3][6];
	end else begin
		/* Dilation 2 */
		conv_data_0[0] = window_buffer[0][0];
		conv_data_0[1] = window_buffer[0][2];
		conv_data_0[2] = window_buffer[0][4];
		conv_data_0[3] = window_buffer[2][0];	
		conv_data_0[4] = window_buffer[2][2];
		conv_data_0[5] = window_buffer[2][4];
		conv_data_0[6] = window_buffer[4][0];
		conv_data_0[7] = window_buffer[4][2];
		conv_data_0[8] = window_buffer[4][4];

		conv_data_1[0] = window_buffer[0][1];
		conv_data_1[1] = window_buffer[0][3];
		conv_data_1[2] = window_buffer[0][5];
		conv_data_1[3] = window_buffer[2][1];
		conv_data_1[4] = window_buffer[2][3];
		conv_data_1[5] = window_buffer[2][5];
		conv_data_1[6] = window_buffer[4][1];
		conv_data_1[7] = window_buffer[4][3];
		conv_data_1[8] = window_buffer[4][5];

		conv_data_2[0] = window_buffer[0][2];
		conv_data_2[1] = window_buffer[0][4];
		conv_data_2[2] = window_buffer[0][6];
		conv_data_2[3] = window_buffer[2][2];
		conv_data_2[4] = window_buffer[2][4];
		conv_data_2[5] = window_buffer[2][6];
		conv_data_2[6] = window_buffer[4][2];
		conv_data_2[7] = window_buffer[4][4];
		conv_data_2[8] = window_buffer[4][6];

		conv_data_3[0] = window_buffer[0][3];
		conv_data_3[1] = window_buffer[0][5];
		conv_data_3[2] = window_buffer[0][7];
		conv_data_3[3] = window_buffer[2][3];
		conv_data_3[4] = window_buffer[2][5];
		conv_data_3[5] = window_buffer[2][7];
		conv_data_3[6] = window_buffer[4][3];
		conv_data_3[7] = window_buffer[4][5];
		conv_data_3[8] = window_buffer[4][7];
	end
end

always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		conv_out_addr_reg[0] <= 12'd0;
		conv_out_addr_reg[1] <= 12'd0;
		conv_out_addr_reg[2] <= 12'd0;
		conv_out_addr_reg[3] <= 12'd0;

		conv_out_data_reg[0] <= 8'd0;
		conv_out_data_reg[1] <= 8'd0;
		conv_out_data_reg[2] <= 8'd0;
		conv_out_data_reg[3] <= 8'd0;

		conv_out_valid_reg[0] <= 1'b0;
		conv_out_valid_reg[1] <= 1'b0;
		conv_out_valid_reg[2] <= 1'b0;
		conv_out_valid_reg[3] <= 1'b0;
	end else begin
		conv_out_addr_reg[0] <= conv_downsampled_addr[0];
		conv_out_addr_reg[1] <= conv_downsampled_addr[1];
		conv_out_addr_reg[2] <= conv_downsampled_addr[2];
		conv_out_addr_reg[3] <= conv_downsampled_addr[3];

		conv_out_data_reg[0] <= conv_downsampled_out[0];
		conv_out_data_reg[1] <= conv_downsampled_out[1];
		conv_out_data_reg[2] <= conv_downsampled_out[2];
		conv_out_data_reg[3] <= conv_downsampled_out[3];

		conv_out_valid_reg[0] <= conv_downsampled_valid[0];
		conv_out_valid_reg[1] <= conv_downsampled_valid[1];
		conv_out_valid_reg[2] <= conv_downsampled_valid[2];
		conv_out_valid_reg[3] <= conv_downsampled_valid[3];
	end
end

// wire [4:0] conv_down_sampled_column_bits;
// wire [6:0] conv_down_sampled_row_bits;
// assign conv_down_sampled_column_bits = conv_out_addr[0][5:1];
// assign conv_down_sampled_row_bits = {1'b0, conv_out_addr[0][11:6]};
wire conv_down_sampled_valid_bit1, conv_down_sampled_valid_bit2;
assign conv_down_sampled_valid_bit1 = conv_scan_row[0] == 1'b0 ? conv_out_valid[0] : 1'b0;
assign conv_down_sampled_valid_bit2 = conv_scan_row[0] == 1'b0 ? conv_out_valid[2] : 1'b0;
always @(*) begin
	/* Down sampling when stride is 2 */
	if (stride_size_r == 2'b01) begin
		conv_downsampled_out[0] = conv_out[0];
		conv_downsampled_out[1] = conv_out[1];
		conv_downsampled_out[2] = conv_out[2];
		conv_downsampled_out[3] = conv_out[3];

		conv_downsampled_valid[0] = conv_out_valid[0];
		conv_downsampled_valid[1] = conv_out_valid[1];
		conv_downsampled_valid[2] = conv_out_valid[2];
		conv_downsampled_valid[3] = conv_out_valid[3];
		
		conv_downsampled_addr[0] = conv_out_addr[0];
		conv_downsampled_addr[1] = conv_out_addr[1];
		conv_downsampled_addr[2] = conv_out_addr[2];
		conv_downsampled_addr[3] = conv_out_addr[3];
	end else begin
		conv_downsampled_out[0] = conv_out[0];
		conv_downsampled_out[1] = conv_out[2];
		conv_downsampled_out[2] = 8'd0;
		conv_downsampled_out[3] = 8'd0;

		conv_downsampled_valid[0] = conv_down_sampled_valid_bit1;
		conv_downsampled_valid[1] = conv_down_sampled_valid_bit2;
		conv_downsampled_valid[2] = 1'b0;
		conv_downsampled_valid[3] = 1'b0;

		conv_downsampled_addr[0] = {2'b00, conv_out_addr[0][11:7], conv_out_addr[0][5:1]};
		conv_downsampled_addr[1] = {2'b00, conv_out_addr[2][11:7], conv_out_addr[2][5:1]};
		conv_downsampled_addr[2] = 12'd0;
		conv_downsampled_addr[3] = 12'd0;
	end
end

Convolution_3x3 conv_0 (
	.i_clk(i_clk),
	.i_rst_n(rst_n),
	.i_data_window_0(conv_data_0[0]),
	.i_data_window_1(conv_data_0[1]),
	.i_data_window_2(conv_data_0[2]),
	.i_data_window_3(conv_data_0[3]),
	.i_data_window_4(conv_data_0[4]),
	.i_data_window_5(conv_data_0[5]),
	.i_data_window_6(conv_data_0[6]),
	.i_data_window_7(conv_data_0[7]),
	.i_data_window_8(conv_data_0[8]),
	.i_weight_0(conv_weight[0]),
	.i_weight_1(conv_weight[1]),
	.i_weight_2(conv_weight[2]),
	.i_weight_3(conv_weight[3]),
	.i_weight_4(conv_weight[4]),
	.i_weight_5(conv_weight[5]),
	.i_weight_6(conv_weight[6]),
	.i_weight_7(conv_weight[7]),
	.i_weight_8(conv_weight[8]),
	.i_in_valid(conv_in_valid[0]),
	.i_conv_in_addr(conv_in_addr[0]),
	.o_conv_result(conv_out[0]),
	.o_conv_valid(conv_out_valid[0]),
	.o_conv_out_addr(conv_out_addr[0])
);

Convolution_3x3 conv_1 (
	.i_clk(i_clk),
	.i_rst_n(rst_n),
	.i_data_window_0(conv_data_1[0]),
	.i_data_window_1(conv_data_1[1]),
	.i_data_window_2(conv_data_1[2]),
	.i_data_window_3(conv_data_1[3]),
	.i_data_window_4(conv_data_1[4]),
	.i_data_window_5(conv_data_1[5]),
	.i_data_window_6(conv_data_1[6]),
	.i_data_window_7(conv_data_1[7]),
	.i_data_window_8(conv_data_1[8]),
	.i_weight_0(conv_weight[0]),
	.i_weight_1(conv_weight[1]),
	.i_weight_2(conv_weight[2]),
	.i_weight_3(conv_weight[3]),
	.i_weight_4(conv_weight[4]),
	.i_weight_5(conv_weight[5]),
	.i_weight_6(conv_weight[6]),
	.i_weight_7(conv_weight[7]),
	.i_weight_8(conv_weight[8]),
	.i_in_valid(conv_in_valid[1]),
	.i_conv_in_addr(conv_in_addr[1]),
	.o_conv_result(conv_out[1]),
	.o_conv_valid(conv_out_valid[1]),
	.o_conv_out_addr(conv_out_addr[1])
);

Convolution_3x3 conv_2 (
	.i_clk(i_clk),
	.i_rst_n(rst_n),
	.i_data_window_0(conv_data_2[0]),
	.i_data_window_1(conv_data_2[1]),
	.i_data_window_2(conv_data_2[2]),
	.i_data_window_3(conv_data_2[3]),
	.i_data_window_4(conv_data_2[4]),
	.i_data_window_5(conv_data_2[5]),
	.i_data_window_6(conv_data_2[6]),
	.i_data_window_7(conv_data_2[7]),
	.i_data_window_8(conv_data_2[8]),
	.i_weight_0(conv_weight[0]),
	.i_weight_1(conv_weight[1]),
	.i_weight_2(conv_weight[2]),
	.i_weight_3(conv_weight[3]),
	.i_weight_4(conv_weight[4]),
	.i_weight_5(conv_weight[5]),
	.i_weight_6(conv_weight[6]),
	.i_weight_7(conv_weight[7]),
	.i_weight_8(conv_weight[8]),
	.i_in_valid(conv_in_valid[2]),
	.i_conv_in_addr(conv_in_addr[2]),
	.o_conv_result(conv_out[2]),
	.o_conv_valid(conv_out_valid[2]),
	.o_conv_out_addr(conv_out_addr[2])
);

Convolution_3x3 conv_3 (
	.i_clk(i_clk),
	.i_rst_n(rst_n),
	.i_data_window_0(conv_data_3[0]),
	.i_data_window_1(conv_data_3[1]),
	.i_data_window_2(conv_data_3[2]),
	.i_data_window_3(conv_data_3[3]),
	.i_data_window_4(conv_data_3[4]),
	.i_data_window_5(conv_data_3[5]),
	.i_data_window_6(conv_data_3[6]),
	.i_data_window_7(conv_data_3[7]),
	.i_data_window_8(conv_data_3[8]),
	.i_weight_0(conv_weight[0]),
	.i_weight_1(conv_weight[1]),
	.i_weight_2(conv_weight[2]),
	.i_weight_3(conv_weight[3]),
	.i_weight_4(conv_weight[4]),
	.i_weight_5(conv_weight[5]),
	.i_weight_6(conv_weight[6]),
	.i_weight_7(conv_weight[7]),
	.i_weight_8(conv_weight[8]),
	.i_in_valid(conv_in_valid[3]),
	.i_conv_in_addr(conv_in_addr[3]),
	.o_conv_result(conv_out[3]),
	.o_conv_valid(conv_out_valid[3]),
	.o_conv_out_addr(conv_out_addr[3])
);


assign conv_finish = (stride_size_r == 2'b01) ? (conv_out_addr_reg[3] >= 13'd4095 && conv_out_valid_reg[3]) : (conv_out_addr_reg[1] >= 13'd1023 && conv_out_valid_reg[1]);
// assign next_conv_pixel_count = (stride_size_r == 2'b01) ? (conv_pixel_count + 7'd4) : (conv_pixel_count + 7'd1);
// assign conv_finish = (stride_size_r == 2'b01) ? (conv_pixel_count >= 13'd4096) : (conv_pixel_count >= 13'd1024);
// always @(posedge i_clk or negedge rst_n) begin
// 	if (!rst_n) begin
// 		conv_pixel_count <= 13'd0;
// 	end else begin
// 		if (state == S_EXEC_CONV && ((stride_size_r == 2'b01 && conv_pixel_count < 13'd4096) || (stride_size_r == 2'b10 && conv_pixel_count < 13'd1024)) && (conv_scan_row > CONV_DATA_PRELOAD_CYCLES)) begin
// 			conv_pixel_count <= next_conv_pixel_count;
// 		end
// 	end
// end

/* Sequential */
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		state <= S_IDLE;
	end else begin
		state <= next_state;
	end
end

always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		i_in_data_reg <= 32'd0;
		i_in_valid_reg <= 1'b0;
	end else begin
		i_in_data_reg <= i_in_data;
		i_in_valid_reg <= i_in_valid;
	end
end

always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		input_sram_en <= 1'b1;
	end else begin
		if (state == S_LOAD_IMG) begin
			input_sram_en <= ~input_sram_en;
		end else begin
			input_sram_en <= 1'b1;
		end
	end
end

// assign lsb_reg_addr_0 = base_addr + 2'b00;
// assign lsb_reg_addr_1 = base_addr + 2'b01;
// assign lsb_reg_addr_2 = base_addr + 2'b10;
// assign lsb_reg_addr_3 = base_addr + 2'b11;

assign next_base_addr = (base_addr < 12'd4092) ? (base_addr + 12'd4) : base_addr;


assign img_sram_addr[0] = (state == S_LOAD_IMG && input_sram_en) ? img_in_sram_addr[0] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[0] : img_in_sram_addr[0]);
assign img_sram_addr[1] = (state == S_LOAD_IMG && input_sram_en) ? img_in_sram_addr[0] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[1] : img_in_sram_addr[0]);
assign img_sram_addr[2] = (state == S_LOAD_IMG && input_sram_en) ? img_in_sram_addr[0] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[2] : img_in_sram_addr[0]);
assign img_sram_addr[3] = (state == S_LOAD_IMG && input_sram_en) ? img_in_sram_addr[0] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[3] : img_in_sram_addr[0]);
assign img_sram_addr[4] = (state == S_LOAD_IMG && ~input_sram_en) ? img_in_sram_addr[1] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[4] : img_in_sram_addr[1]);
assign img_sram_addr[5] = (state == S_LOAD_IMG && ~input_sram_en) ? img_in_sram_addr[1] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[5] : img_in_sram_addr[1]);
assign img_sram_addr[6] = (state == S_LOAD_IMG && ~input_sram_en) ? img_in_sram_addr[1] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[6] : img_in_sram_addr[1]);
assign img_sram_addr[7] = (state == S_LOAD_IMG && ~input_sram_en) ? img_in_sram_addr[1] : (state == S_EXEC_CONV ? conv_scan_row * 8 + conv_addr_offset[7] : img_in_sram_addr[1]);

integer j, k;
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		img_in_sram_addr[0] <= 9'd0;
		img_in_sram_addr[1] <= 9'd0;
		base_addr <= 12'd0;
	end else begin
		if (state == S_LOAD_IMG) begin
			if (input_sram_en) begin
				img_in_sram_addr[0] <= (img_in_sram_addr[0] < 9'd511) ? (img_in_sram_addr[0] + 1'b1) : img_in_sram_addr[0];
				base_addr <= next_base_addr;
			end else begin
				img_in_sram_addr[1] <= (img_in_sram_addr[1] < 9'd511) ? (img_in_sram_addr[1] + 1'b1) : img_in_sram_addr[1];
				base_addr <= next_base_addr;
			end
		end
	end
end

assign lsb_four_bits = {i_in_data_reg[24], i_in_data_reg[16], i_in_data_reg[8], i_in_data_reg[0]};
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		barcode_row_shift_reg <= 64'd0;
	end else begin
		if (state == S_LOAD_IMG) begin
			barcode_row_shift_reg <= {barcode_row_shift_reg[59:0], lsb_four_bits};
		end
	end
end

wire [3:0] barcode_lsb_four_bits_cmp;
assign barcode_lsb_four_bits_cmp = ~(barcode_row_shift_reg[63:60] ^ lsb_four_bits);
always @(*) begin
	/* Update Barcode range counter */
	if (barcode_col_counter < 6'd4) begin
		casez (barcode_lsb_four_bits_cmp)
			4'b0000: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
			4'b??01: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = barcode_range_counter[3] + 1'b1;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
			4'b?011: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = barcode_range_counter[2] + 1'b1;
				next_barcode_range_counter[3] = barcode_range_counter[3] + 1'b1;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
			4'b0111: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = barcode_range_counter[1] + 1'b1;
				next_barcode_range_counter[2] = barcode_range_counter[2] + 1'b1;
				next_barcode_range_counter[3] = barcode_range_counter[3] + 1'b1;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
			4'b1111: begin
				next_barcode_range_counter[0] = barcode_range_counter[0] + 1'b1;
				next_barcode_range_counter[1] = barcode_range_counter[1] + 1'b1;
				next_barcode_range_counter[2] = barcode_range_counter[2] + 1'b1;
				next_barcode_range_counter[3] = barcode_range_counter[3] + 1'b1;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
			default: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = barcode_range_counter[7];
			end
		endcase
	end else if (barcode_col_counter < 6'd8) begin
		casez (barcode_lsb_four_bits_cmp)
			4'b0000: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b??01: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = barcode_range_counter[7] + 1'b1;
			end
			4'b?011: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = barcode_range_counter[6] + 1'b1;
				next_barcode_range_counter[7] = barcode_range_counter[7] + 1'b1;
			end
			4'b0111: begin
				next_barcode_range_counter[0] = 4'd0;
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = barcode_range_counter[5] + 1'b1;
				next_barcode_range_counter[6] = barcode_range_counter[6] + 1'b1;
				next_barcode_range_counter[7] = barcode_range_counter[7] + 1'b1;
			end
			4'b1111: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = barcode_range_counter[4] + 1'b1;
				next_barcode_range_counter[5] = barcode_range_counter[5] + 1'b1;
				next_barcode_range_counter[6] = barcode_range_counter[6] + 1'b1;
				next_barcode_range_counter[7] = barcode_range_counter[7] + 1'b1;
			end
			default: begin
				for (k = 0; k < 8; k = k + 1) begin
					next_barcode_range_counter[k] = 4'd0;
				end
			end
		endcase
	end else if (barcode_col_counter < 6'd56) begin
		/* col 8 to col 55 */
		if (&barcode_lsb_four_bits_cmp) begin
			for (k = 0; k < 8; k = k + 1) begin
				next_barcode_range_counter[k] = barcode_range_counter[k];
			end
		end else begin
			for (k = 0; k < 8; k = k + 1) begin
				next_barcode_range_counter[k] = 4'd0;
			end
		end
	end else if (barcode_col_counter < 6'd60) begin
		/* col 56 to col 59 */
		casez (barcode_lsb_four_bits_cmp)
			4'b0000: begin
				for (k = 0; k < 8; k = k + 1) begin
					next_barcode_range_counter[k] = 4'd0;
				end
			end
			4'b10??: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = 4'd0;
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b110?: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = 4'd0;
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b1110: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = 4'd0;
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b1111: begin
				for (k = 0; k < 8; k = k + 1) begin
					next_barcode_range_counter[k] = barcode_range_counter[k];
				end
			end
			default: begin
				for (k = 0; k < 8; k = k + 1) begin
					next_barcode_range_counter[k] = 4'd0;
				end
			end
		endcase
	end else begin
		/* col 60 to col 63 */
		casez (barcode_lsb_four_bits_cmp)
			4'b0000: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end 
			4'b10??: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b110?: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b1110: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = barcode_range_counter[4];
				next_barcode_range_counter[5] = barcode_range_counter[5];
				next_barcode_range_counter[6] = barcode_range_counter[6];
				next_barcode_range_counter[7] = 4'd0;
			end
			4'b1111: begin
				for (k = 0; k < 8; k = k + 1) begin
					next_barcode_range_counter[k] = barcode_range_counter[k];
				end
			end
			default: begin
				next_barcode_range_counter[0] = barcode_range_counter[0];
				next_barcode_range_counter[1] = barcode_range_counter[1];
				next_barcode_range_counter[2] = barcode_range_counter[2];
				next_barcode_range_counter[3] = barcode_range_counter[3];
				next_barcode_range_counter[4] = 4'd0;
				next_barcode_range_counter[5] = 4'd0;
				next_barcode_range_counter[6] = 4'd0;
				next_barcode_range_counter[7] = 4'd0;
			end
		endcase
	end
end

always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		kernel_size_r <= 2'b00;
		stride_size_r <= 2'b00;
		dilation_size_r <= 2'b00;
		barcode_found_r <= 1'b0;
		barcode_valid_config_r <= 1'b0;
	end else begin
		if (state == S_LOAD_IMG && !barcode_found_r) begin
			kernel_size_r <= kernel_size_w;
			stride_size_r <= stride_size_w;
			dilation_size_r <= dilation_size_w;
			barcode_found_r <= barcode_found_w;
			barcode_valid_config_r <= barcode_valid_config_w;
		end
	end
end

integer c;
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		conv_scan_row <= 7'd0;
		conv_scan_col <= 6'd0;
		for (c = 0; c < 8; c = c + 1) begin
			conv_addr_offset[c] <= 3'd0;
		end
		column_mapping_ctrl <= 1'b0;
	end else begin
		if (state == S_EXEC_CONV) begin
			conv_scan_row <= conv_scan_row_next;
			conv_scan_col <= conv_scan_col_next;
			column_mapping_ctrl <= column_mapping_ctrl_next;
			/* Left Rotate Address Offset by 2 */
			for (c = 0; c < 8; c = c + 1) begin
				conv_addr_offset[c] <= next_conv_addr_offset[c];
			end
		end
	end
end

always @(*) begin
	if (conv_scan_row == 7'd67) begin
		/* Pending CONV_DATA_PRELOAD_CYCLES cycles to finish last convolution */
		conv_scan_row_next = 7'd0;
		conv_scan_col_next = conv_scan_col + 6'd4;

		if (conv_scan_col == 6'd0) begin
			/* Left Rotate Address Offset by 2 */
			for (c = 0; c < 6; c = c + 1) begin
				next_conv_addr_offset[c+2] = conv_addr_offset[c];
			end
			next_conv_addr_offset[0] = conv_addr_offset[6] + 3'd1;
			next_conv_addr_offset[1] = conv_addr_offset[7] + 3'd1;
		end else begin
			/* Left Rotate Address Offset by 4 */
			for (c = 0; c < 4; c = c + 1) begin
				next_conv_addr_offset[c+4] = conv_addr_offset[c];
			end
			for (c = 0; c < 4; c = c + 1) begin
				next_conv_addr_offset[c] = conv_addr_offset[c+4] + 3'd1;
			end
		end
		column_mapping_ctrl_next = ~column_mapping_ctrl;
	end else begin
		conv_scan_col_next = conv_scan_col;
		conv_scan_row_next = conv_scan_row + 1'b1;
		for (c = 0; c < 8; c = c + 1) begin
			next_conv_addr_offset[c] = conv_addr_offset[c];
		end
		column_mapping_ctrl_next = column_mapping_ctrl;
	end
end

assign next_barcode_col_counter = (state == S_LOAD_IMG) ? barcode_col_counter + 6'd4 : barcode_col_counter;

integer n;
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		for (n = 0; n < 8; n = n + 1) begin
			barcode_range_counter[n] <= 8'd0;
		end
		barcode_col_counter <= 6'd0;
	end else begin
		for (n = 0; n < 8; n = n + 1) begin
			barcode_range_counter[n] <= next_barcode_range_counter[n];
		end
		barcode_col_counter <= next_barcode_col_counter;
	end
end

reg [10:0] barcode_start_symbol, barcode_kernel_symbol, barcode_stride_symbol, barcode_dilation_symbol;
reg [12:0] barcode_stop_symbol;
// wire [10:0] barcode_start_symbol[0:7], barcode_kernel_symbol[0:7], barcode_stride_symbol[0:7], barcode_dilation_symbol[0:7];
// wire [12:0] barcode_stop_symbol[0:7];
reg ten_pixels_detected;

// assign barcode_start_symbol[0] = barcode_row_shift_reg[63:53];
// assign barcode_kernel_symbol[0] = barcode_row_shift_reg[52:42];
// assign barcode_stride_symbol[0] = barcode_row_shift_reg[41:31];
// assign barcode_dilation_symbol[0] = barcode_row_shift_reg[30:20];
// assign barcode_stop_symbol[0] = barcode_row_shift_reg[19:7];

// assign barcode_start_symbol[1] = barcode_row_shift_reg[62:52];
// assign barcode_kernel_symbol[1] = barcode_row_shift_reg[51:41];
// assign barcode_stride_symbol[1] = barcode_row_shift_reg[40:30];
// assign barcode_dilation_symbol[1] = barcode_row_shift_reg[29:19];
// assign barcode_stop_symbol[1] = barcode_row_shift_reg[18:6];

// assign barcode_start_symbol[2] = barcode_row_shift_reg[61:51];
// assign barcode_kernel_symbol[2] = barcode_row_shift_reg[50:40];
// assign barcode_stride_symbol[2] = barcode_row_shift_reg[39:29];
// assign barcode_dilation_symbol[2] = barcode_row_shift_reg[28:18];
// assign barcode_stop_symbol[2] = barcode_row_shift_reg[17:5];

// assign barcode_start_symbol[3] = barcode_row_shift_reg[60:50];
// assign barcode_kernel_symbol[3] = barcode_row_shift_reg[49:39];
// assign barcode_stride_symbol[3] = barcode_row_shift_reg[38:28];
// assign barcode_dilation_symbol[3] = barcode_row_shift_reg[27:17];
// assign barcode_stop_symbol[3] = barcode_row_shift_reg[16:4];

// assign barcode_start_symbol[4] = barcode_row_shift_reg[59:49];
// assign barcode_kernel_symbol[4] = barcode_row_shift_reg[48:38];
// assign barcode_stride_symbol[4] = barcode_row_shift_reg[37:27];
// assign barcode_dilation_symbol[4] = barcode_row_shift_reg[26:16];
// assign barcode_stop_symbol[4] = barcode_row_shift_reg[15:3];

// assign barcode_start_symbol[5] = barcode_row_shift_reg[58:48];
// assign barcode_kernel_symbol[5] = barcode_row_shift_reg[47:37];
// assign barcode_stride_symbol[5] = barcode_row_shift_reg[36:26];
// assign barcode_dilation_symbol[5] = barcode_row_shift_reg[25:15];
// assign barcode_stop_symbol[5] = barcode_row_shift_reg[14:2];

// assign barcode_start_symbol[6] = barcode_row_shift_reg[57:47];
// assign barcode_kernel_symbol[6] = barcode_row_shift_reg[46:36];
// assign barcode_stride_symbol[6] = barcode_row_shift_reg[35:25];
// assign barcode_dilation_symbol[6] = barcode_row_shift_reg[25:15];
// assign barcode_stop_symbol[6] = barcode_row_shift_reg[13:1];

// assign barcode_start_symbol[7] = barcode_row_shift_reg[56:46];
// assign barcode_kernel_symbol[7] = barcode_row_shift_reg[45:35];
// assign barcode_stride_symbol[7] = barcode_row_shift_reg[34:24];
// assign barcode_dilation_symbol[7] = barcode_row_shift_reg[24:14];
// assign barcode_stop_symbol[7] = barcode_row_shift_reg[12:0];

// always @(*) begin
// 	case (4'd9) // synopsys parallel_case
// 		next_barcode_range_counter[0]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[63:53];
// 			barcode_kernel_symbol = barcode_row_shift_reg[52:42];
// 			barcode_stride_symbol = barcode_row_shift_reg[41:31];
// 			barcode_dilation_symbol = barcode_row_shift_reg[30:20];
// 			barcode_stop_symbol = barcode_row_shift_reg[19:7];
// 			ten_pixels_detected = 1'b1;
// 		end 
// 		next_barcode_range_counter[1]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[62:52];
// 			barcode_kernel_symbol = barcode_row_shift_reg[51:41];
// 			barcode_stride_symbol = barcode_row_shift_reg[40:30];
// 			barcode_dilation_symbol = barcode_row_shift_reg[29:19];
// 			barcode_stop_symbol = barcode_row_shift_reg[18:6];
// 			ten_pixels_detected = 1'b1;
// 		end 
// 		next_barcode_range_counter[2]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[61:51];
// 			barcode_kernel_symbol = barcode_row_shift_reg[50:40];
// 			barcode_stride_symbol = barcode_row_shift_reg[39:29];
// 			barcode_dilation_symbol = barcode_row_shift_reg[28:18];
// 			barcode_stop_symbol = barcode_row_shift_reg[17:5];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		next_barcode_range_counter[3]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[60:50];
// 			barcode_kernel_symbol = barcode_row_shift_reg[49:39];
// 			barcode_stride_symbol = barcode_row_shift_reg[38:28];
// 			barcode_dilation_symbol = barcode_row_shift_reg[27:17];
// 			barcode_stop_symbol = barcode_row_shift_reg[16:4];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		next_barcode_range_counter[4]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[59:49];
// 			barcode_kernel_symbol = barcode_row_shift_reg[48:38];
// 			barcode_stride_symbol = barcode_row_shift_reg[37:27];
// 			barcode_dilation_symbol = barcode_row_shift_reg[26:16];
// 			barcode_stop_symbol = barcode_row_shift_reg[15:3];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		next_barcode_range_counter[5]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[58:48];
// 			barcode_kernel_symbol = barcode_row_shift_reg[47:37];
// 			barcode_stride_symbol = barcode_row_shift_reg[36:26];
// 			barcode_dilation_symbol = barcode_row_shift_reg[25:15];
// 			barcode_stop_symbol = barcode_row_shift_reg[14:2];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		next_barcode_range_counter[6]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[57:47];
// 			barcode_kernel_symbol = barcode_row_shift_reg[46:36];
// 			barcode_stride_symbol = barcode_row_shift_reg[35:25];
// 			barcode_dilation_symbol = barcode_row_shift_reg[24:14];
// 			barcode_stop_symbol = barcode_row_shift_reg[13:1];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		next_barcode_range_counter[7]: begin
// 			barcode_start_symbol = barcode_row_shift_reg[56:46];
// 			barcode_kernel_symbol = barcode_row_shift_reg[45:35];
// 			barcode_stride_symbol = barcode_row_shift_reg[34:24];
// 			barcode_dilation_symbol = barcode_row_shift_reg[23:13];
// 			barcode_stop_symbol = barcode_row_shift_reg[12:0];
// 			ten_pixels_detected = 1'b1;
// 		end
// 		default: begin
// 			barcode_start_symbol = 11'd0;
// 			barcode_kernel_symbol = 11'd0;
// 			barcode_stride_symbol = 11'd0;
// 			barcode_dilation_symbol = 11'd0;
// 			barcode_stop_symbol = 13'd0;
// 			ten_pixels_detected = 1'b0;
// 		end
// 	endcase
// end
always @(*) begin
	if (next_barcode_range_counter[0] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[63:53];
		barcode_kernel_symbol = barcode_row_shift_reg[52:42];
		barcode_stride_symbol = barcode_row_shift_reg[41:31];
		barcode_dilation_symbol = barcode_row_shift_reg[30:20];
		barcode_stop_symbol = barcode_row_shift_reg[19:7];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[1] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[62:52];
		barcode_kernel_symbol = barcode_row_shift_reg[51:41];
		barcode_stride_symbol = barcode_row_shift_reg[40:30];
		barcode_dilation_symbol = barcode_row_shift_reg[29:19];
		barcode_stop_symbol = barcode_row_shift_reg[18:6];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[2] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[61:51];
		barcode_kernel_symbol = barcode_row_shift_reg[50:40];
		barcode_stride_symbol = barcode_row_shift_reg[39:29];
		barcode_dilation_symbol = barcode_row_shift_reg[28:18];
		barcode_stop_symbol = barcode_row_shift_reg[17:5];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[3] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[60:50];
		barcode_kernel_symbol = barcode_row_shift_reg[49:39];
		barcode_stride_symbol = barcode_row_shift_reg[38:28];
		barcode_dilation_symbol = barcode_row_shift_reg[27:17];
		barcode_stop_symbol = barcode_row_shift_reg[16:4];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[4] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[59:49];
		barcode_kernel_symbol = barcode_row_shift_reg[48:38];
		barcode_stride_symbol = barcode_row_shift_reg[37:27];
		barcode_dilation_symbol = barcode_row_shift_reg[26:16];
		barcode_stop_symbol = barcode_row_shift_reg[15:3];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[5] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[58:48];
		barcode_kernel_symbol = barcode_row_shift_reg[47:37];
		barcode_stride_symbol = barcode_row_shift_reg[36:26];
		barcode_dilation_symbol = barcode_row_shift_reg[25:15];
		barcode_stop_symbol = barcode_row_shift_reg[14:2];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[6] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[57:47];
		barcode_kernel_symbol = barcode_row_shift_reg[46:36];
		barcode_stride_symbol = barcode_row_shift_reg[35:25];
		barcode_dilation_symbol = barcode_row_shift_reg[24:14];
		barcode_stop_symbol = barcode_row_shift_reg[13:1];
		ten_pixels_detected = 1'b1;
	end else if (next_barcode_range_counter[7] == 4'd9) begin
		barcode_start_symbol = barcode_row_shift_reg[56:46];
		barcode_kernel_symbol = barcode_row_shift_reg[45:35];
		barcode_stride_symbol = barcode_row_shift_reg[34:24];
		barcode_dilation_symbol = barcode_row_shift_reg[23:13];
		barcode_stop_symbol = barcode_row_shift_reg[12:0];
		ten_pixels_detected = 1'b1;
	end else begin
		barcode_start_symbol = 11'd0;
		barcode_kernel_symbol = 11'd0;
		barcode_stride_symbol = 11'd0;
		barcode_dilation_symbol = 11'd0;
		barcode_stop_symbol = 13'd0;
		ten_pixels_detected = 1'b0;
	end
end

// assign barcode_start_symbol = {lsb_four_bits, barcode_row_shift_reg[59:53]};
// assign barcode_kernel_symbol = barcode_row_shift_reg[52:42];
// assign barcode_stride_symbol = barcode_row_shift_reg[41:31];
// assign barcode_dilation_symbol = barcode_row_shift_reg[30:20];
// assign barcode_stop_symbol = barcode_row_shift_reg[19:7];
reg kernel_valid, stride_valid, dilation_valid;
always @(*) begin
	if (ten_pixels_detected) begin
		if (barcode_start_symbol == BARCODE_START_SYMBOL && barcode_stop_symbol == BARCODE_STOP_SYMBOL)
			barcode_found_w = 1'b1;
		else
			barcode_found_w = 1'b0;
		if (barcode_kernel_symbol == BARCODE_03_SYMBOL) begin
			kernel_size_w = 2'b11;
			kernel_valid = 1'b1;
		end else begin
			kernel_size_w = 2'b00;
			kernel_valid = 1'b0;
		end
		if (barcode_stride_symbol == BARCODE_01_SYMBOL) begin
			stride_size_w = 2'b01;
			stride_valid = 1'b1;
		end else if (barcode_stride_symbol == BARCODE_02_SYMBOL) begin
			stride_size_w = 2'b10;
			stride_valid = 1'b1;
		end else begin
			stride_size_w = 2'b00;
			stride_valid = 1'b0;
		end
		if (barcode_dilation_symbol == BARCODE_01_SYMBOL) begin
			dilation_size_w = 2'b01;
			dilation_valid = 1'b1;
		end else if (barcode_dilation_symbol == BARCODE_02_SYMBOL) begin
			dilation_size_w = 2'b10;
			dilation_valid = 1'b1;
		end else begin
			dilation_size_w = 2'b00;
			dilation_valid = 1'b0;
		end
	end else begin
		barcode_found_w = 1'b0;
		kernel_size_w = 2'b00;
		stride_size_w = 2'b00;
		dilation_size_w = 2'b00;
		kernel_valid = 1'b0;
		stride_valid = 1'b0;
		dilation_valid = 1'b0;
	end
end

assign barcode_valid_config_w = kernel_valid & stride_valid & dilation_valid & barcode_found_w;

// always @(*) begin
// 	if (barcode_range_counter[0] == 4'd10) begin
// 		barcode_start_symbol = {lsb_four_bits, barcode_row_shift_reg[63:57]};
// 		barcode_kernel_symbol = barcode_row_shift_reg[56:46];
// 		barcode_stride_symbol = barcode_row_shift_reg[45:35];
// 		barcode_dilation_symbol = barcode_row_shift_reg[34:24];
// 		barcode_stop_symbol = barcode_row_shift_reg[23:11];
// 	end else if (barcode_range_counter[1] == 4'd10) begin
// 		barcode_start_symbol = {lsb_four_bits, barcode_row_shift_reg[63:57]};
// 		barcode_kernel_symbol = barcode_row_shift_reg[56:46];
// 		barcode_stride_symbol = barcode_row_shift_reg[45:35];
// 		barcode_dilation_symbol = barcode_row_shift_reg[34:24];
// 		barcode_stop_symbol = barcode_row_shift_reg[23:11];
// 	end else if (barcode_range_counter[2] == 4'd10) begin
// 		barcode_start_symbol = {lsb_four_bits, barcode_row_shift_reg[63:57]};
// 		barcode_kernel_symbol = barcode_row_shift_reg[56:46];
// 		barcode_stride_symbol = barcode_row_shift_reg[45:35];
// 		barcode_dilation_symbol = barcode_row_shift_reg[34:24];
// 		barcode_stop_symbol = barcode_row_shift_reg[23:11];
// 	end else if (barcode_range_counter[3] == 4'd10) begin
// 		barcode_start_symbol = {lsb_four_bits, barcode_row_shift_reg[63:57]};
// 		barcode_kernel_symbol = barcode_row_shift_reg[56:46];
// 		barcode_stride_symbol = barcode_row_shift_reg[45:35];
// 		barcode_dilation_symbol = barcode_row_shift_reg[34:24];
// 		barcode_stop_symbol = barcode_row_shift_reg[23:11];
// 	end else if (barcode_range_counter[4] == 4'd10) begin
		
// 	end else if (barcode_range_counter[5] == 4'd10) begin
		
// 	end else if (barcode_range_counter[6] == 4'd10) begin
		
// 	end else if (barcode_range_counter[7] == 4'd10) begin
// 	end else begin
// 	end
// end



/* Weight */
assign conv_weight_addr_0 = conv_weight_base_addr + 4'b0000;
assign conv_weight_addr_1 = conv_weight_base_addr + 4'b0001;
assign conv_weight_addr_2 = conv_weight_base_addr + 4'b0010;
assign conv_weight_addr_3 = conv_weight_base_addr + 4'b0011;

assign next_conv_weight_base_addr = conv_weight_base_addr + 4'd4;

integer m;
always @(posedge i_clk or negedge rst_n) begin
	if (!rst_n) begin
		for (m = 0; m < 9; m = m + 1) begin
			conv_weight[m] <= 8'd0;
		end
		conv_weight_base_addr <= 4'b1100;
	end else begin
		if (state == S_LOAD_WEIGHT) begin
			conv_weight[conv_weight_addr_0] <= i_in_data_reg[31:24];
			if (conv_weight_addr_0 <= 4'd5) begin
				conv_weight[conv_weight_addr_1] <= i_in_data_reg[23:16];
				conv_weight[conv_weight_addr_2] <= i_in_data_reg[15:8];
				conv_weight[conv_weight_addr_3] <= i_in_data_reg[7:0];
			end

			conv_weight_base_addr <= next_conv_weight_base_addr;
		end
	end
end

/* Combinational */
always @(*) begin
	case (state)
		S_IDLE: begin
			if (i_in_valid_reg) begin
				next_state = S_LOAD_IMG;
			end else begin
				next_state = S_IDLE;
			end
		end
		S_LOAD_IMG: begin
			if (!i_in_valid_reg) begin
				next_state = S_OUTPUT_BARCODE;
			end else
				next_state = S_LOAD_IMG;
		end
		// S_EXEC_BARCODE: begin
    //   if (barcode_found_r) begin
    //     next_state = barcode_valid_config_r ? S_OUTPUT_BARCODE : S_FINISH;
    //   end else begin
    //     next_state = S_EXEC_BARCODE;
    //   end
    // end
		S_OUTPUT_BARCODE: begin
			next_state = (barcode_valid_config_r) ? S_LOAD_WEIGHT : S_FINISH;
		end
		S_LOAD_WEIGHT: begin
			if (!i_in_valid)
				next_state = S_EXEC_CONV;
			else
				next_state = S_LOAD_WEIGHT;
		end
		S_EXEC_CONV: begin
			if (conv_finish)
				next_state = S_FINISH;
			else
				next_state = S_EXEC_CONV;
		end
		// S_OUTPUT_RESULT: begin
		// 	next_state = S_FINISH;
		// end
		S_FINISH: begin
			next_state = S_FINISH;
		end
		default: begin
			next_state = S_IDLE;
		end
	endcase
end


// assign bf_data_valid_w = (state == S_EXEC_BARCODE) ? 1'b1 : 1'b0;

assign o_out_valid1 = (state == S_OUTPUT_BARCODE) ? 1'b1 : (state == S_EXEC_CONV) ? conv_out_valid_reg[0] : 1'b0;
assign o_out_valid2 = (state == S_OUTPUT_BARCODE) ? 1'b1 : (state == S_EXEC_CONV) ? conv_out_valid_reg[1] : 1'b0;
assign o_out_valid3 = (state == S_OUTPUT_BARCODE) ? 1'b1 : (state == S_EXEC_CONV) ? conv_out_valid_reg[2] : 1'b0;
assign o_out_valid4 = (state == S_EXEC_CONV) ? conv_out_valid_reg[3] : 1'b0;

assign o_out_addr1 = (state == S_EXEC_CONV) ? conv_out_addr_reg[0] : 12'd0;
assign o_out_addr2 = (state == S_EXEC_CONV) ? conv_out_addr_reg[1] : 12'd0;
assign o_out_addr3 = (state == S_EXEC_CONV) ? conv_out_addr_reg[2] : 12'd0;
assign o_out_addr4 = (state == S_EXEC_CONV) ? conv_out_addr_reg[3] : 12'd0;

// assign o_out_data1 = (barcode_valid_config_r) ? {6'b0, kernel_size_r} : (state == S_EXEC_CONV) ? conv_out_data_reg[0] : 8'b0;
// assign o_out_data2 = (barcode_valid_config_r) ? {6'b0, stride_size_r} : (state == S_EXEC_CONV) ? conv_out_data_reg[1] : 8'b0;
// assign o_out_data3 = (barcode_valid_config_r) ? {6'b0, dilation_size_r} : (state == S_EXEC_CONV) ? conv_out_data_reg[2] : 8'b0;
assign o_out_data1 = (state == S_EXEC_CONV) ? conv_out_data_reg[0] : (barcode_valid_config_r ? {6'b0, kernel_size_r} : 8'b0);
assign o_out_data2 = (state == S_EXEC_CONV) ? conv_out_data_reg[1] : (barcode_valid_config_r ? {6'b0, stride_size_r} : 8'b0);
assign o_out_data3 = (state == S_EXEC_CONV) ? conv_out_data_reg[2] : (barcode_valid_config_r ? {6'b0, dilation_size_r} : 8'b0);
assign o_out_data4 = (state == S_EXEC_CONV) ? conv_out_data_reg[3] : 8'b0;

assign o_exe_finish = (state == S_FINISH) ? 1'b1 : 1'b0;
assign o_in_ready = (state == S_LOAD_IMG || state == S_LOAD_WEIGHT) ? 1'b1 : 1'b0;

/* Image SRAM Write Enable Logic 
 * When loading image:
 *   input_sram_en = 1 -> write to sram 1 to 4
 *   input_sram_en = 0 -> write to sram 5 to 8
 * When convolution or other states:
 *   write enable = 1 (enable read mode)
 */
assign img_sram_wen[0] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b0 : 1'b1) : 1'b1;
assign img_sram_wen[1] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b0 : 1'b1) : 1'b1;
assign img_sram_wen[2] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b0 : 1'b1) : 1'b1;
assign img_sram_wen[3] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b0 : 1'b1) : 1'b1;
assign img_sram_wen[4] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b1 : 1'b0) : 1'b1;
assign img_sram_wen[5] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b1 : 1'b0) : 1'b1;
assign img_sram_wen[6] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b1 : 1'b0) : 1'b1;
assign img_sram_wen[7] = (state == S_LOAD_IMG && i_in_valid_reg) ? (input_sram_en ? 1'b1 : 1'b0) : 1'b1;

sram_512x8 img_sram_1 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[0]),
	.A(img_sram_addr[0]),
	.D(i_in_data_reg[31:24]),
	.Q(img_sram_dout[0])
);

sram_512x8 img_sram_2 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[1]),
	.A(img_sram_addr[1]),
	.D(i_in_data_reg[23:16]),
	.Q(img_sram_dout[1])
);

sram_512x8 img_sram_3 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[2]),
	.A(img_sram_addr[2]),
	.D(i_in_data_reg[15:8]),
	.Q(img_sram_dout[2])
);

sram_512x8 img_sram_4 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[3]),
	.A(img_sram_addr[3]),
	.D(i_in_data_reg[7:0]),
	.Q(img_sram_dout[3])
);

sram_512x8 img_sram_5 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[4]),
	.A(img_sram_addr[4]),
	.D(i_in_data_reg[31:24]),
	.Q(img_sram_dout[4])
);

sram_512x8 img_sram_6 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[5]),
	.A(img_sram_addr[5]),
	.D(i_in_data_reg[23:16]),
	.Q(img_sram_dout[5])
);

sram_512x8 img_sram_7 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[6]),
	.A(img_sram_addr[6]),
	.D(i_in_data_reg[15:8]),
	.Q(img_sram_dout[6])
);

sram_512x8 img_sram_8 (
	.CLK(i_clk),
	.CEN(1'b0),
	.WEN(img_sram_wen[7]),
	.A(img_sram_addr[7]),
	.D(i_in_data_reg[7:0]),
	.Q(img_sram_dout[7])
);

endmodule

module Convolution_3x3 (
	input i_clk,
	input i_rst_n,
	input  [7:0] i_data_window_0,
	input  [7:0] i_data_window_1,
	input  [7:0] i_data_window_2,
	input  [7:0] i_data_window_3,
	input  [7:0] i_data_window_4,
	input  [7:0] i_data_window_5,
	input  [7:0] i_data_window_6,
	input  [7:0] i_data_window_7,
	input  [7:0] i_data_window_8,
	input signed [7:0] i_weight_0,
	input signed [7:0] i_weight_1,
	input signed [7:0] i_weight_2,
	input signed [7:0] i_weight_3,
	input signed [7:0] i_weight_4,
	input signed [7:0] i_weight_5,
	input signed [7:0] i_weight_6,
	input signed [7:0] i_weight_7,
	input signed [7:0] i_weight_8,
	input i_in_valid,
	input [11:0] i_conv_in_addr,
	output [7:0] o_conv_result,
	output o_conv_valid,
	output [11:0] o_conv_out_addr
);

/* The accumulation results should be rounded to the nearest 
 * integer [1]‒ Do not truncate temporary results during computation
 * After rounding, the final results should be clamped to [0, 255] 
 * Weight: 1 bit sign + 7 bits fraction
 * Data:   8 bits unsigned integer
 * Output: 8 bits unsigned integer
 */

localparam DATA_WIDTH = 9;
localparam WEIGHT_WIDTH = 8;
localparam NUM_STAGE = 3;
localparam signed [8:0] MAX_VALUE = 9'sd255;
localparam signed [8:0] MIN_VALUE = 9'sd0;
localparam FRACTION_BITS = 7;

wire signed [8:0] i_data_window_ext[0:8];
assign i_data_window_ext[0] = {1'b0, i_data_window_0};
assign i_data_window_ext[1] = {1'b0, i_data_window_1};
assign i_data_window_ext[2] = {1'b0, i_data_window_2};
assign i_data_window_ext[3] = {1'b0, i_data_window_3};
assign i_data_window_ext[4] = {1'b0, i_data_window_4};
assign i_data_window_ext[5] = {1'b0, i_data_window_5};
assign i_data_window_ext[6] = {1'b0, i_data_window_6};
assign i_data_window_ext[7] = {1'b0, i_data_window_7};
assign i_data_window_ext[8] = {1'b0, i_data_window_8};

/* Input Registers */
reg signed [8:0] data_window_reg[0:8];
reg signed [7:0] weight_reg[0:8];
reg [11:0] conv_in_addr_reg;
reg in_valid_reg;

wire signed [16:0] mult_0, mult_1, mult_2, mult_3, mult_4, mult_5, mult_6, mult_7, mult_8;
reg signed [16:0] mult_reg[0:8];

reg valid_DW_reg[0:NUM_STAGE-2];
reg [11:0] conv_out_addr_DW_reg[0:NUM_STAGE-2];
reg valid_reg;
reg [11:0] conv_out_addr_reg;

wire signed [17:0] sum_01, sum_23, sum_45, sum_67;
wire signed [16:0] sum_8;
reg signed [17:0] sum_reg[0:3];
reg signed [16:0] sum_reg_4;
reg valid_reg2;
reg [11:0] conv_out_addr_reg2;

wire signed [18:0] sum_0123, sum_4567;
reg signed [18:0] sum_reg2[0:1];
reg signed [16:0] sum_reg2_2;
reg valid_reg3;
reg [11:0] conv_out_addr_reg3;

wire signed [19:0] sum_45678;
reg signed [19:0] sum_reg3[0:1];
reg valid_reg4;
reg [11:0] conv_out_addr_reg4;

wire signed [20:0] total_sum;
reg signed [20:0] total_sum_reg;
reg valid_reg5;
reg [11:0] conv_out_addr_reg5;

integer i;
always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		for (i = 0; i < 9; i = i + 1)
			data_window_reg[i] <= 9'sd0;
		for (i = 0; i < 9; i = i + 1) 
			weight_reg[i] <= 8'sd0;
		conv_in_addr_reg <= 12'd0;
		in_valid_reg <= 1'b0;
	end else begin
		data_window_reg[0] <= i_data_window_ext[0];
		data_window_reg[1] <= i_data_window_ext[1];
		data_window_reg[2] <= i_data_window_ext[2];
		data_window_reg[3] <= i_data_window_ext[3];
		data_window_reg[4] <= i_data_window_ext[4];
		data_window_reg[5] <= i_data_window_ext[5];
		data_window_reg[6] <= i_data_window_ext[6];
		data_window_reg[7] <= i_data_window_ext[7];
		data_window_reg[8] <= i_data_window_ext[8];

		weight_reg[0] <= i_weight_0;
		weight_reg[1] <= i_weight_1;
		weight_reg[2] <= i_weight_2;
		weight_reg[3] <= i_weight_3;
		weight_reg[4] <= i_weight_4;
		weight_reg[5] <= i_weight_5;
		weight_reg[6] <= i_weight_6;
		weight_reg[7] <= i_weight_7;
		weight_reg[8] <= i_weight_8;

		conv_in_addr_reg <= i_conv_in_addr;
		in_valid_reg <= i_in_valid;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		mult_reg[0] <= 17'sd0;
		mult_reg[1] <= 17'sd0;
		mult_reg[2] <= 17'sd0;
		mult_reg[3] <= 17'sd0;
		mult_reg[4] <= 17'sd0;
		mult_reg[5] <= 17'sd0;
		mult_reg[6] <= 17'sd0;
		mult_reg[7] <= 17'sd0;
		mult_reg[8] <= 17'sd0;
	end else begin
		mult_reg[0] <= mult_0;
		mult_reg[1] <= mult_1;
		mult_reg[2] <= mult_2;
		mult_reg[3] <= mult_3;
		mult_reg[4] <= mult_4;
		mult_reg[5] <= mult_5;
		mult_reg[6] <= mult_6;
		mult_reg[7] <= mult_7;
		mult_reg[8] <= mult_8;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		sum_reg[0] <= 18'sd0;
		sum_reg[1] <= 18'sd0;
		sum_reg[2] <= 18'sd0;
		sum_reg[3] <= 18'sd0;
		sum_reg_4 <= 17'sd0;
	end else begin
		sum_reg[0] <= sum_01;
		sum_reg[1] <= sum_23;
		sum_reg[2] <= sum_45;
		sum_reg[3] <= sum_67;
		sum_reg_4 <= sum_8;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		sum_reg2[0] <= 19'sd0;
		sum_reg2[1] <= 19'sd0;
		sum_reg2_2 <= 17'sd0;
	end else begin
		sum_reg2[0] <= sum_0123;
		sum_reg2[1] <= sum_4567;
		sum_reg2_2 <= sum_reg_4;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		sum_reg3[0] <= 20'sd0;
		sum_reg3[1] <= 20'sd0;
	end else begin
		sum_reg3[0] <= {sum_reg2[0][18], sum_reg2[0]};
		sum_reg3[1] <= sum_45678;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		total_sum_reg <= 21'sd0;
	end else begin
		total_sum_reg <= total_sum;
	end
end

integer j;
always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		for (j = 0; j < NUM_STAGE-1; j = j + 1)
			valid_DW_reg[j] <= 1'b0;
		valid_reg <= 1'b0;
		valid_reg2 <= 1'b0;
		valid_reg3 <= 1'b0;
		valid_reg4 <= 1'b0;
		valid_reg5 <= 1'b0;
	end else begin
		valid_DW_reg[0] <= in_valid_reg;
		for (j = 1; j < NUM_STAGE-1; j = j + 1)
			valid_DW_reg[j] <= valid_DW_reg[j-1];
		valid_reg <= valid_DW_reg[NUM_STAGE-2];
		valid_reg2 <= valid_reg;
		valid_reg3 <= valid_reg2;
		valid_reg4 <= valid_reg3;
		valid_reg5 <= valid_reg4;
	end
end

always @(posedge i_clk or negedge i_rst_n) begin
	if (!i_rst_n) begin
		for (j = 0; j < NUM_STAGE-1; j = j + 1)
			conv_out_addr_DW_reg[j] <= 12'd0;
		conv_out_addr_reg <= 12'd0;
		conv_out_addr_reg2 <= 12'd0;
		conv_out_addr_reg3 <= 12'd0;
		conv_out_addr_reg4 <= 12'd0;
		conv_out_addr_reg5 <= 12'd0;
	end else begin
		conv_out_addr_DW_reg[0] <= conv_in_addr_reg;
		for (j = 1; j < NUM_STAGE-1; j = j + 1)
			conv_out_addr_DW_reg[j] <= conv_out_addr_DW_reg[j-1];
		conv_out_addr_reg <= conv_out_addr_DW_reg[NUM_STAGE-2];
		conv_out_addr_reg2 <= conv_out_addr_reg;
		conv_out_addr_reg3 <= conv_out_addr_reg2;
		conv_out_addr_reg4 <= conv_out_addr_reg3;
		conv_out_addr_reg5 <= conv_out_addr_reg4;
	end
end

// assign mult_0 = i_data_window_ext[0] * i_weight_0;
// assign mult_1 = i_data_window_ext[1] * i_weight_1;
// assign mult_2 = i_data_window_ext[2] * i_weight_2;
// assign mult_3 = i_data_window_ext[3] * i_weight_3;
// assign mult_4 = i_data_window_ext[4] * i_weight_4;
// assign mult_5 = i_data_window_ext[5] * i_weight_5;
// assign mult_6 = i_data_window_ext[6] * i_weight_6;
// assign mult_7 = i_data_window_ext[7] * i_weight_7;
// assign mult_8 = i_data_window_ext[8] * i_weight_8;
DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_0_inst (
	.A(data_window_reg[0]),
	.B(weight_reg[0]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_0)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_1_inst (
	.A(data_window_reg[1]),
	.B(weight_reg[1]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_1)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_2_inst (
	.A(data_window_reg[2]),
	.B(weight_reg[2]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_2)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_3_inst (
	.A(data_window_reg[3]),
	.B(weight_reg[3]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_3)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_4_inst (
	.A(data_window_reg[4]),
	.B(weight_reg[4]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_4)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_5_inst (
	.A(data_window_reg[5]),
	.B(weight_reg[5]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_5)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_6_inst (
	.A(data_window_reg[6]),
	.B(weight_reg[6]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_6)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_7_inst (
	.A(data_window_reg[7]),
	.B(weight_reg[7]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_7)
);

DW02_mult_3_stage #(DATA_WIDTH, WEIGHT_WIDTH) mult_8_inst (
	.A(data_window_reg[8]),
	.B(weight_reg[8]),
	.TC(1'b1),
	.CLK(i_clk),
	.PRODUCT(mult_8)
);

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_0_inst (
// 	.a(data_window_reg[0]),
// 	.b(weight_reg[0]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_0)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_1_inst (
// 	.a(data_window_reg[1]),
// 	.b(weight_reg[1]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_1)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_2_inst (
// 	.a(data_window_reg[2]),
// 	.b(weight_reg[2]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_2)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_3_inst (
// 	.a(data_window_reg[3]),
// 	.b(weight_reg[3]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_3)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_4_inst (
// 	.a(data_window_reg[4]),
// 	.b(weight_reg[4]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_4)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_5_inst (
// 	.a(data_window_reg[5]),
// 	.b(weight_reg[5]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_5)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_6_inst (
// 	.a(data_window_reg[6]),
// 	.b(weight_reg[6]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_6)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_7_inst (
// 	.a(data_window_reg[7]),
// 	.b(weight_reg[7]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_7)
// );

// DW_mult_pipe #(DATA_WIDTH, WEIGHT_WIDTH, NUM_STAGE) mult_8_inst (
// 	.a(data_window_reg[8]),
// 	.b(weight_reg[8]),
// 	.tc(1'b1),
// 	.clk(i_clk),
// 	.rst_n(i_rst_n),
// 	.en(1'b1),
// 	.product(mult_8)
// );

assign sum_01 = mult_reg[0] + mult_reg[1];
assign sum_23 = mult_reg[2] + mult_reg[3];
assign sum_45 = mult_reg[4] + mult_reg[5];
assign sum_67 = mult_reg[6] + mult_reg[7];
assign sum_8 = mult_reg[8];
assign sum_0123 = sum_reg[0] + sum_reg[1];
assign sum_4567 = sum_reg[2] + sum_reg[3];
assign sum_45678 = sum_reg2[1] + sum_reg2_2;

assign total_sum = sum_reg3[0] + sum_reg3[1];

wire signed [20:0] rounded_result;
assign rounded_result = (total_sum_reg + (1 << 6)) >>> FRACTION_BITS; // Rounding

assign o_conv_result = (rounded_result > MAX_VALUE) ? MAX_VALUE :
											 (rounded_result < MIN_VALUE) ? MIN_VALUE :
											 rounded_result[7:0];

assign o_conv_valid = valid_reg5;
assign o_conv_out_addr = conv_out_addr_reg5;

endmodule

// module Barcode_Finder (
// 	input [10:0] i_data_start [0:9],
// 	input [10:0] i_data_kernel [0:9],
// 	input [10:0] i_data_stride [0:9],
// 	input [10:0] i_data_dilation [0:9],
// 	input [12:0] i_data_stop [0:9],
// 	input i_data_valid,
// 	output o_found,
// 	output o_valid_config,
// 	output [1:0] o_kernel_size,
// 	output [1:0] o_stride_size,
// 	output [1:0] o_dilation_size
// );

// /* Barcode Finding */
// // localparam BARCODE_01_SYMBOL = 11'b11001101100;
// // localparam BARCODE_02_SYMBOL = 11'b11001100110;
// // localparam BARCODE_03_SYMBOL = 11'b10010011000;
// // localparam BARCODE_START_SYMBOL = 11'b11010011100;
// // localparam BARCODE_STOP_SYMBOL  = 13'b1100011101011;

// localparam BARCODE_01_SYMBOL = 11'b00110110011; // Reversed
// localparam BARCODE_02_SYMBOL = 11'b01100110011; // Reversed
// localparam BARCODE_03_SYMBOL = 11'b00011001001; // Reversed
// localparam BARCODE_START_SYMBOL = 11'b00111001011; // Reversed
// localparam BARCODE_STOP_SYMBOL  = 13'b1101011100011; // Reversed

// reg start_found, stop_found;
// reg [1:0] kernel_size; /* Fixed to 3 */
// reg [1:0] stride_size; /* limited to 2'b01 or 2'b10 */
// reg [1:0] dilation_size; /* limited to 2'b01 or 2'b10 */

// assign o_found = (start_found && stop_found) ? 1'b1 : 1'b0;
// assign o_valid_config = (kernel_size != 2'b00 && stride_size != 2'b00 && dilation_size != 2'b00) ? 1'b1 : 1'b0;
// assign o_kernel_size = kernel_size;
// assign o_stride_size = stride_size;
// assign o_dilation_size = dilation_size;

// always @(*) begin
// 	if (i_data_valid) begin
// 		/* Find Start */
// 		if (i_data_start[0] == BARCODE_START_SYMBOL && i_data_start[1] == BARCODE_START_SYMBOL && i_data_start[2] == BARCODE_START_SYMBOL
// 		 && i_data_start[3] == BARCODE_START_SYMBOL && i_data_start[4] == BARCODE_START_SYMBOL && i_data_start[5] == BARCODE_START_SYMBOL
// 		 && i_data_start[6] == BARCODE_START_SYMBOL && i_data_start[7] == BARCODE_START_SYMBOL && i_data_start[8] == BARCODE_START_SYMBOL
// 		 && i_data_start[9] == BARCODE_START_SYMBOL) begin
// 			start_found = 1'b1;
// 		end else begin
// 			start_found = 1'b0;
// 		end

// 		/* Find Stop */
// 		if (i_data_stop[0] == BARCODE_STOP_SYMBOL && i_data_stop[1] == BARCODE_STOP_SYMBOL && i_data_stop[2] == BARCODE_STOP_SYMBOL
// 		 && i_data_stop[3] == BARCODE_STOP_SYMBOL && i_data_stop[4] == BARCODE_STOP_SYMBOL && i_data_stop[5] == BARCODE_STOP_SYMBOL
// 		 && i_data_stop[6] == BARCODE_STOP_SYMBOL && i_data_stop[7] == BARCODE_STOP_SYMBOL && i_data_stop[8] == BARCODE_STOP_SYMBOL
// 		 && i_data_stop[9] == BARCODE_STOP_SYMBOL) begin
// 			stop_found = 1'b1;
// 		end else begin
// 			stop_found = 1'b0;
// 		end

// 		/* Find Kernel, Stride, Dilation */
// 		if (i_data_kernel[0] == BARCODE_03_SYMBOL && i_data_kernel[1] == BARCODE_03_SYMBOL && i_data_kernel[2] == BARCODE_03_SYMBOL
// 		 && i_data_kernel[3] == BARCODE_03_SYMBOL && i_data_kernel[4] == BARCODE_03_SYMBOL && i_data_kernel[5] == BARCODE_03_SYMBOL
// 		 && i_data_kernel[6] == BARCODE_03_SYMBOL && i_data_kernel[7] == BARCODE_03_SYMBOL && i_data_kernel[8] == BARCODE_03_SYMBOL
// 		 && i_data_kernel[9] == BARCODE_03_SYMBOL) begin
// 			kernel_size = 2'b11; // 3
// 		end else begin
// 			kernel_size = 2'b00;
// 		end

// 		if (i_data_stride[0] == BARCODE_02_SYMBOL && i_data_stride[1] == BARCODE_02_SYMBOL && i_data_stride[2] == BARCODE_02_SYMBOL
// 		 && i_data_stride[3] == BARCODE_02_SYMBOL && i_data_stride[4] == BARCODE_02_SYMBOL && i_data_stride[5] == BARCODE_02_SYMBOL
// 		 && i_data_stride[6] == BARCODE_02_SYMBOL && i_data_stride[7] == BARCODE_02_SYMBOL && i_data_stride[8] == BARCODE_02_SYMBOL
// 		 && i_data_stride[9] == BARCODE_02_SYMBOL) begin
// 			stride_size = 2'b01; // 1
// 		 end else if (i_data_stride[0] == BARCODE_01_SYMBOL && i_data_stride[1] == BARCODE_01_SYMBOL && i_data_stride[2] == BARCODE_01_SYMBOL
// 		 && i_data_stride[3] == BARCODE_01_SYMBOL && i_data_stride[4] == BARCODE_01_SYMBOL && i_data_stride[5] == BARCODE_01_SYMBOL
// 		 && i_data_stride[6] == BARCODE_01_SYMBOL && i_data_stride[7] == BARCODE_01_SYMBOL && i_data_stride[8] == BARCODE_01_SYMBOL
// 		 && i_data_stride[9] == BARCODE_01_SYMBOL) begin
// 			stride_size = 2'b10; // 2
// 		 end else begin
// 			stride_size = 2'b00;
// 		end

// 		if (i_data_dilation[0] == BARCODE_01_SYMBOL && i_data_dilation[1] == BARCODE_01_SYMBOL && i_data_dilation[2] == BARCODE_01_SYMBOL
// 		 && i_data_dilation[3] == BARCODE_01_SYMBOL && i_data_dilation[4] == BARCODE_01_SYMBOL && i_data_dilation[5] == BARCODE_01_SYMBOL
// 		 && i_data_dilation[6] == BARCODE_01_SYMBOL && i_data_dilation[7] == BARCODE_01_SYMBOL && i_data_dilation[8] == BARCODE_01_SYMBOL
// 		 && i_data_dilation[9] == BARCODE_01_SYMBOL) begin
// 			dilation_size = 2'b01; // 1
// 		 end else if (i_data_dilation[0] == BARCODE_02_SYMBOL && i_data_dilation[1] == BARCODE_02_SYMBOL && i_data_dilation[2] == BARCODE_02_SYMBOL
// 		 && i_data_dilation[3] == BARCODE_02_SYMBOL && i_data_dilation[4] == BARCODE_02_SYMBOL && i_data_dilation[5] == BARCODE_02_SYMBOL
// 		 && i_data_dilation[6] == BARCODE_02_SYMBOL && i_data_dilation[7] == BARCODE_02_SYMBOL && i_data_dilation[8] == BARCODE_02_SYMBOL
// 		 && i_data_dilation[9] == BARCODE_02_SYMBOL) begin
// 			dilation_size = 2'b10; // 2
// 		end else begin
// 			dilation_size = 2'b00;
// 		end
// 	end
// end

// endmodule