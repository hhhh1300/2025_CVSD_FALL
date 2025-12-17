
module bch_find_two_min (
		input clk,
		input rstn,
		input en,
    input refresh,
		input [63:0] llr_in,
    input [9:0] llr_addr,
		output reg [7:0] global_min_1st,
    output reg [7:0] global_min_2nd,
    output reg [9:0] global_idx_1st,
    output reg [9:0] global_idx_2nd
);
  reg en_r;
  always @(posedge clk) begin
    if (!rstn) begin
      en_r <= 1'b0;
    end else if (refresh) begin
      en_r <= 1'b0;
    end else begin
      en_r <= en;
    end
  end  

  wire en_signal = en | en_r;

  function automatic [7:0] absolute_value;
    input [7:0] number_in;
    begin
      absolute_value = (number_in[7]) ? (~number_in+1'b1) : number_in;
    end
  endfunction

  wire [7:0] local_min_1, local_min_2;
  wire [2:0] local_idx_1, local_idx_2;
  reg  [7:0] x0_r, x1_r, x2_r, x3_r, x4_r, x5_r, x6_r, x7_r;
  always @(posedge clk) begin
    if (!rstn) begin
      x0_r <= 8'hFF;
      x1_r <= 8'hFF;
      x2_r <= 8'hFF;
      x3_r <= 8'hFF;
      x4_r <= 8'hFF;
      x5_r <= 8'hFF;
      x6_r <= 8'hFF;
      x7_r <= 8'hFF;
    end else if (refresh) begin
      x0_r <= 8'hFF;
      x1_r <= 8'hFF;
      x2_r <= 8'hFF;
      x3_r <= 8'hFF;
      x4_r <= 8'hFF;
      x5_r <= 8'hFF;
      x6_r <= 8'hFF;
      x7_r <= 8'hFF;
    end else if (en) begin
      x0_r <= absolute_value(llr_in[63:56]);
      x1_r <= absolute_value(llr_in[55:48]);
      x2_r <= absolute_value(llr_in[47:40]);
      x3_r <= absolute_value(llr_in[39:32]);
      x4_r <= absolute_value(llr_in[31:24]);
      x5_r <= absolute_value(llr_in[23:16]);
      x6_r <= absolute_value(llr_in[15:8]);
      x7_r <= absolute_value(llr_in[7:0]);
    end
  end

  mVG_8 u_mVG_8 (
    .clk(clk),
    .rstn(rstn),
    .en(en_signal),
    .refresh(refresh),
    .x0(x0_r),
    .x1(x1_r),
    .x2(x2_r),
    .x3(x3_r),
    .x4(x4_r),
    .x5(x5_r),
    .x6(x6_r),
    .x7(x7_r),
    .min_1st(local_min_1),
    .min_2nd(local_min_2),
    .idx_1st(local_idx_1),
    .idx_2nd(local_idx_2)
  );

  reg [9:0] llr_addr_r1, llr_addr_r2;
  always @(posedge clk) begin
    if (!rstn) begin
      llr_addr_r1 <= 10'd0;
    end else if (refresh) begin
      llr_addr_r1 <= 10'd0;
    end else if (en_signal) begin
      llr_addr_r1 <= llr_addr;
    end
  end
  always @(posedge clk) begin
    if (!rstn) begin
      llr_addr_r2 <= 10'd0;
    end else if (refresh) begin
      llr_addr_r2 <= 10'd0;
    end else if (en_signal) begin
      llr_addr_r2 <= llr_addr_r1;
    end
  end

  wire [9:0] current_batch_idx_1 = {llr_addr_r2[9:3], local_idx_1};
  wire [9:0] current_batch_idx_2 = {llr_addr_r2[9:3], local_idx_2};

  reg [7:0] global_min_1st_r, global_min_2nd_r;
  reg [9:0] global_idx_1st_r, global_idx_2nd_r;
  wire [7:0] next_global_min_1, next_global_min_2;
  wire [9:0] next_global_idx_1, next_global_idx_2;

  Accumulator_Unit #(10) u_accumulator_unit (
    .min_1st_local(local_min_1),
    .min_2nd_local(local_min_2),
    .idx_1st_local(current_batch_idx_1),
    .idx_2nd_local(current_batch_idx_2),
    .min_1st_global(global_min_1st),
    .min_2nd_global(global_min_2nd),
    .idx_1st_global(global_idx_1st),
    .idx_2nd_global(global_idx_2nd),
    .min_1st_out(next_global_min_1),
    .min_2nd_out(next_global_min_2),
    .idx_1st_out(next_global_idx_1),
    .idx_2nd_out(next_global_idx_2)
  );

  always @(posedge clk) begin
    if (!rstn) begin
      global_min_1st <= 8'hFF;
      global_min_2nd <= 8'hFF;
      global_idx_1st <= 10'd0;
      global_idx_2nd <= 10'd0;
    end else if (refresh) begin
      global_min_1st <= 8'hFF;
      global_min_2nd <= 8'hFF;
      global_idx_1st <= 10'd0;
      global_idx_2nd <= 10'd0;
    end else if (en_signal) begin
      global_min_1st <= next_global_min_1;
      global_min_2nd <= next_global_min_2;
      global_idx_1st <= next_global_idx_1;
      global_idx_2nd <= next_global_idx_2;
    end
  end

  // always @(posedge clk) begin
  //   if (!rstn) begin
  //     global_min_1st <= 8'hFF;
  //     global_min_2nd <= 8'hFF;
  //     global_idx_1st <= 10'd0;
  //     global_idx_2nd <= 10'd0;
  //   end else if (en_r) begin
  //     global_min_1st <= global_min_1st_r;
  //     global_min_2nd <= global_min_2nd_r;
  //     global_idx_1st <= global_idx_1st_r;
  //     global_idx_2nd <= global_idx_2nd_r;
  //   end
  // end

