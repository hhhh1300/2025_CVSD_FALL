module Soft_score (
    input  wire          clk,
    input  wire          rst_n,
    input  wire          start,          
    input  wire          refresh,
    
    // Chase Algorithm  (p=2) 
    input  wire [9:0]    min_idx1,       // Least reliable bit index 1, pat_idx_r[1]
    input  wire [9:0]    min_idx2,       // Least reliable bit index 2, pat_idx_r[0]
    input  wire [1:0]    pat_idx,        // Pattern index for current calculation (00,01,10,11)
    
    // LLR     
    input  wire signed [7:0] llr_data_min_idx1,   // min_idx1
    input  wire signed [7:0] llr_data_min_idx2,   // min_idx2
    input  wire signed [7:0] llr_data1,   // (n-1)-pat0_locs_0
    input  wire signed [7:0] llr_data2,   // (n-1)-pat0_locs_1
    input  wire signed [7:0] llr_data3,   // (n-1)-pat0_locs_2
    input  wire signed [7:0] llr_data4,   // (n-1)-pat0_locs_3
    input  wire          finish,         // finish signal from top module
    
    // Pattern (t=4) 00 01 10 11 goes in sequential
    input  wire [9:0]    pat0_locs_0, pat0_locs_1, pat0_locs_2, pat0_locs_3, // error location
    input  wire          pat_valid,    
    input  wire          out_can_go,    // top module can accept new data

    // result
    output reg [9:0]    error,    // small to big
    output reg          valid,          
    output reg          ending          
);

    // FSM
    localparam S_IDLE      = 3'd0;
    localparam S_COMP     = 3'd3; 
    localparam S_DONE      = 3'd4; 
    localparam S_END       = 3'd5;

    localparam INVALID_VAL = 10'd1023;

    // reg and wire
    reg [2:0]   state_r, state_w;
    reg [1:0]   pat_idx_r; // what pattern is now 00 01 10 11   
    reg [1:0]   pat_idx_r_r;
    reg start_r, pat_valid_r;
    reg signed [10:0] terms1, terms2, terms3, terms4, terms_min1, terms_min2; // error1 ~ error4 + LLR error
    reg signed [10:0] terms1_r, terms2_r, terms3_r, terms4_r, terms_min1_r, terms_min2_r;
    // // LLR abs
    wire [7:0]  abs_llr_min1, abs_llr_min2, abs_llr1, abs_llr2, abs_llr3, abs_llr4;
    // assign abs_llr_min1 = (llr_data_min_idx1[7]) ? (~llr_data_min_idx1 + 1'b1) : llr_data_min_idx1; 
    // assign abs_llr_min2 = (llr_data_min_idx2[7]) ? (~llr_data_min_idx2 + 1'b1) : llr_data_min_idx2; 
    assign abs_llr1 = (llr_data1[7]) ? (~llr_data1 + 1'b1) : llr_data1; 
    assign abs_llr2 = (llr_data2[7]) ? (~llr_data2 + 1'b1) : llr_data2; 
    assign abs_llr3 = (llr_data3[7]) ? (~llr_data3 + 1'b1) : llr_data3; 
    assign abs_llr4 = (llr_data4[7]) ? (~llr_data4 + 1'b1) : llr_data4;
    // assign terms
    always @(*) begin
        terms1 = (pat0_locs_0 == INVALID_VAL) ? 0 : abs_llr1 * (-3'sd2);
        terms2 = (pat0_locs_1 == INVALID_VAL) ? 0 : abs_llr2 * (-3'sd2);
        terms3 = (pat0_locs_2 == INVALID_VAL) ? 0 : abs_llr3 * (-3'sd2);
        terms4 = (pat0_locs_3 == INVALID_VAL) ? 0 : abs_llr4 * (-3'sd2); // -2 * llr as the change value
        // case (pat_idx_r)
        //     2'b00: begin 
        //         terms_min1 = {{3{1'b0}}, abs_llr_min1};
        //         terms_min2 = {{3{1'b0}}, abs_llr_min2};
        //     end
        //     2'b01: begin
        //         terms_min1 = {{3{1'b0}}, abs_llr_min1};
        //         terms_min2 = ~abs_llr_min2 + 1'b1; // -1 * abs_value
        //     end
        //     2'b10: begin
        //         terms_min1 = ~abs_llr_min1 + 1'b1; // -1 * abs_value 
        //         terms_min2 = {{3{1'b0}}, abs_llr_min2};
        //     end
        //     2'b11: begin
        //         terms_min1 = ~abs_llr_min1 + 1'b1; // -1 * abs_value 
        //         terms_min2 = ~abs_llr_min2 + 1'b1; // -1 * abs_value
        //     end
        // endcase
        // case (pat_idx_r)
        case (pat_idx_r)
            2'b00: begin // no flip
                terms_min1 = 0;
                terms_min2 = 0;
            end
            2'b01: begin // flip min_idx1
                // terms_min1 = 0;
                // terms_min2 = llr_data_min_idx2 * (-3'sd2); 
                terms_min1 = llr_data_min_idx1 * (-3'sd2); 
                terms_min2 = 0;
            end
            2'b10: begin // flip min_idx2
                // terms_min1 = llr_data_min_idx1 * (-3'sd2); 
                // terms_min2 = 0;
                terms_min1 = 0;
                terms_min2 = llr_data_min_idx2 * (-3'sd2); 
            end
            2'b11: begin // flip both
                terms_min1 = llr_data_min_idx1 * (-3'sd2); 
                terms_min2 = llr_data_min_idx2 * (-3'sd2); 
            end
        endcase
        // deal with the special case when min_idx1 equals to pat0_locs_0
        // if(pat0_locs_0 == min_idx1)begin
        //     if(pat_idx_r[1])begin // 1 -> 0
        //         terms1 = abs_llr_min1 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms1 = abs_llr_min1 * (-3'sd2);
        //     end
        // end 
        // else if(pat0_locs_0 == min_idx2)begin
        //     if(pat_idx_r[0])begin // 1 -> 0
        //         terms1 = abs_llr_min2 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms1 = abs_llr_min2 * (-3'sd2);
        //     end
        // end 
        // if(pat0_locs_1 == min_idx1)begin
        //     if(pat_idx_r[1])begin // 1 -> 0
        //         terms2 = abs_llr_min1 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms2 = abs_llr_min1 * (-3'sd2);
        //     end
        // end 
        // else if(pat0_locs_1 == min_idx2)begin
        //     if(pat_idx_r[0])begin // 1 -> 0
        //         terms2 = abs_llr_min2 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms2 = abs_llr_min2 * (-3'sd2);
        //     end
        // end 
        // if(pat0_locs_2 == min_idx1)begin
        //     if(pat_idx_r[1])begin // 1 -> 0
        //         terms3 = abs_llr_min1 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms3 = abs_llr_min1 * (-3'sd2);
        //     end
        // end 
        // else if(pat0_locs_2 == min_idx2)begin
        //     if(pat_idx_r[0])begin // 1 -> 0
        //         terms3 = abs_llr_min2 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms3 = abs_llr_min2 * (-3'sd2);
        //     end
        // end 
        // if(pat0_locs_3 == min_idx1)begin
        //     if(pat_idx_r[1])begin // 1 -> 0
        //         terms4 = abs_llr_min1 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms4 = abs_llr_min1 * (-3'sd2);
        //     end
        // end 
        // else if(pat0_locs_3 == min_idx2)begin
        //     if(pat_idx_r[0])begin // 1 -> 0
        //         terms4 = abs_llr_min2 * (3'sd2);
        //     end
        //     else begin // 0 -> 1
        //         terms4 = abs_llr_min2 * (-3'sd2);
        //     end
        // end 
        if ((pat0_locs_0 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_0 == min_idx2 && pat_idx_r_r[1])) begin // don't need to flip, add back the value
            terms1 = abs_llr1 * 3'sd2;
        end
        if ((pat0_locs_1 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_1 == min_idx2 && pat_idx_r_r[1])) begin
            terms2 = abs_llr2 * 3'sd2;
        end
        if ((pat0_locs_2 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_2 == min_idx2 && pat_idx_r_r[1])) begin
            terms3 = abs_llr3 * 3'sd2;
        end
        if ((pat0_locs_3 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_3 == min_idx2 && pat_idx_r_r[1])) begin
            terms4 = abs_llr4 * 3'sd2;
        end
    end

    
    // score calculate and store
    // reg signed[15:0]  acc_score;       
    // reg signed[15:0]  max_score_r, max_score_w;       // min score_for now
    reg signed[13:0]  acc_score_r, acc_score_w;       
    reg signed[13:0]  max_score_r, max_score_w;          // min score_for now
    reg [9:0] best_error1_r, best_error2_r, best_error3_r, best_error4_r, best_error_min1_r, best_error_min2_r;
    reg [9:0] best_error1_w, best_error2_w, best_error3_w, best_error4_w, best_error_min1_w, best_error_min2_w;
    
    

    wire [9:0] error_min1 = (best_error_min1_r < best_error_min2_r)? best_error_min1_r : best_error_min2_r; // small
    wire [9:0] error_min2 = (best_error_min1_r < best_error_min2_r)? best_error_min2_r : best_error_min1_r; // big

    
    reg [2:0] cnt_r, cnt_w;              // Counter for 6 output cycles
    reg [1:0] ptr_min_r, ptr_min_w;          // Pointer for error_min group (0-2)
    reg [2:0] ptr_best_r, ptr_best_w;         // Pointer for best_error group (0-4)
    reg [9:0] cand_min;         // Candidate value from min group (Assuming 10-bit width)
    reg [9:0] cand_best;        // Candidate value from best group
    reg       min_is_valid;     // Flag: Is cand_min valid?
    reg       best_is_valid;
    reg flag_r, flag_w;
    // reg curr_valid;

    always @(*) begin
        state_w = state_r;
        // pat_idx_r_w = (!rst_n) ? 2'd0:pat_idx_r;
        max_score_w = max_score_r;
        valid = 0;
        ending = 0;
        cnt_w = cnt_r;
        ptr_min_w = ptr_min_r;
        ptr_best_w = ptr_best_r;
        error = 0;
        best_error1_w = best_error1_r;
        best_error2_w = best_error2_r;
        best_error3_w = best_error3_r;
        best_error4_w = best_error4_r;
        best_error_min1_w = best_error_min1_r;
        best_error_min2_w = best_error_min2_r;
        acc_score_w = acc_score_r;
        flag_w = flag_r;
        cand_min = 0;
        cand_best = 0;
        min_is_valid = 0;
        best_is_valid = 0;
        case (state_r)
            S_IDLE: begin
                if (start_r) begin
                    acc_score_w = (pat_valid_r)? (terms1_r + terms2_r + terms3_r + terms4_r + terms_min1_r + terms_min2_r): -14'sd8192 ; // if pattern not valid, set to min value(2's complement)
                    state_w = S_COMP;
                end
            end
            S_COMP: begin
                    if(acc_score_r > max_score_r) begin
                        max_score_w = acc_score_r;
                        // if error is same as error location, or the error is not flip
                        best_error_min1_w = ((min_idx1 == pat0_locs_0) || (min_idx1 == pat0_locs_1) || (min_idx1 == pat0_locs_2) || (min_idx1 == pat0_locs_3) || !pat_idx_r_r[0])? INVALID_VAL:min_idx1;
                        best_error_min2_w = ((min_idx2 == pat0_locs_0) || (min_idx2 == pat0_locs_1) || (min_idx2 == pat0_locs_2) || (min_idx2 == pat0_locs_3) || !pat_idx_r_r[1])? INVALID_VAL:min_idx2;
                        // error same to the flip bit ( double flip => no flip)
                        best_error1_w = (pat0_locs_0 == INVALID_VAL || (pat0_locs_0 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_0 == min_idx2 && pat_idx_r_r[1]))?INVALID_VAL: pat0_locs_0;
                        best_error2_w = (pat0_locs_1 == INVALID_VAL || (pat0_locs_1 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_1 == min_idx2 && pat_idx_r_r[1]))?INVALID_VAL: pat0_locs_1;
                        best_error3_w = (pat0_locs_2 == INVALID_VAL || (pat0_locs_2 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_2 == min_idx2 && pat_idx_r_r[1]))?INVALID_VAL: pat0_locs_2;
                        best_error4_w = (pat0_locs_3 == INVALID_VAL || (pat0_locs_3 == min_idx1 && pat_idx_r_r[0]) || (pat0_locs_3 == min_idx2 && pat_idx_r_r[1]))?INVALID_VAL: pat0_locs_3;
                    end
                    // flag_w = (pat_idx_r == 3); // last pattern
                    state_w = (pat_idx_r_r == 3)? S_DONE : S_IDLE;
                    // pat_idx_r_w = pat_idx_r + 1'b1;
                    // pat_idx_r_w = pat_idx_r + 2'd1;
                    // if ((min_idx1 != INVALID_VAL) && (min_idx1 == min_idx2) && !flag_r)begin
                    //     ptr_min_w = 1'b1;
                    //     flag_w = 1'b1;
                    // end
            end
            S_DONE: begin
                if (out_can_go )begin
                    if (cnt_r < 6) begin
                        // Select Candidates 
                        // Select current candidate from 'error_min' group
                        // cand_min = (ptr_min_r == 0) ? error_min1 : error_min2;
                        case (ptr_min_r)
                            2'd0: cand_min = error_min1;
                            2'd1: cand_min = error_min2;
                            default: cand_min = INVALID_VAL;
                        endcase
                        // Select current candidate from 'best_error' group
                        case (ptr_best_r)
                            3'd0: cand_best = best_error4_r;
                            3'd1: cand_best = best_error3_r;
                            3'd2: cand_best = best_error2_r;
                            3'd3: cand_best = best_error1_r;
                            default: cand_best = INVALID_VAL; // Covers index 3
                        endcase

                        // Validity Check 
                        // A signal is VALID if Pointer is within bounds AND Value is not 1023 
                        min_is_valid  = (ptr_min_r < 2) && (cand_min != INVALID_VAL); 
                        best_is_valid = (ptr_best_r < 4) && (cand_best != INVALID_VAL);

                        // -------------------------------------------------------------
                        // Compare and Output (Merge Sort Logic)
                        // -------------------------------------------------------------
                        // Priority Logic:
                        // 1. If 'min' is VALID and ('best' is INVALID or 'min' <= 'best') -> Pick Min
                        // 2. Otherwise -> Pick Best (this handles cases where Min is invalid, or Best is smaller)
                        if (ptr_best_r < 4 && !best_is_valid) begin
                            ptr_best_w = ptr_best_r + 1'b1;
                        end else begin
                            if (min_is_valid && (!best_is_valid || cand_min <= cand_best)) begin
                                error = cand_min;
                                ptr_min_w = ptr_min_r + 1'b1;
                            end 
                            else begin
                                error = cand_best; 
                                ptr_best_w = ptr_best_r + 1'b1;
                            end
                            cnt_w = cnt_r + 1'b1;
                            state_w = (cnt_r == 5 || (!min_is_valid && !best_is_valid))? S_END:S_DONE;
                            // valid = (!(error == INVALID_VAL)) && (state_w == S_DONE); // make every signal only output once
                            valid = (!(error == INVALID_VAL)); // make every signal only output once
                        end
                    end 
                end
            end
            S_END: begin
                state_w = S_END; 
                ending = 1;
                valid = 0;
                if (finish) begin
                    state_w = S_IDLE;
                    cnt_w = 0;
                    // pat_idx_r_w = 0;
                    max_score_w = -14'sd8192; // max value
                    ptr_min_w = 0;
                    ptr_best_w = 0;
                    flag_w = 0;
                end
            end
            default: begin
                state_w = S_IDLE; 
            end

        endcase
    end

    // Sequential
    always @(posedge clk) begin
        if (!rst_n) begin
            state_r <= S_IDLE;
            pat_idx_r <= 0;
            max_score_r <= -14'sd8192; // max value
            // cnt_r <= 0;
            cnt_r <= 2'd0;
            ptr_min_r <= 0;
            ptr_best_r <= 0;
            best_error1_r <= 0;
            best_error2_r <= 0;
            best_error3_r <= 0;
            best_error4_r <= 0;
            best_error_min1_r <= 0;
            best_error_min2_r <= 0;
            flag_r <= 0;
            acc_score_r <= 0;
            pat_idx_r_r <= 0;
            terms1_r <= 0;
            terms2_r <= 0;
            terms3_r <= 0;
            terms4_r <= 0;
            terms_min1_r <= 0;
            terms_min2_r <= 0;
            start_r <= 0;
            pat_valid_r <= 0;
        end else if (refresh) begin
            state_r <= S_IDLE;
            pat_idx_r <= 0;
            max_score_r <= -14'sd8192; // max value
            cnt_r <= 2'd0;
            ptr_min_r <= 0;
            ptr_best_r <= 0;
            best_error1_r <= 0;
            best_error2_r <= 0;
            best_error3_r <= 0;
            best_error4_r <= 0;
            best_error_min1_r <= 0;
            best_error_min2_r <= 0;
            flag_r <= 0;
            acc_score_r <= 0;
            pat_idx_r_r <= 0;
            terms1_r <= 0;
            terms2_r <= 0;
            terms3_r <= 0;
            terms4_r <= 0;
            terms_min1_r <= 0;
            terms_min2_r <= 0;
            start_r <= 0;
            pat_valid_r <= 0;
        end else begin
            state_r <= state_w;
            pat_idx_r <= pat_idx;
            max_score_r <= max_score_w;
            cnt_r <= cnt_w;
            ptr_min_r <= ptr_min_w;
            ptr_best_r <= ptr_best_w;
            best_error1_r <= best_error1_w;
            best_error2_r <= best_error2_w;
            best_error3_r <= best_error3_w;
            best_error4_r <= best_error4_w;
            best_error_min1_r <= best_error_min1_w;
            best_error_min2_r <= best_error_min2_w;
            flag_r <= flag_w;
            acc_score_r <= acc_score_w;
            pat_idx_r_r <= pat_idx_r;
            terms1_r <= terms1;
            terms2_r <= terms2;
            terms3_r <= terms3;
            terms4_r <= terms4;
            terms_min1_r <= terms_min1;
            terms_min2_r <= terms_min2;
            start_r <= start;
            pat_valid_r <= pat_valid;
        end
    end
endmodule