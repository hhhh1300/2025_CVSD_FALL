//=============================================================================
// 1. BT_Universal: Matrix Parameters (Matches your matrix2.txt)
//=============================================================================
module BT_Universal #(
    parameter CHAIN_IDX = 2,
    parameter IS_INVERSE = 0
)(
    input  wire [1:0]  code,
    input  wire [9:0]  data_in,
    output reg  [9:0]  data_out
);
    reg [9:0] MAT [0:9];
    integer i, r;

    always @(*) begin
        // Default Identity
        for(i=0; i<10; i=i+1) MAT[i] = (1'b1 << i);

        // --- Code 1 (m=6) ---
        if (code == 2'd1 && CHAIN_IDX == 2) begin
            if (!IS_INVERSE) begin 
                MAT[0]=10'b0000010101; MAT[1]=10'b0000000100; MAT[2]=10'b0000010000;
                MAT[3]=10'b0000101010; MAT[4]=10'b0000001000; MAT[5]=10'b0000100000;
            end else begin 
                MAT[0]=10'b0000000111; MAT[1]=10'b0000111000; MAT[2]=10'b0000000010;
                MAT[3]=10'b0000010000; MAT[4]=10'b0000000100; MAT[5]=10'b0000100000;
            end
        end 
        // --- Code 2 (m=8) ---
        else if (code == 2'd2 && CHAIN_IDX == 2) begin
            if (!IS_INVERSE) begin 
                MAT[0]=10'b0011010001; MAT[1]=10'b0000101000; MAT[2]=10'b0011110000;
                MAT[3]=10'b0001011010; MAT[4]=10'b0010001000; MAT[5]=10'b0011101000;
                MAT[6]=10'b0010010100; MAT[7]=10'b0000010000;
            end else begin 
                MAT[0]=10'b0010100011; MAT[1]=10'b0010111010; MAT[2]=10'b0001110100;
                MAT[3]=10'b0010100100; MAT[4]=10'b0010000000; MAT[5]=10'b0010100110;
                MAT[6]=10'b0010010110; MAT[7]=10'b0010110100;
            end
        end
        // --- Code 3 (m=10) [Verified against matrix2.txt] ---
        else if (code == 2'd3) begin
            if (CHAIN_IDX == 2) begin // J=3
                if (!IS_INVERSE) begin // BT
                    MAT[0]=10'b0100000001; MAT[1]=10'b0011000000; MAT[2]=10'b0000010000;
                    MAT[3]=10'b1100000010; MAT[4]=10'b0101000000; MAT[5]=10'b0000110000;
                    MAT[6]=10'b1000000100; MAT[7]=10'b1010000000; MAT[8]=10'b0001100000;
                    MAT[9]=10'b0000001000;
                end else begin // IBT
                    MAT[0]=10'b0100110101; MAT[1]=10'b0010011010; MAT[2]=10'b0111100110;
                    MAT[3]=10'b1000000000; MAT[4]=10'b0000000100; MAT[5]=10'b0000100100;
                    MAT[6]=10'b0100100100; MAT[7]=10'b0100100110; MAT[8]=10'b0100110100;
                    MAT[9]=10'b0110100110;
                end
            end else if (CHAIN_IDX == 3) begin // J=5
                if (!IS_INVERSE) begin // BT
                    MAT[0]=10'b1101010101; MAT[1]=10'b0010100000; MAT[2]=10'b0100000000;
                    MAT[3]=10'b1001000100; MAT[4]=10'b0000100000; MAT[5]=10'b1110101010;
                    MAT[6]=10'b0001010000; MAT[7]=10'b1010000000; MAT[8]=10'b0010001000;
                    MAT[9]=10'b0001000000;
                end else begin // IBT
                    MAT[0]=10'b1001001101; MAT[1]=10'b0110100110; MAT[2]=10'b1010011010;
                    MAT[3]=10'b0100010010; MAT[4]=10'b1001000000; MAT[5]=10'b0000010000;
                    MAT[6]=10'b1000000000; MAT[7]=10'b0000010010; MAT[8]=10'b0000000100;
                    MAT[9]=10'b0010010010;
                end
            end else if (CHAIN_IDX == 4) begin // J=7
                if (!IS_INVERSE) begin // BT
                    MAT[0]=10'b0000000001; MAT[1]=10'b1010101000; MAT[2]=10'b0001000000;
                    MAT[3]=10'b1000000000; MAT[4]=10'b0101010100; MAT[5]=10'b1000100000;
                    MAT[6]=10'b0100000000; MAT[7]=10'b1111111110; MAT[8]=10'b1100110000;
                    MAT[9]=10'b1110000000;
                end else begin // IBT
                    MAT[0]=10'b0000000001; MAT[1]=10'b0010010010; MAT[2]=10'b0100110100;
                    MAT[3]=10'b1001101010; MAT[4]=10'b0101100000; MAT[5]=10'b0000101000;
                    MAT[6]=10'b0000000100; MAT[7]=10'b1001001000; MAT[8]=10'b0001000000;
                    MAT[9]=10'b0000001000;
                end
            end
        end
        
        for (r=0; r<10; r=r+1) begin
            data_out[r] = ^(data_in & MAT[r]);
        end
    end
endmodule

//=============================================================================
// 2. Input_Reducer (Checked & Correct)
//=============================================================================
module Input_Reducer (
    input  wire [1:0] code,
    input  wire [7:0] data_in,
    output reg  [9:0] data_out_m1, 
    output reg  [9:0] data_out_m3,
    output reg  [9:0] data_out_m5,
    output reg  [9:0] data_out_m7
);
    reg [7:0] t_m1, t_m3, t_m1_temp, t_m3_temp;
    always @(*) begin
        data_out_m1=10'd0; data_out_m3=10'd0; data_out_m5=10'd0; data_out_m7=10'd0;
        t_m1 = data_in; t_m3 = data_in;
        t_m1_temp = data_in; t_m3_temp = data_in;
        
        case(code)
            2'd1: begin // m=6
                if (t_m1[7]) begin
                  if (t_m1[6]) t_m1_temp = t_m1 ^ 8'b00000110 ^ 8'b00000011; 
                  else         t_m1_temp = t_m1 ^ 8'b00000110;
                end else if (t_m1[6]) begin
                  t_m1_temp = t_m1 ^ 8'b00000011;
                end else begin
                  t_m1_temp = t_m1;
                end
                data_out_m1 = {4'd0, t_m1_temp[5:0]};
                
                if (t_m3[7]) begin
                  if (t_m3[6]) t_m3_temp = t_m3 ^ 8'b00101110 ^ 8'b00010111; 
                  else         t_m3_temp = t_m3 ^ 8'b00101110;
                end else if (t_m3[6]) begin
                  t_m3_temp = t_m3 ^ 8'b00010111;
                end else begin
                  t_m3_temp = t_m3;
                end
                data_out_m3 = {4'd0, t_m3_temp[5:0]};
            end
            2'd2: begin // m=8
                data_out_m1 = {2'd0, data_in};
                data_out_m3 = {2'd0, data_in};
            end
            2'd3: begin // m=10
                data_out_m1 = {2'd0, data_in};
                data_out_m3 = {2'd0, data_in};
                data_out_m5 = {2'd0, data_in};
                data_out_m7 = {2'd0, data_in};
            end
        endcase
    end
endmodule

//=============================================================================
// 3. MPCN_Universal (Left Shift)
//=============================================================================
module MPCN_Universal #(
    parameter SHIFT = 8
)(
    input  wire [1:0]  code,
    input  wire [9:0]  data_in,
    input  wire [9:0]  poly_c1, 
    input  wire [9:0]  poly_c2, 
    input  wire [9:0]  poly_c3, 
    output reg  [9:0]  data_out
);
    function automatic [9:0] shift_logic;
        input [9:0] val;
        input [9:0] poly; 
        input [3:0] m;
        reg [9:0] temp;
        reg fb;
        integer k;
        begin
            temp = val;
            for (k=0; k<SHIFT; k=k+1) begin
                if (m==6)      fb = temp[5];
                else if (m==8) fb = temp[7];
                else           fb = temp[9];

                temp = (temp << 1);
                if (m==6)      temp = temp & 10'h03F;
                else if (m==8) temp = temp & 10'h0FF;
                else           temp = temp & 10'h3FF;

                if (fb) temp = temp ^ poly;
            end
            shift_logic = temp;
        end
    endfunction

    wire [9:0] res_c1 = shift_logic(data_in, poly_c1, 4'd6);
    wire [9:0] res_c2 = shift_logic(data_in, poly_c2, 4'd8);
    wire [9:0] res_c3 = shift_logic(data_in, poly_c3, 4'd10);

    always @(*) begin
        case(code)
            2'd1: data_out = res_c1;
            2'd2: data_out = res_c2;
            2'd3: data_out = res_c3;
            default: data_out = 10'd0;
        endcase
    end
endmodule

//=============================================================================
// 4. Square_Calc (Corrected for m=8, 10)
//=============================================================================
module Square_Calc (
    input  wire [1:0] code,
    input  wire [9:0] data_in,
    output reg  [9:0] data_out
);
    wire [5:0] sq6;
    assign sq6[0] = data_in[0]^data_in[3]; assign sq6[1] = data_in[3];
    assign sq6[2] = data_in[1]^data_in[4]; assign sq6[3] = data_in[4];
    assign sq6[4] = data_in[2]^data_in[5]; assign sq6[5] = data_in[5];

    wire [7:0] sq8;
    assign sq8[0]=data_in[0]^data_in[4]^data_in[6]^data_in[7];
    assign sq8[1]=data_in[7];
    assign sq8[2]=data_in[1]^data_in[4]^data_in[5]^data_in[6];
    assign sq8[3]=data_in[4]^data_in[6];
    assign sq8[4]=data_in[2]^data_in[4]^data_in[5]^data_in[7];
    assign sq8[5]=data_in[5];
    assign sq8[6]=data_in[3]^data_in[5]^data_in[6];
    assign sq8[7]=data_in[6];

    wire [9:0] sq10;
    assign sq10[0]=data_in[0]^data_in[5];
    assign sq10[1]=data_in[9];
    assign sq10[2]=data_in[1]^data_in[6];
    assign sq10[3]=data_in[5];
    assign sq10[4]=data_in[2]^data_in[7]^data_in[9];
    assign sq10[5]=data_in[6];
    assign sq10[6]=data_in[3]^data_in[8];
    assign sq10[7]=data_in[7];
    assign sq10[8]=data_in[4]^data_in[9];
    assign sq10[9]=data_in[8];

    always @(*) begin
        case(code)
            2'd1: data_out = {4'd0, sq6};
            2'd2: data_out = {2'd0, sq8};
            2'd3: data_out = sq10;
            default: data_out = 10'd0;
        endcase
    end
endmodule

// //=============================================================================
// // 5. Multi_BCH_Dec_Top (Top Module)
// //=============================================================================
// module Multi_BCH_Dec_Top (
//     input  wire         clk,
//     input  wire         rst_n,
//     input  wire [1:0]   code,
//     input  wire         mode_syn,
//     input  wire         load_chien,     
//     input  wire         skip_first,
//     input  wire [7:0]   rx_data,
//     input  wire [9:0]   lam1, lam2, lam3, lam4,
    
//     output wire [9:0]   syn1, syn2, syn3, syn4, syn5, syn6, syn7, syn8,
//     output wire [7:0]   err_vector
// );

//     localparam P = 8;

//     // --- Polynomials (Without MSB) ---
//     wire [9:0] C1_P1 = 10'h003; wire [9:0] C1_P3 = 10'h017;
//     wire [9:0] C2_P1 = 10'h01D; wire [9:0] C2_P3 = 10'h077;
//     // Code 3 Polys
//     wire [9:0] C3_P1 = 10'h009; 
//     wire [9:0] C3_P3 = 10'h00F; 
//     wire [9:0] C3_P5 = 10'h10D; 
//     wire [9:0] C3_P7 = 10'h3F9;

//     // --- Poly Selection ---
//     reg [9:0] poly_c1, poly_c2, poly_c3, poly_c4;
//     always @(*) begin
//         poly_c1 = (code==1)? C1_P1 : (code==2)? C2_P1 : C3_P1;
        
//         if (mode_syn) poly_c2 = (code==1)? C1_P3 : (code==2)? C2_P3 : C3_P3;
//         else          poly_c2 = (code==1)? C1_P1 : (code==2)? C2_P1 : C3_P1;
        
//         if (mode_syn) poly_c3 = C3_P5; else poly_c3 = C3_P3;
//         if (mode_syn) poly_c4 = C3_P7; else poly_c4 = C3_P1;
//     end

//     // --- Registers & Feedback ---
//     reg [9:0] r1, r2, r3, r4;
//     wire [9:0] n1, n2, n3, n4;
//     wire [9:0] fb1, fb2, fb3, fb4;
    
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb1 (code, r1, poly_c1, poly_c1, poly_c1, fb1);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb2 (code, r2, poly_c2, poly_c2, poly_c2, fb2);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb3 (code, r3, poly_c3, poly_c3, poly_c3, fb3);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb4 (code, r4, poly_c4, poly_c4, poly_c4, fb4);

//     wire [9:0] rem_m1, rem_m3, rem_m5, rem_m7;
//     Input_Reducer red (code, rx_data, rem_m1, rem_m3, rem_m5, rem_m7);

//     // Chien Feedback
//     wire [9:0] fb2_ch, fb3_ch, fb4_ch;
//     // L2 (P1) -> Shift 16
//     MPCN_Universal #(.SHIFT(P*2)) mpcn_c2_ch (code, r2, C1_P1, C2_P1, C3_P1, fb2_ch);
//     // L3 (P3) -> Shift 24
//     MPCN_Universal #(.SHIFT(P)) mpcn_c3_ch (code, r3, 10'd0, 10'd0, C3_P3, fb3_ch);
//     // L4 (P1) -> Shift 32
//     MPCN_Universal #(.SHIFT(P*4)) mpcn_c4_ch (code, r4, 10'd0, 10'd0, C3_P1, fb4_ch);

//     assign n1 = mode_syn ? (fb1 ^ rem_m1) : fb1;
//     assign n2 = mode_syn ? (fb2 ^ rem_m3) : fb2_ch;
//     assign n3 = mode_syn ? (fb3 ^ rem_m5) : fb3_ch;
//     assign n4 = mode_syn ? (fb4 ^ rem_m7) : fb4_ch;

//     // Registers
//     wire [9:0] l3_ibt;
//     BT_Universal #(.CHAIN_IDX(2), .IS_INVERSE(1)) ibt_l3 (code, lam3, l3_ibt);

//     always @(posedge clk) begin
//         if (!rst_n) begin
//             r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
//         end else if (load_chien) begin
//             r1 <= lam1; r2 <= lam2; 
//             r3 <= l3_ibt; 
//             r4 <= lam4;
//         end else begin
//             r1 <= n1; r2 <= n2;
//             if (code == 2'd3) begin r3 <= n3; r4 <= n4; end
//         end
//     end

//     // --- Output Logic ---
//     assign syn1 = r1;
//     BT_Universal #(.CHAIN_IDX(2)) bt_s3 (code, r2, syn3);
//     BT_Universal #(.CHAIN_IDX(3)) bt_s5 (code, r3, syn5);
//     BT_Universal #(.CHAIN_IDX(4)) bt_s7 (code, r4, syn7);

//     Square_Calc sq_s2 (.code(code), .data_in(syn1), .data_out(syn2));
//     Square_Calc sq_s4 (.code(code), .data_in(syn2), .data_out(syn4));
//     Square_Calc sq_s6 (.code(code), .data_in(syn3), .data_out(syn6));
//     Square_Calc sq_s8 (.code(code), .data_in(syn4), .data_out(syn8));

//     genvar k;
//     wire [9:0] v1[0:P-1], v2[0:P-1], v3[0:P-1], v4[0:P-1];
//     wire [9:0] v3_std[0:P-1];
//     wire [9:0] sum[0:P-1];
//     generate
//         for(k=0; k<P; k=k+1) begin : par_chk
//             // Chien Search Rows
//             MPCN_Universal #(.SHIFT(k))   row_l1 (code, r1, C1_P1, C2_P1, C3_P1, v1[k]);
//             MPCN_Universal #(.SHIFT(k*2)) row_l2 (code, r2, C1_P1, C2_P1, C3_P1, v2[k]);
//             MPCN_Universal #(.SHIFT(k))   row_l3 (code, r3, 10'd0, 10'd0, C3_P3, v3[k]);
//             MPCN_Universal #(.SHIFT(k*4)) row_l4 (code, r4, 10'd0, 10'd0, C3_P1, v4[k]);
            
//             BT_Universal #(.CHAIN_IDX(2)) bt_row3 (code, v3[k], v3_std[k]);
            
//             assign sum[k] = (code==2'd3) ? (v1[k] ^ v2[k] ^ v3_std[k] ^ v4[k]) : (v1[k] ^ v2[k]);
//             assign err_vector[k] = ((!mode_syn && sum[k] == 10'd1) && !(k==0 && skip_first)) ? 1'b1 : 1'b0;
//         end
//     endgenerate

// endmodule

// module Multi_BCH_Dec_Top (
//     input  wire         clk,
//     input  wire         rst_n,
//     input  wire [1:0]   code,
//     input  wire         mode_syn,
//     input  wire         load_chien,     
//     input  wire         skip_first,
//     input  wire [7:0]   rx_data,
//     input  wire [9:0]   lam1, lam2, lam3, lam4,
    
//     output wire [9:0]   syn1, syn2, syn3, syn4, syn5, syn6, syn7, syn8,
//     output wire [7:0]   err_vector
// );

//     localparam P = 8;

//     // --- Polynomials (Without MSB) ---
//     wire [9:0] C1_P1 = 10'h003; wire [9:0] C1_P3 = 10'h017;
//     wire [9:0] C2_P1 = 10'h01D; wire [9:0] C2_P3 = 10'h077;
//     // Code 3 (m=10) Polys
//     wire [9:0] C3_P1 = 10'h009; // M1
//     wire [9:0] C3_P3 = 10'h00F; // M3
//     wire [9:0] C3_P5 = 10'h10D; // M5 (For Syn)
//     wire [9:0] C3_P7 = 10'h3F9; // M7 (For Syn)

//     // --- Poly Selection ---
//     // poly_c1 變數永遠持有當前 Code 的 M1 多項式 (Crucial for Rows 1, 2, 4)
//     reg [9:0] poly_c1, poly_c2, poly_c3, poly_c4;
//     always @(*) begin
//         // M1 Selection (Always M1)
//         poly_c1 = (code==1)? C1_P1 : (code==2)? C2_P1 : C3_P1;
        
//         // M3 Selection (or Syn)
//         if (mode_syn) poly_c2 = (code==1)? C1_P3 : (code==2)? C2_P3 : C3_P3;
//         else          poly_c2 = (code==1)? C1_P1 : (code==2)? C2_P1 : C3_P1;
        
//         // M5 Selection (or Syn)
//         if (mode_syn) poly_c3 = C3_P5; else poly_c3 = C3_P3; // Chien uses M3
        
//         // M7 Selection (or Syn)
//         if (mode_syn) poly_c4 = C3_P7; else poly_c4 = C3_P1; // Chien uses M1
//     end

//     // --- Registers ---
//     reg [9:0] r1, r2, r3, r4;
    
//     // --- Input Reducer ---
//     wire [9:0] rem_m1, rem_m3, rem_m5, rem_m7;
//     Input_Reducer red (code, rx_data, rem_m1, rem_m3, rem_m5, rem_m7);

//     // =========================================================================
//     //  Architecture: Cascaded MPCN Chain (論文架構)
//     // =========================================================================
    
//     wire [9:0] chain_v1 [0:P];
//     wire [9:0] chain_v2 [0:P];
//     wire [9:0] chain_v3 [0:P];
//     wire [9:0] chain_v4 [0:P];

//     assign chain_v1[0] = r1;
//     assign chain_v2[0] = r2;
//     assign chain_v3[0] = r3;
//     assign chain_v4[0] = r4;

//     wire [9:0] v1[0:P-1], v2[0:P-1], v3[0:P-1], v4[0:P-1];
//     wire [9:0] v3_std[0:P-1];
//     wire [9:0] sum[0:P-1];

//     genvar k;
//     generate
//         for(k=0; k<P; k=k+1) begin : par_chain
//             // ----------------------------------------------------------------
//             // Row 1: Step = 1 (Standard M1 Basis)
//             // ----------------------------------------------------------------
//             // [FIXED] 這裡 input poly 全部使用 poly_c1 變數。
//             // 當 Code=3 時，mpcn 讀取 .poly_c3 port，這裡我們餵入 poly_c1 (即 C3_P1)。
//             // 這樣保證 Row 1 永遠使用 M1。
//             MPCN_Universal #(.SHIFT(1)) stg_r1 (
//                 .code(code), 
//                 .data_in(chain_v1[k]), 
//                 .poly_c1(poly_c1), .poly_c2(poly_c1), .poly_c3(poly_c1), 
//                 .data_out(chain_v1[k+1])
//             );
//             assign v1[k] = chain_v1[k];

//             // ----------------------------------------------------------------
//             // Row 2: Step = 2 (For M1 Basis, checks alpha^2i)
//             // ----------------------------------------------------------------
//             // [FIXED] 同樣全部餵入 poly_c1，確保使用 M1。
//             MPCN_Universal #(.SHIFT(2)) stg_r2 (
//                 .code(code), 
//                 .data_in(chain_v2[k]), 
//                 .poly_c1(poly_c1), .poly_c2(poly_c1), .poly_c3(poly_c1), 
//                 .data_out(chain_v2[k+1])
//             );
//             assign v2[k] = chain_v2[k];

//             // ----------------------------------------------------------------
//             // Row 3: Step = 1 (For M3 Basis, checks alpha^3i)
//             // ----------------------------------------------------------------
//             // Code 3 Chien 需要 M3。我們使用 poly_c3 變數 (Chien下為 C3_P3)。
//             MPCN_Universal #(.SHIFT(1)) stg_r3 (
//                 .code(code), 
//                 .data_in(chain_v3[k]), 
//                 .poly_c1(10'd0), .poly_c2(10'd0), .poly_c3(poly_c3), 
//                 .data_out(chain_v3[k+1])
//             );
//             assign v3[k] = chain_v3[k];

//             // ----------------------------------------------------------------
//             // Row 4: Step = 4 (For M1 Basis, checks alpha^4i)
//             // ----------------------------------------------------------------
//             // 全部餵入 poly_c1，確保使用 M1。
//             MPCN_Universal #(.SHIFT(4)) stg_r4 (
//                 .code(code), 
//                 .data_in(chain_v4[k]), 
//                 .poly_c1(poly_c1), .poly_c2(poly_c1), .poly_c3(poly_c1), 
//                 .data_out(chain_v4[k+1])
//             );
//             assign v4[k] = chain_v4[k];

//             // ----------------------------------------------------------------
//             // Error Vector Logic
//             // ----------------------------------------------------------------
//             BT_Universal #(.CHAIN_IDX(2)) bt_row3 (code, v3[k], v3_std[k]);
            
//             assign sum[k] = (code==2'd3) ? (v1[k] ^ v2[k] ^ v3_std[k] ^ v4[k]) : (v1[k] ^ v2[k]);
//             assign err_vector[k] = ((!mode_syn && sum[k] == 10'd1) && !(k==0 && skip_first)) ? 1'b1 : 1'b0;
//         end
//     endgenerate

//     // =========================================================================
//     //  Feedback Logic (Next State)
//     // =========================================================================
    
//     // 1. Syndrome Mode Feedback (獨立計算)
//     wire [9:0] fb1_syn, fb2_syn, fb3_syn, fb4_syn;
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb1_syn (code, r1, poly_c1, poly_c1, poly_c1, fb1_syn);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb2_syn (code, r2, C1_P3, C2_P3, C3_P3, fb2_syn);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb3_syn (code, r3, 10'd0, 10'd0, C3_P5, fb3_syn);
//     MPCN_Universal #(.SHIFT(P)) mpcn_fb4_syn (code, r4, 10'd0, 10'd0, C3_P7, fb4_syn);

//     // 2. Chien Mode Feedback (Chain Reuse)
//     wire [9:0] fb1_ch = chain_v1[P]; 
//     wire [9:0] fb2_ch = chain_v2[P]; 
//     wire [9:0] fb3_ch = chain_v3[P]; 
//     wire [9:0] fb4_ch = chain_v4[P]; 

//     // 3. MUX Selection
//     wire [9:0] n1, n2, n3, n4;
//     assign n1 = mode_syn ? (fb1_syn ^ rem_m1) : fb1_ch;
//     assign n2 = mode_syn ? (fb2_syn ^ rem_m3) : fb2_ch; 
//     assign n3 = mode_syn ? (fb3_syn ^ rem_m5) : fb3_ch; 
//     assign n4 = mode_syn ? (fb4_syn ^ rem_m7) : fb4_ch; 

//     // --- Register Update & IBT ---
//     wire [9:0] l3_ibt;
//     BT_Universal #(.CHAIN_IDX(2), .IS_INVERSE(1)) ibt_l3 (code, lam3, l3_ibt);

//     always @(posedge clk) begin
//         if (!rst_n) begin
//             r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
//         end else if (load_chien) begin
//             r1 <= lam1; r2 <= lam2; 
//             r3 <= l3_ibt; 
//             r4 <= lam4;
//         end else begin
//             r1 <= n1; r2 <= n2;
//             if (code == 2'd3) begin r3 <= n3; r4 <= n4; end
//         end
//     end

//     // --- Output Logic ---
//     assign syn1 = r1;
//     BT_Universal #(.CHAIN_IDX(2)) bt_s3 (code, r2, syn3);
//     BT_Universal #(.CHAIN_IDX(3)) bt_s5 (code, r3, syn5);
//     BT_Universal #(.CHAIN_IDX(4)) bt_s7 (code, r4, syn7);

//     // Using updated interface
//     Square_Calc sq_s2 (.code(code), .data_in(syn1), .data_out(syn2));
//     Square_Calc sq_s4 (.code(code), .data_in(syn2), .data_out(syn4));
//     Square_Calc sq_s6 (.code(code), .data_in(syn3), .data_out(syn6));
//     Square_Calc sq_s8 (.code(code), .data_in(syn4), .data_out(syn8));

// endmodule

// module Multi_BCH_Dec_Top (
//     input  wire         clk,
//     input  wire         rst_n,
//     input  wire [1:0]   code,
//     input  wire         en,
//     input  wire         refresh,
//     input  wire         mode_syn,
//     input  wire         load_chien,     
//     input  wire         skip_first,
//     input  wire [7:0]   rx_data,
//     input  wire [9:0]   lam1, lam2, lam3, lam4,
    
//     output wire [9:0]   syn1, syn2, syn3, syn4, syn5, syn6, syn7, syn8,
//     output wire [7:0]   err_vector,
//     output wire         valid
// );

//     localparam P = 8;

//     // --- Input Processing (Syndrome Input Reduction) ---
//     wire [9:0] rem_m1, rem_m3, rem_m5, rem_m7;
//     Input_Reducer red (code, rx_data, rem_m1, rem_m3, rem_m5, rem_m7);

//     // --- Registers ---
//     reg [9:0] r1, r2, r3, r4;
//     reg [7:0] err_vector_r, err_vector_w;
//     reg valid_r;

//     // =========================================================================
//     //  1. Parallel Chain Architecture (Fully using MPCN_Fixed)
//     //     這是 Chien Search 的核心運算單元
//     // =========================================================================
    
//     // chain_vX[k] 節點宣告
//     wire [9:0] chain_v1 [0:P];
//     wire [9:0] chain_v2 [0:P];
//     wire [9:0] chain_v3 [0:P];
//     wire [9:0] chain_v4 [0:P];

//     assign chain_v1[0] = r1;
//     assign chain_v2[0] = r2;
//     assign chain_v3[0] = r3;
//     assign chain_v4[0] = r4;

//     // Parallel Outputs
//     wire [9:0] v1[0:P-1], v2[0:P-1], v3[0:P-1], v4[0:P-1];
//     wire [9:0] v3_std[0:P-1];
//     wire [9:0] sum[0:P-1];

//     genvar k;
//     generate
//         for(k=0; k<P; k=k+1) begin : par_chain
//             // ----------------------------------------------------------------
//             // Row 1 (Chien: checks alpha^i): 
//             // 使用 M1 (POLY_IDX=1), Step=1
//             // ----------------------------------------------------------------
//             MPCN_Fixed #(.SHIFT(1), .POLY_IDX(1)) stg_r1 (
//                 .code(code), 
//                 .data_in(chain_v1[k]), 
//                 .data_out(chain_v1[k+1])
//             );
//             assign v1[k] = chain_v1[k];

//             // ----------------------------------------------------------------
//             // Row 2 (Chien: checks alpha^2i): 
//             // 使用 M1 (POLY_IDX=1), Step=2
//             // ----------------------------------------------------------------
//             MPCN_Fixed #(.SHIFT(2), .POLY_IDX(1)) stg_r2 (
//                 .code(code), 
//                 .data_in(chain_v2[k]), 
//                 .data_out(chain_v2[k+1])
//             );
//             assign v2[k] = chain_v2[k];

//             // ----------------------------------------------------------------
//             // Row 3 (Chien: checks alpha^3i): 
//             // 使用 M3 (POLY_IDX=3), Step=1 (因為 m=10 時 alpha^3k 對應 x^k)
//             // ----------------------------------------------------------------
//             MPCN_Fixed #(.SHIFT(1), .POLY_IDX(3)) stg_r3 (
//                 .code(code), 
//                 .data_in(chain_v3[k]), 
//                 .data_out(chain_v3[k+1])
//             );
//             assign v3[k] = chain_v3[k];

//             // ----------------------------------------------------------------
//             // Row 4 (Chien: checks alpha^4i): 
//             // 使用 M1 (POLY_IDX=1), Step=4
//             // ----------------------------------------------------------------
//             MPCN_Fixed #(.SHIFT(4), .POLY_IDX(1)) stg_r4 (
//                 .code(code), 
//                 .data_in(chain_v4[k]), 
//                 .data_out(chain_v4[k+1])
//             );
//             assign v4[k] = chain_v4[k];

//             // ----------------------------------------------------------------
//             // Error Vector Logic
//             // ----------------------------------------------------------------
//             // Row 3 在 Chien Search 時是 M3 Basis，需轉回 Standard Basis
//             BT_Universal #(.CHAIN_IDX(2)) bt_row3 (code, v3[k], v3_std[k]);
            
//             assign sum[k] = (code==2'd3) ? (v1[k] ^ v2[k] ^ v3_std[k] ^ v4[k]) : (v1[k] ^ v2[k]);
//             assign err_vector_w[k] = ((!mode_syn && sum[k] == 10'd1) && !(k==0 && skip_first)) ? 1'b1 : 1'b0;
//         end
//     endgenerate

//     // =========================================================================
//     //  2. Feedback Logic (Next State Calculation)
//     // =========================================================================
    
//     // --- (A) Syndrome Mode Feedback ---
//     // Syndrome 計算需要 shift P (8) 次。
//     // 多項式分別對應 S1(M1), S3(M3), S5(M5), S7(M7)。
//     // 使用 MPCN_Fixed 的優勢：不需要切換多項式，直接實例化對應電路。
    
//     wire [9:0] fb1_syn, fb2_syn, fb3_syn, fb4_syn;

//     // Syn 1: Uses M1 (Poly 1), Shift P
//     MPCN_Fixed #(.SHIFT(P), .POLY_IDX(1)) fix_fb1_syn (.code(code), .data_in(r1), .data_out(fb1_syn));
    
//     // Syn 3: Uses M3 (Poly 3), Shift P
//     MPCN_Fixed #(.SHIFT(P), .POLY_IDX(3)) fix_fb2_syn (.code(code), .data_in(r2), .data_out(fb2_syn));
    
//     // Syn 5: Uses M5 (Poly 5), Shift P
//     MPCN_Fixed #(.SHIFT(P), .POLY_IDX(5)) fix_fb3_syn (.code(code), .data_in(r3), .data_out(fb3_syn));
    
//     // Syn 7: Uses M7 (Poly 7), Shift P
//     MPCN_Fixed #(.SHIFT(P), .POLY_IDX(7)) fix_fb4_syn (.code(code), .data_in(r4), .data_out(fb4_syn));

//     // --- (B) Chien Mode Feedback ---
//     // 直接使用 Parallel Chain 的尾端 (chain_vX[P])。
//     // 這代表 Register * alpha^(P * Step)，正是下一態所需。
    
//     wire [9:0] fb1_ch = chain_v1[P]; 
//     wire [9:0] fb2_ch = chain_v2[P]; 
//     wire [9:0] fb3_ch = chain_v3[P]; 
//     wire [9:0] fb4_ch = chain_v4[P]; 

//     // --- (C) MUX Selection ---
//     wire [9:0] n1, n2, n3, n4;
//     assign n1 = mode_syn ? (fb1_syn ^ rem_m1) : fb1_ch;
//     assign n2 = mode_syn ? (fb2_syn ^ rem_m3) : fb2_ch; 
//     assign n3 = mode_syn ? (fb3_syn ^ rem_m5) : fb3_ch; 
//     assign n4 = mode_syn ? (fb4_syn ^ rem_m7) : fb4_ch; 

//     // --- Register Update & IBT Load ---
//     wire [9:0] l3_ibt;
//     // Code 3 (m=10) 時，Lam3 必須轉 Basis (Standard -> M3) 才能載入
//     BT_Universal #(.CHAIN_IDX(2), .IS_INVERSE(1)) ibt_l3 (code, lam3, l3_ibt);

//     always @(posedge clk) begin
//         if (!rst_n) begin
//             r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
//         end else if (refresh) begin
//             r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
//         end else if (load_chien) begin
//             r1 <= lam1; r2 <= lam2; 
//             r3 <= l3_ibt; 
//             r4 <= lam4;
//         end else begin
//             r1 <= n1; r2 <= n2;
//             if (code == 2'd3) begin r3 <= n3; r4 <= n4; end
//         end
//     end

//     always @(posedge clk) begin
//         if (!rst_n) begin
//             err_vector_r <= 8'd0;
//         end else if (!mode_syn) begin
//             err_vector_r <= err_vector_w;
//         end
//     end

//     always @(posedge clk) begin
//         if (!rst_n) begin
//             valid_r <= 1'b0;
//         end else begin
//             valid_r <= en;
//         end
//     end

//     // --- Output Logic (Syndromes) ---
//     // Syndrome 輸出時，如果是特殊 Basis (S3/M3, S5/M5...) 需轉回 Standard
//     // 這裡我們假設 BT_Universal 支援將 M3/M5/M7 轉回 Standard
//     // (依據您原始程式碼的設定，這些 BT 是為了 S3, S5, S7 設計的)
//     assign syn1 = r1;
//     BT_Universal #(.CHAIN_IDX(2)) bt_s3 (code, r2, syn3);
//     BT_Universal #(.CHAIN_IDX(3)) bt_s5 (code, r3, syn5);
//     BT_Universal #(.CHAIN_IDX(4)) bt_s7 (code, r4, syn7);

//     // Square Calculation
//     Square_Calc sq_s2 (.code(code), .data_in(syn1), .data_out(syn2));
//     Square_Calc sq_s4 (.code(code), .data_in(syn2), .data_out(syn4));
//     Square_Calc sq_s6 (.code(code), .data_in(syn3), .data_out(syn6));
//     Square_Calc sq_s8 (.code(code), .data_in(syn4), .data_out(syn8));

//     assign err_vector = err_vector_r;
//     assign valid = valid_r;
// endmodule

module Multi_BCH_Dec_Top (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [1:0]   code,
    input  wire         en,
    input  wire         refresh,
    input  wire         mode_syn,
    input  wire         load_chien,     
    input  wire         skip_first,
    input  wire [7:0]   rx_data,
    input  wire [9:0]   lam1, lam2, lam3, lam4,
    
    output wire [9:0]   syn1, syn2, syn3, syn4, syn5, syn6, syn7, syn8,
    output wire [7:0]   err_vector,
    output wire         valid
);

    localparam P = 8;
    localparam HALF_P = 4; // Split point

    // --- Input Processing ---
    wire [9:0] rem_m1, rem_m3, rem_m5, rem_m7;
    Input_Reducer red (code, rx_data, rem_m1, rem_m3, rem_m5, rem_m7);

    // --- Registers ---
    reg [9:0] r1, r2, r3, r4;
    reg [7:0] err_vector_r; 
    wire [7:0] err_vector_w; // Wire for combinatorial logic
    reg valid_r;

    // =========================================================================
    //  1. Parallel Chain Architecture (Split Chain with Shortcut)
    // =========================================================================
    
    // Nodes: chain_vX[k]
    wire [9:0] chain_v1 [0:P];
    wire [9:0] chain_v2 [0:P];
    wire [9:0] chain_v3 [0:P];
    wire [9:0] chain_v4 [0:P];

    // --- Start of Chain (0 to 3) ---
    assign chain_v1[0] = r1;
    assign chain_v2[0] = r2;
    assign chain_v3[0] = r3;
    assign chain_v4[0] = r4;

    // --- Jump/Shortcut to Middle of Chain (Jump to Index 4) ---
    // Instead of waiting for chain_vX[3] -> MPCN(1) -> chain_vX[4],
    // we compute chain_vX[4] directly from rX using Shift(4).
    
    // Row 1 Jump: Shift 4 * Step(1) = 4
    MPCN_Fixed #(.SHIFT(4), .POLY_IDX(1)) jump_r1 (.code(code), .data_in(r1), .data_out(chain_v1[4]));
    
    // Row 2 Jump: Shift 4 * Step(2) = 8
    MPCN_Fixed #(.SHIFT(8), .POLY_IDX(1)) jump_r2 (.code(code), .data_in(r2), .data_out(chain_v2[4]));
    
    // Row 3 Jump: Shift 4 * Step(1) = 4 (For m=10, x^4)
    MPCN_Fixed #(.SHIFT(4), .POLY_IDX(3)) jump_r3 (.code(code), .data_in(r3), .data_out(chain_v3[4]));
    
    // Row 4 Jump: Shift 4 * Step(4) = 16 (Wait! Do we have Shift 16 generated?)
    // Note: If Python script only generated up to Shift 8, we might need to chain two Shift 8s or add Shift 16 support.
    // Assuming we use standard cascading for large shifts if logic isn't generated:
    // Option A: Update Python script to generate Shift 16.
    // Option B (Used here): Cascade two Shift 8s or use existing chain if Shift 16 unavailable.
    // **CRITICAL**: For P=8, Row 4 needs steps 4, 8, 12, 16... 
    // The "Jump" to k=4 needs shift = 4 * 4 = 16. 
    // If your MPCN_Fixed only supports 1, 2, 4, 8, we must cascade.
    
    // Row 4 Jump: Shift 4 * Step(4) = 16
    // Since we now have SHIFT=16 generated, we can do this in one step!
    MPCN_Fixed #(.SHIFT(16), .POLY_IDX(1)) jump_r4 (.code(code), .data_in(r4), .data_out(chain_v4[4]));


    // --- Parallel Evaluation Logic ---
    wire [9:0] v1[0:P-1], v2[0:P-1], v3[0:P-1], v4[0:P-1];
    wire [9:0] v3_std[0:P-1];
    wire [9:0] sum[0:P-1];

    genvar k;
    generate
        for(k=0; k<P; k=k+1) begin : par_chain
            // Calculate Next Node in Chain
            // Note: We skip calculation for k=3 -> k=4 because k=4 is driven by the Jump module above.
            
            if (k != 3) begin
                // Standard Step 1 calculation for chain linkage
                MPCN_Fixed #(.SHIFT(1), .POLY_IDX(1)) stg_r1 (.code(code), .data_in(chain_v1[k]), .data_out(chain_v1[k+1]));
                MPCN_Fixed #(.SHIFT(2), .POLY_IDX(1)) stg_r2 (.code(code), .data_in(chain_v2[k]), .data_out(chain_v2[k+1]));
                MPCN_Fixed #(.SHIFT(1), .POLY_IDX(3)) stg_r3 (.code(code), .data_in(chain_v3[k]), .data_out(chain_v3[k+1]));
                MPCN_Fixed #(.SHIFT(4), .POLY_IDX(1)) stg_r4 (.code(code), .data_in(chain_v4[k]), .data_out(chain_v4[k+1]));
            end 
            // Else (k=3): We do NOTHING here for chain linkage. 
            // chain_vX[4] is already driven by the "Jump" instances outside the loop.

            // Assign Output for this stage (Current Node)
            assign v1[k] = chain_v1[k];
            assign v2[k] = chain_v2[k];
            assign v3[k] = chain_v3[k];
            assign v4[k] = chain_v4[k];

            // Error Logic
            BT_Universal #(.CHAIN_IDX(2)) bt_row3 (code, v3[k], v3_std[k]);
            assign sum[k] = (code==2'd3) ? (v1[k] ^ v2[k] ^ v3_std[k] ^ v4[k]) : (v1[k] ^ v2[k]);
            assign err_vector_w[k] = ((!mode_syn && sum[k] == 10'd1) && !(k==0 && skip_first)) ? 1'b1 : 1'b0;
        end
    endgenerate

    // =========================================================================
    //  2. Feedback Logic
    // =========================================================================
    
    // (A) Syndrome Mode Feedback (Unchanged)
    wire [9:0] fb1_syn, fb2_syn, fb3_syn, fb4_syn;
    MPCN_Fixed #(.SHIFT(P), .POLY_IDX(1)) fix_fb1_syn (.code(code), .data_in(r1), .data_out(fb1_syn));
    MPCN_Fixed #(.SHIFT(P), .POLY_IDX(3)) fix_fb2_syn (.code(code), .data_in(r2), .data_out(fb2_syn));
    MPCN_Fixed #(.SHIFT(P), .POLY_IDX(5)) fix_fb3_syn (.code(code), .data_in(r3), .data_out(fb3_syn));
    MPCN_Fixed #(.SHIFT(P), .POLY_IDX(7)) fix_fb4_syn (.code(code), .data_in(r4), .data_out(fb4_syn));

    // (B) Chien Mode Feedback
    // Uses chain_vX[P] which is now produced faster thanks to the shortcut at k=4
    wire [9:0] fb1_ch = chain_v1[P]; 
    wire [9:0] fb2_ch = chain_v2[P]; 
    wire [9:0] fb3_ch = chain_v3[P]; 
    wire [9:0] fb4_ch = chain_v4[P]; 

    // (C) MUX & Register Updates (Unchanged)
    wire [9:0] n1, n2, n3, n4;
    assign n1 = mode_syn ? (fb1_syn ^ rem_m1) : fb1_ch;
    assign n2 = mode_syn ? (fb2_syn ^ rem_m3) : fb2_ch; 
    assign n3 = mode_syn ? (fb3_syn ^ rem_m5) : fb3_ch; 
    assign n4 = mode_syn ? (fb4_syn ^ rem_m7) : fb4_ch; 

    wire [9:0] l3_ibt;
    BT_Universal #(.CHAIN_IDX(2), .IS_INVERSE(1)) ibt_l3 (code, lam3, l3_ibt);

    always @(posedge clk) begin
        if (!rst_n) begin
            r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
        end else if (refresh) begin
            r1<=10'd0; r2<=10'd0; r3<=10'd0; r4<=10'd0;
        end else if (load_chien) begin
            r1 <= lam1; r2 <= lam2; 
            r3 <= l3_ibt; 
            r4 <= lam4;
        end else if (en) begin
            r1 <= n1; r2 <= n2;
            if (code == 2'd3) begin r3 <= n3; r4 <= n4; end
        end
    end

    // Valid & Output Registers (Unchanged)
    always @(posedge clk) begin
        if (!rst_n) err_vector_r <= 8'd0;
        else if (!mode_syn) err_vector_r <= err_vector_w;
    end
    always @(posedge clk) begin
        if (!rst_n) valid_r <= 1'b0;
        else valid_r <= en;
    end

    // Output Mapping (Unchanged)
    assign syn1 = r1;
    BT_Universal #(.CHAIN_IDX(2)) bt_s3 (code, r2, syn3);
    BT_Universal #(.CHAIN_IDX(3)) bt_s5 (code, r3, syn5);
    BT_Universal #(.CHAIN_IDX(4)) bt_s7 (code, r4, syn7);
    
    Square_Calc sq_s2 (.code(code), .data_in(syn1), .data_out(syn2));
    Square_Calc sq_s4 (.code(code), .data_in(syn2), .data_out(syn4));
    Square_Calc sq_s6 (.code(code), .data_in(syn3), .data_out(syn6));
    Square_Calc sq_s8 (.code(code), .data_in(syn4), .data_out(syn8));

    assign err_vector = err_vector_r;
    assign valid = valid_r;

endmodule


module Chien_Search_Engine (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [1:0]   code,
    input  wire         en,
    input  wire         refresh,
    input  wire         load_chien,     
    input  wire         skip_first,
    
    // Error Locator Polynomial Coefficients (Lambda)
    // For m=10, Lambda 3 should be passed in Standard Basis (this module handles IBT internally)
    input  wire [9:0]   lam1, lam2, lam3, lam4,
    
    output wire [7:0]   err_vector,
    output wire         valid
);

    localparam P = 8;
    
    // --- Registers ---
    reg [9:0] r1, r2, r3, r4;
    reg [7:0] err_vector_r; 
    wire [7:0] err_vector_w;
    reg valid_r;

    // =========================================================================
    //  1. Parallel Chain Architecture (Split Chain with Shortcut)
    // =========================================================================
    
    // Chain Nodes: chain_vX[k]
    // chain_vX[0] is the register output
    // chain_vX[P] is the feedback input (Next State)
    wire [9:0] chain_v1 [0:P];
    wire [9:0] chain_v2 [0:P];
    wire [9:0] chain_v3 [0:P];
    wire [9:0] chain_v4 [0:P];

    // --- Start of Chain (0) ---
    assign chain_v1[0] = r1;
    assign chain_v2[0] = r2;
    assign chain_v3[0] = r3;
    assign chain_v4[0] = r4;

    // --- Jump/Shortcut to Middle of Chain (Jump to Index 4) ---
    // Optimizes timing by computing chain_vX[4] directly from rX
    
    // Row 1 (Step 1): Shift 4 * 1 = 4
    MPCN_Fixed #(.SHIFT(4), .POLY_IDX(1)) jump_r1 (.code(code), .data_in(r1), .data_out(chain_v1[4]));
    
    // Row 2 (Step 2): Shift 4 * 2 = 8
    MPCN_Fixed #(.SHIFT(8), .POLY_IDX(1)) jump_r2 (.code(code), .data_in(r2), .data_out(chain_v2[4]));
    
    // Row 3 (Step 1): Shift 4 * 1 = 4 (For m=10, checks alpha^3k which maps to x^k)
    MPCN_Fixed #(.SHIFT(4), .POLY_IDX(3)) jump_r3 (.code(code), .data_in(r3), .data_out(chain_v3[4]));
    
    // Row 4 (Step 4): Shift 4 * 4 = 16
    // Requires updated Python script that generates SHIFT=16
    MPCN_Fixed #(.SHIFT(16), .POLY_IDX(1)) jump_r4 (.code(code), .data_in(r4), .data_out(chain_v4[4]));

    // --- Parallel Evaluation Logic ---
    wire [9:0] v1[0:P-1], v2[0:P-1], v3[0:P-1], v4[0:P-1];
    wire [9:0] v3_std[0:P-1];
    wire [9:0] sum[0:P-1];

    genvar k;
    generate
        for(k=0; k<P; k=k+1) begin : par_chain
            // Calculate Next Node in Chain
            // Skip k=3 because k=4 is driven by Jump logic above
            if (k != 3) begin
                // Standard Step Calculations
                // Row 1 (Step 1)
                MPCN_Fixed #(.SHIFT(1), .POLY_IDX(1)) stg_r1 (.code(code), .data_in(chain_v1[k]), .data_out(chain_v1[k+1]));
                // Row 2 (Step 2)
                MPCN_Fixed #(.SHIFT(2), .POLY_IDX(1)) stg_r2 (.code(code), .data_in(chain_v2[k]), .data_out(chain_v2[k+1]));
                // Row 3 (Step 1)
                MPCN_Fixed #(.SHIFT(1), .POLY_IDX(3)) stg_r3 (.code(code), .data_in(chain_v3[k]), .data_out(chain_v3[k+1]));
                // Row 4 (Step 4)
                MPCN_Fixed #(.SHIFT(4), .POLY_IDX(1)) stg_r4 (.code(code), .data_in(chain_v4[k]), .data_out(chain_v4[k+1]));
            end 

            // Assign Output for this stage
            assign v1[k] = chain_v1[k];
            assign v2[k] = chain_v2[k];
            assign v3[k] = chain_v3[k];
            assign v4[k] = chain_v4[k];

            // Error Logic
            // For Code 3 (m=10), Row 3 is in M3 Basis, needs conversion to Standard Basis
            BT_Universal #(.CHAIN_IDX(2)) bt_row3 (code, v3[k], v3_std[k]);
            
            // Summation: Code 3 checks 4 terms, others check 2 terms (v1 ^ v2)
            assign sum[k] = (code==2'd3) ? (v1[k] ^ v2[k] ^ v3_std[k] ^ v4[k]) : (v1[k] ^ v2[k]);
            
            // Error Vector Generation
            // If sum is 1, it's a root (error location). 
            // skip_first handles the alpha^0 case if needed.
            assign err_vector_w[k] = (sum[k] == 10'd1 && !(k==0 && skip_first)) ? 1'b1 : 1'b0;
        end
    endgenerate

    // =========================================================================
    //  2. Feedback Logic (Next State)
    // =========================================================================
    
    // In Chien mode, the feedback is simply the chain output after P steps.
    // This represents: State_Next = State_Curr * alpha^(P * Step)
    wire [9:0] n1 = chain_v1[P];
    wire [9:0] n2 = chain_v2[P];
    wire [9:0] n3 = chain_v3[P];
    wire [9:0] n4 = chain_v4[P];

    // =========================================================================
    //  3. Register Update & Load Logic
    // =========================================================================

    // Inverse Basis Transform for Lambda 3 (Standard -> M3 Basis)
    wire [9:0] l3_ibt;
    BT_Universal #(.CHAIN_IDX(2), .IS_INVERSE(1)) ibt_l3 (code, lam3, l3_ibt);

    always @(posedge clk) begin
        if (!rst_n) begin
            r1 <= 10'd0; r2 <= 10'd0; r3 <= 10'd0; r4 <= 10'd0;
        end else if (refresh) begin
            r1 <= 10'd0; r2 <= 10'd0; r3 <= 10'd0; r4 <= 10'd0;
        end else if (load_chien) begin
            r1 <= lam1; 
            r2 <= lam2; 
            r3 <= l3_ibt; // Load transformed Lambda 3
            r4 <= lam4;
        end else if (en) begin
            // Only update if Chien Search is enabled/running
            r1 <= n1; 
            r2 <= n2;
            if (code == 2'd3) begin 
                r3 <= n3; 
                r4 <= n4; 
            end
        end
    end

    // =========================================================================
    //  4. Output Registers
    // =========================================================================
    
    always @(posedge clk) begin
        if (!rst_n) begin
            err_vector_r <= 8'd0;
            valid_r <= 1'b0;
        end else if (refresh) begin
            err_vector_r <= 8'd0;
            valid_r <= 1'b0;
        end else begin
            err_vector_r <= (en) ? err_vector_w : 8'd0;
            valid_r <= en;
        end
    end

    assign err_vector = err_vector_r;
    assign valid = valid_r;

endmodule