endmodule

module Connection_Unit # (
  parameter INDEX_WIDTH = 1
) (
    input [7:0] min_1st_0,
    input [7:0] min_2nd_0,
    input [7:0] min_1st_1,
    input [7:0] min_2nd_1,
    input [INDEX_WIDTH-2:0] idx_1st_0,
    input [INDEX_WIDTH-2:0] idx_2nd_0,
    input [INDEX_WIDTH-2:0] idx_1st_1,
    input [INDEX_WIDTH-2:0] idx_2nd_1,
    output [7:0] min_1st,
    output [7:0] min_2nd,
    output [INDEX_WIDTH-1:0] idx_1st,
    output [INDEX_WIDTH-1:0] idx_2nd
);
  wire cp;
  mVU u_mVU_A (
    .x0(min_1st_0),
    .x1(min_1st_1),
    .min_1st(min_1st),
    .cp(cp)
  );

  wire [7:0] min_2nd_A;
  wire cp_A;
  mVU u_mVU_0 (
    .x0(min_2nd_0),
    .x1(min_1st_1),
    .min_1st(min_2nd_A),
    .cp(cp_A)
  );

  wire [7:0] min_2nd_B;
  wire cp_B;
  mVU u_mVU_1 (
    .x0(min_1st_0),
    .x1(min_2nd_1),
    .min_1st(min_2nd_B),
    .cp(cp_B)
  );

  assign min_2nd = cp ? min_2nd_B : min_2nd_A;

  assign idx_1st = cp ? {1'b1, idx_1st_1} : {1'b0, idx_1st_0};

  wire [INDEX_WIDTH-1:0] idx_A;
  wire [INDEX_WIDTH-1:0] idx_B;
  assign idx_A = cp_A ? {1'b1, idx_1st_1} : {1'b0, idx_2nd_0};
  assign idx_B = cp_B ? {1'b1, idx_2nd_1} : {1'b0, idx_1st_0};

  assign idx_2nd = cp ? idx_B : idx_A;

endmodule

module Accumulator_Unit # (
  parameter WIDTH = 7 // Index 寬度 (例如 128 筆資料就是 7 bits)
) (
    // 這一批的局部結果 (Local Result) - 視為 "左邊"
    input [7:0] min_1st_local,
    input [7:0] min_2nd_local,
    input [WIDTH-1:0] idx_1st_local, // 已經包含 Batch ID 的完整 Index
    input [WIDTH-1:0] idx_2nd_local,

    // 目前的全域結果 (Global Result) - 視為 "右邊"
    input [7:0] min_1st_global,
    input [7:0] min_2nd_global,
    input [WIDTH-1:0] idx_1st_global,
    input [WIDTH-1:0] idx_2nd_global,

    // 輸出的新全域結果
    output [7:0] min_1st_out,
    output [7:0] min_2nd_out,
    output [WIDTH-1:0] idx_1st_out,
    output [WIDTH-1:0] idx_2nd_out
);

  // 1. 主比較器 (Main Comparator): Local 1st vs Global 1st
  wire cp; 
  mVU u_mVU_Main (
    .x0(min_1st_local),
    .x1(min_1st_global),
    .min_1st(min_1st_out),
    .cp(cp) // cp=0: Local 贏 (New Global 1st = Local), cp=1: Global 贏
  );

  // 2. 候選比較器 (Candidate Comparators)

  // Case A (Local 1st 贏了): 比較 "Global 1st" vs "Local 2nd"
  // 看看誰有資格當新的 Global 2nd
  wire [7:0] cand_val_if_local_wins;
  wire cp_A; // cp_A=0: Local 2nd 較小, cp_A=1: Global 1st 較小
  mVU u_mVU_A (
    .x0(min_2nd_local),
    .x1(min_1st_global),
    .min_1st(cand_val_if_local_wins),
    .cp(cp_A) 
  );

  // Case B (Global 1st 贏了): 比較 "Local 1st" vs "Global 2nd"
  wire [7:0] cand_val_if_global_wins;
  wire cp_B; // cp_B=0: Local 1st 較小, cp_B=1: Global 2nd 較小
  mVU u_mVU_B (
    .x0(min_1st_local),
    .x1(min_2nd_global),
    .min_1st(cand_val_if_global_wins),
    .cp(cp_B) 
  );

  // 3. 數值選擇 (Value Selection)
  assign min_2nd_out = cp ? cand_val_if_global_wins : cand_val_if_local_wins;

  // 4. 索引選擇 (Index Selection) - 關鍵差異！
  // 這裡不再做 {1'b1, ...} 的拼接，而是直接 MUX 選擇完整的輸入 Index

  // (1) 第一名 Index
  assign idx_1st_out = cp ? idx_1st_global : idx_1st_local;

  // (2) 第二名 Index 候選人
  wire [WIDTH-1:0] idx_cand_if_local_wins;
  wire [WIDTH-1:0] idx_cand_if_global_wins;

  // 如果 Local 1st 贏了主比較 (cp=0):
  // 我們看 cp_A (Local 2nd vs Global 1st)
  // cp_A=1 -> Global 1st 較小 -> 選 Global 1st Index
  // cp_A=0 -> Local 2nd 較小 -> 選 Local 2nd Index
  assign idx_cand_if_local_wins = cp_A ? idx_1st_global : idx_2nd_local;

  // 如果 Global 1st 贏了主比較 (cp=1):
  // 我們看 cp_B (Local 1st vs Global 2nd)
  // cp_B=1 -> Global 2nd 較小 -> 選 Global 2nd Index
  // cp_B=0 -> Local 1st 較小 -> 選 Local 1st Index
  assign idx_cand_if_global_wins = cp_B ? idx_2nd_global : idx_1st_local;

  // 最終選擇
  assign idx_2nd_out = cp ? idx_cand_if_global_wins : idx_cand_if_local_wins;

endmodule

module mVG_8 (
    input clk,
    input rstn,
    input en,
    input refresh,
    input [7:0] x0,
    input [7:0] x1,
    input [7:0] x2,
    input [7:0] x3,
    input [7:0] x4,
    input [7:0] x5,
    input [7:0] x6,
    input [7:0] x7,
    output [7:0] min_1st,
    output [7:0] min_2nd,
    output [2:0] idx_1st,
    output [2:0] idx_2nd
);
  wire [7:0] min_1st_A;
  wire [7:0] min_2nd_A;
  wire [7:0] min_1st_B;
  wire [7:0] min_2nd_B;
  wire [1:0] idx_1st_A;
  wire [1:0] idx_2nd_A;
  wire [1:0] idx_1st_B;
  wire [1:0] idx_2nd_B;
  mVG_4 u_mVG_A (
    .x0(x0),
    .x1(x1),
    .x2(x2),
    .x3(x3),
    .min_1st(min_1st_A),
    .min_2nd(min_2nd_A),
    .idx_1st(idx_1st_A),
    .idx_2nd(idx_2nd_A)
  );

  mVG_4 u_mVG_B (
    .x0(x4),
    .x1(x5),
    .x2(x6),
    .x3(x7),
    .min_1st(min_1st_B),
    .min_2nd(min_2nd_B),
    .idx_1st(idx_1st_B),
    .idx_2nd(idx_2nd_B)
  );

  reg [7:0] min_1st_A_r;
  reg [7:0] min_2nd_A_r;
  reg [1:0] idx_1st_A_r;
  reg [1:0] idx_2nd_A_r;
  reg [7:0] min_1st_B_r;
  reg [7:0] min_2nd_B_r;
  reg [1:0] idx_1st_B_r;
  reg [1:0] idx_2nd_B_r;
  always @(posedge clk) begin
    if (!rstn) begin
      min_1st_A_r <= 8'hFF;
      min_2nd_A_r <= 8'hFF;
      idx_1st_A_r <= 2'd0;
      idx_2nd_A_r <= 2'd0;
      min_1st_B_r <= 8'hFF;
      min_2nd_B_r <= 8'hFF;
      idx_1st_B_r <= 2'd0;
      idx_2nd_B_r <= 2'd0;
    end else if (refresh) begin
      min_1st_A_r <= 8'hFF;
      min_2nd_A_r <= 8'hFF;
      idx_1st_A_r <= 2'd0;
      idx_2nd_A_r <= 2'd0;
      min_1st_B_r <= 8'hFF;
      min_2nd_B_r <= 8'hFF;
      idx_1st_B_r <= 2'd0;
      idx_2nd_B_r <= 2'd0;
    end else if (en) begin
      min_1st_A_r <= min_1st_A;
      min_2nd_A_r <= min_2nd_A;
      idx_1st_A_r <= idx_1st_A;
      idx_2nd_A_r <= idx_2nd_A;
      min_1st_B_r <= min_1st_B;
      min_2nd_B_r <= min_2nd_B;
      idx_1st_B_r <= idx_1st_B;
      idx_2nd_B_r <= idx_2nd_B;
    end
  end

  Connection_Unit #(3) u_Connection_Unit (
    .min_1st_0(min_1st_A_r),
    .min_2nd_0(min_2nd_A_r),
    .min_1st_1(min_1st_B_r),
    .min_2nd_1(min_2nd_B_r),
    .idx_1st_0(idx_1st_A_r),
    .idx_2nd_0(idx_2nd_A_r),
    .idx_1st_1(idx_1st_B_r),
    .idx_2nd_1(idx_2nd_B_r),
    .min_1st(min_1st),
    .min_2nd(min_2nd),
    .idx_1st(idx_1st),
    .idx_2nd(idx_2nd)
  );

endmodule

module mVG_4 (
    input [7:0] x0,
    input [7:0] x1,
    input [7:0] x2,
    input [7:0] x3,
    output [7:0] min_1st,
    output [7:0] min_2nd,
    output [1:0] idx_1st,
    output [1:0] idx_2nd
);
  wire [7:0] min_1st_A;
  wire [7:0] min_2nd_A;
  wire [7:0] min_1st_B;
  wire [7:0] min_2nd_B;
  wire idx_1st_A;
  wire idx_2nd_A;
  wire idx_1st_B;
  wire idx_2nd_B;
  mVG_2 u_mVG_A (
    .x0(x0),
    .x1(x1),
    .min_1st(min_1st_A),
    .min_2nd(min_2nd_A),
    .idx_1st(idx_1st_A),
    .idx_2nd(idx_2nd_A)
  );

  mVG_2 u_mVG_B (
    .x0(x2),
    .x1(x3),
    .min_1st(min_1st_B),
    .min_2nd(min_2nd_B),
    .idx_1st(idx_1st_B),
    .idx_2nd(idx_2nd_B)
  );

  Connection_Unit #(2) u_Connection_Unit (
    .min_1st_0(min_1st_A),
    .min_2nd_0(min_2nd_A),
    .min_1st_1(min_1st_B),
    .min_2nd_1(min_2nd_B),
    .idx_1st_0(idx_1st_A),
    .idx_2nd_0(idx_2nd_A),
    .idx_1st_1(idx_1st_B),
    .idx_2nd_1(idx_2nd_B),
    .min_1st(min_1st),
    .min_2nd(min_2nd),
    .idx_1st(idx_1st),
    .idx_2nd(idx_2nd)
  );

endmodule

module mVG_2 (
    input [7:0] x0,
    input [7:0] x1,
    output [7:0] min_1st,
    output [7:0] min_2nd,
    output idx_1st,
    output idx_2nd
);
  assign idx_1st = x0 > x1;
  assign idx_2nd = ~idx_1st;
  assign min_1st = idx_1st ? x1 : x0;
  assign min_2nd = idx_1st ? x0 : x1;
endmodule

module mVU (
  input [7:0] x0,
  input [7:0] x1,
  output [7:0] min_1st,
  output cp
);
  assign cp = x0 > x1;
  assign min_1st = cp ? x1 : x0;
endmodule