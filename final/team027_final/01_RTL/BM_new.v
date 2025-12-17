module AlgorithmPB (
    input  wire          clk,
    input  wire          rstn,
    input  wire          start,
    input  wire [1:0]    code_mode,     // 1: (63,51), 2: (255,239), 3: (1023,983)
    
    // Syndromes Inputs (S1 to S8)
    input  wire [9:0]    S1, S2, S3, S4, S5, S6, S7, S8,

    // Error Location Polynomial Coefficients (Sigma)
    // Expanded to support up to sigma_8 based on 8 syndromes input
    output [9:0] sigma_1,
    output [9:0] sigma_2,
    output [9:0] sigma_3,
    output [9:0] sigma_4,
    output [9:0] sigma_5, // Added
    output [9:0] sigma_6, // Added
    output [9:0] sigma_7, // Added
    output [9:0] sigma_8, // Added
    output done 
);

    //=========================================================================
    // 1. Parameters & Constants
    //=========================================================================
    // Max syndromes is 8, so max steps = 8.
    // Max sigma degree can technically reach 8 (though usually t=4).
    localparam MAX_DEG = 8; 

    // FSM States
    localparam S_IDLE   = 2'd0;
    localparam S_CALC_D = 2'd1;
    localparam S_UPDATE = 2'd2;
    localparam S_DONE   = 2'd3;

    //=========================================================================
    // 2. Internal Signals & Registers
    //=========================================================================
    
    // --- Sequential Registers ---
    reg [1:0]   state_r, state_w;
    
    // Algorithm State Variables
    // mu represents the current step 'k' (0 to 2t-1)
    reg [3:0]   mu_r, mu_w; 
    
    // Current degree of sigma (L)
    reg [3:0]   L_mu_r, L_mu_w;   
    reg [3:0]   L_rho_r, L_rho_w;   
    wire [4:0]  L_update;
    wire [4:0]  rho_minus_L_rho;

    // History Variables (for rho/B(x))
    reg         rho_is_init_r, rho_is_init_w; // Flag for initial state of rho
    reg [3:0]   rho_r, rho_w;         // The step index where the last update occurred
    reg [9:0]   d_rho_r, d_rho_w;             // Discrepancy at step rho
    reg [9:0]   d_mu_r, d_mu_w;               // Current Discrepancy

    // Polynomial Registers (Indices 0 to 8)
    reg [9:0]   sigma_r [0:MAX_DEG], sigma_w [0:MAX_DEG];
    reg [9:0]   sigma_rho_r [0:MAX_DEG], sigma_rho_w [0:MAX_DEG]; 
    
    reg done_r, done_w;
    
    // Syndrome Array (Mapped 1-8 for easy indexing)
    reg [9:0] S_r[1:8], S_w[1:8];

    // --- Combinational Signals ---
    reg [3:0]   steps_limit; // Total iterations (2t)
    reg [3:0]   cnt_r, cnt_w; // Loop counter for sequential calculation

    // Helper signals for GF arithmetic
    reg [9:0]   gf_sum_term;
    reg [9:0]   gf_mult_res;
    reg [9:0]   gf_scale;
    integer     i, j;
    reg [4:0]   shift_amt;

    // Inverse wires
    wire [9:0] d_rho10_inv;
    wire [7:0] d_rho8_inv;
    wire [5:0] d_rho6_inv;
    wire [9:0] mult_inv; // The inverse of d_rho
    reg [9:0] mult_inv_r;


    // Select correct inverse based on mode
    assign mult_inv = (code_mode == 2'd3) ? d_rho10_inv : 
                      (code_mode == 2'd2) ? {2'b0, d_rho8_inv} :
                                            {4'b0, d_rho6_inv};
    // L update calculation
    assign L_update = L_rho_r + shift_amt;
    assign rho_minus_L_rho = rho_r - L_rho_r;
    // spyglass
    wire [4:0] mu_r_add_1 = (mu_r + 1'b1);
    reg [4:0] mu_r_add_1_minus_cnt;
    // Output assignment
    assign sigma_1 = sigma_r[1];
    assign sigma_2 = sigma_r[2];
    assign sigma_3 = sigma_r[3];
    assign sigma_4 = sigma_r[4];
    assign sigma_5 = sigma_r[5];
    assign sigma_6 = sigma_r[6];
    assign sigma_7 = sigma_r[7];
    assign sigma_8 = sigma_r[8];
    assign done    = done_r;

    //=========================================================================
    // 3. GF Arithmetic Functions
    //=========================================================================
    function automatic[9:0] gf_add;
        input [9:0] a, b;
        begin
            gf_add = a ^ b; // GF(2^m) addition is bitwise XOR
        end
    endfunction

    // Note: Actual GF Multiplication functions are at the bottom of the file
    // to keep the main logic clear. I used generic naming in logic.

    //=========================================================================
    // 4. Inversion Modules Instantiation
    //=========================================================================
    gf10_inv_poly u_gf10_inv( .poly(d_rho_r[9:0]), .inverse(d_rho10_inv) );
    gf8_inv_poly  u_gf8_inv ( .poly(d_rho_r[7:0]), .inverse(d_rho8_inv)  );
    gf6_inv_poly  u_gf6_inv ( .poly(d_rho_r[5:0]), .inverse(d_rho6_inv)  );

    //=========================================================================
    // 5. Combinational Logic (FSM & Algorithm)
    //=========================================================================
    always @(*) begin
        // --- Defaults to prevent latches ---
        for (i=0; i<=MAX_DEG; i=i+1) begin
            sigma_w[i]     = sigma_r[i];
            sigma_rho_w[i] = sigma_rho_r[i];
        end
        for (i=1; i<=8; i=i+1) begin
            S_w[i] = S_r[i];
        end
        L_mu_w           = L_mu_r;
        L_rho_w          = L_rho_r;
        rho_is_init_w = rho_is_init_r;
        rho_w         = rho_r;
        mu_w          = mu_r;
        state_w       = state_r;
        d_rho_w       = d_rho_r;
        d_mu_w        = d_mu_r;
        cnt_w         = cnt_r;
        shift_amt     = 0;
        done_w        = 0;
        
        // Define iteration limit based on input availability (8 syndromes)
        // Standard BMA runs for 2t steps. With 8 syndromes, we run 8 steps (0 to 7).
        // steps_limit = 4'd8; 
        steps_limit = (code_mode == 2'd3) ? 4'd8 : 4'd4; //  Mode 3: t=4, Modes 1 & 2: t=2; 

        case (state_r)
            S_IDLE: begin
                if (start) begin
                    state_w = S_CALC_D;
                end
                
                // Reset variables
                mu_w          = 0;
                L_mu_w        = 0;
                L_rho_w       = 0;
                rho_is_init_w = 1'b1; // Initial state implies rho = -1
                rho_w         = 0;
                d_rho_w       = 1;    // d_(-1) = 1
                d_mu_w        = 0;
                cnt_w         = 0;

                // Init polynomials: sigma(x) = 1 (index 0 is 1, others 0)
                sigma_w[0]     = 1;
                sigma_rho_w[0] = 1;
                for (i=1; i<=MAX_DEG; i=i+1) begin 
                    sigma_w[i]     = 0;
                    sigma_rho_w[i] = 0;
                end
                
                // Capture Syndromes
                for (i=1; i<=8; i=i+1) begin
                    S_w[i] = (i==1) ? S1 : (i==2) ? S2 : (i==3) ? S3 : (i==4) ? S4 :
                             (i==5) ? S5 : (i==6) ? S6 : (i==7) ? S7 : S8;
                end
            end

            S_CALC_D: begin 
                // ----------------------------------------------------------------
                // Standard BMA Discrepancy Calculation
                // d_mu = S_(mu+1) + sum(sigma_j * S_(mu+1-j)) for j=1 to L
                // ----------------------------------------------------------------
                
                // Initialize sum with the leading syndrome term S_(mu+1)
                // Note: mu_r goes from 0 to 7. S is indexed 1 to 8.
                // So S index is mu_r + 1.
                // if (mu_r < 8)
                //     d_mu_w = S_r[mu_r + 1];
                // else
                //     d_mu_w = 0; // Should not happen within bounds

                // // Compute Convolution Sum
                // for (j=1; j<=MAX_DEG; j=j+1) begin
                //     if (j <= L_mu_r) begin
                //         // Need S index: (mu_r + 1) - j
                //         // Example: mu=0 (Calc S1), L=0 -> loop doesn't run. d=S1.
                //         // Example: mu=1 (Calc S2), L=1 -> d = S2 + sigma1*S1.
                //         if ((mu_r + 1) > j) begin 
                //             gf_mult_res = gf_mult(code_mode, sigma_r[j], S_r[mu_r + 1 - j]);
                //             d_mu_w      = gf_add(d_mu_w, gf_mult_res);
                //         end
                //     end
                // end
                // state_w = S_UPDATE;

                if (cnt_r >  L_mu_r) begin
                    // Loop Finished
                    state_w = S_UPDATE;
                end 
                else if (cnt_r == 0) begin
                    cnt_w = cnt_r + 1'b1;
                    if (mu_r < 4'd8)
                        d_mu_w = S_r[mu_r_add_1[3:0]];
                    else
                        d_mu_w = 0; // Should not happen within bounds
                end 
                else begin
                    // Loop Continue
                    state_w = S_CALC_D; 
                    
                    // Increment counter
                    cnt_w = cnt_r + 1'b1;

                    // Compute: d_mu = d_mu + (sigma_j * S_(mu+1-j))
                    // Check bounds: valid S index is (mu+1-j) >= 1 -> (mu+1) > j
                    mu_r_add_1_minus_cnt = mu_r_add_1 - cnt_r;
                    if ((mu_r + 1'b1) > cnt_r) begin
                        // gf_mult_res = gf_mult(code_mode, sigma_r[cnt_r], S_r[mu_r + 1 - cnt_r]);
                        gf_mult_res = gf_mult(code_mode, sigma_r[cnt_r], S_r[mu_r_add_1_minus_cnt[3:0]]);
                        d_mu_w      = gf_add(d_mu_r, gf_mult_res);
                    end
                    // Else: adding 0 (do nothing to d_mu_w), just increment cnt
                end
            end

            S_UPDATE: begin
                // Check termination condition
                if (mu_r == steps_limit - 1'b1) begin
                    state_w = S_DONE;
                end else begin
                    state_w = S_CALC_D;
                    mu_w    = mu_r + 1'b1;
                    cnt_w   = 0;
                end

                // if (d_mu_r == 0) begin 
                    // Discrepancy is 0, no update needed for sigma.
                    // L stays same. History (rho) stays same.
                // end else begin
                if (d_mu_r != 0) begin
                    // ------------------------------------------------------------
                    // Update Sigma
                    // sigma_new(x) = sigma(x) - d_mu * d_rho^-1 * x^(mu - rho) * sigma_rho(x)
                    // ------------------------------------------------------------
                    
                    // Calculate Shift Amount: x^(mu - rho)
                    if (rho_is_init_r) begin
                        // Special handling for initial state where effective index was -1
                        // shift = mu - (-1) = mu + 1
                        shift_amt = mu_r + 1'b1;
                        rho_is_init_w = 0;
                    end else begin
                        shift_amt = mu_r - rho_r;
                    end

                    // Calculate Scale: d_mu / d_rho
                    gf_scale = gf_mult(code_mode, d_mu_r, mult_inv_r);

                    // Update Coefficients
                    for (j=0; j<=MAX_DEG; j=j+1) begin
                        if (j >= shift_amt) begin
                            // gf_mult_res = gf_mult(code_mode, gf_scale, sigma_rho_r[j - shift_amt]);
                            // sigma_w[j]  = gf_add(sigma_r[j], gf_mult_res);
                            sigma_w[j] = gf_add(
                                sigma_r[j], 
                                gf_mult(code_mode, gf_scale, sigma_rho_r[j - shift_amt])
                            );
                        end
                    end
                    
                    // ------------------------------------------------------------
                    // Update L and History (Rho) if needed (since d_mu_r !=0)
                    // Condition: if (d_mu_r != 0) AND (mu_r - l_mu_r) has biggest valus
                    // ------------------------------------------------------------
                    if (L_update[3:0] > L_mu_r) begin
                        // Case: New candidate is larger -> Update L
                        L_mu_w = L_update[3:0];
                        // --------------------------------------------------------
                        // Update History (rho)
                        // This implies we found a row that provides the "largest value" condition
                        // effectively shifting the reference frame.
                        // --------------------------------------------------------
                        // Save current state as the new 'rho' only if it's become the new biggest  𝜌 − 𝑙𝜌
                        if ((mu_r - L_mu_r > rho_minus_L_rho[3:0]) || rho_is_init_r) begin
                            for (j=0; j<=MAX_DEG; j=j+1) begin
                                sigma_rho_w[j] = sigma_r[j];
                            end
                            d_rho_w       = d_mu_r;
                            rho_w         = mu_r;
                            rho_is_init_w = 1'b0;
                            L_rho_w       = L_mu_r; // Critical: Save current L as l_rho for future use
                        end
                    end 
                    else begin
                        // Case: l_mu is larger or equal -> Keep L, Keep History
                        L_mu_w = L_mu_r;
                    end
                end
            end

            S_DONE: begin
                done_w = 1'b1;
                if (!start) state_w = S_IDLE;
            end
        endcase
    end

    //=========================================================================
    // 6. Sequential Logic: FSM & Register Updates
    //=========================================================================
    always @(posedge clk) begin
        if (!rstn) begin
            state_r       <= S_IDLE;
            mu_r          <= 4'd0;
            L_mu_r        <= 4'd0;
            L_rho_r       <= 4'd0;
            rho_is_init_r <= 1'b1;
            rho_r         <= 4'd0;
            d_rho_r       <= 10'd1;
            d_mu_r        <= 10'd0;
            cnt_r         <= 4'd0;
            mult_inv_r    <= 10'd0;
            
            // Reset Sigma
            sigma_r[0]    <= 10'd1; 
            sigma_rho_r[0]<= 10'd1;
            for (i=1; i<=MAX_DEG; i=i+1) begin
                sigma_r[i]     <= 10'd0;
                sigma_rho_r[i] <= 10'd0;
            end
            
            for (i=1; i<=8; i=i+1) begin
                S_r[i] <= 10'd0;
            end
            done_r        <= 1'b0;
        end else begin
            state_r       <= state_w;
            mu_r          <= mu_w;
            L_mu_r        <= L_mu_w;
            L_rho_r       <= L_rho_w;
            rho_is_init_r <= rho_is_init_w;
            rho_r         <= rho_w;
            d_rho_r       <= d_rho_w;
            d_mu_r        <= d_mu_w;
            cnt_r         <= cnt_w;
            mult_inv_r    <= mult_inv;
            
            for (i=0; i<=MAX_DEG; i=i+1) begin
                sigma_r[i]     <= sigma_w[i];
                sigma_rho_r[i] <= sigma_rho_w[i];
            end
            for (i=1; i<=8; i=i+1) begin
                S_r[i] <= S_w[i];
            end
            done_r        <= done_w;
        end
    end


    //=========================================================================
    // 7. Low-level GF Multiplication Functions (Unchanged Logic)
    //=========================================================================
    function automatic[9:0] gf10_mult;
        input [9:0] a;
        input [9:0] b;
        reg m[1:9][1:9];
        // integer i; // Removed to avoid shadow warning, used generic i outside
        begin
            m[1][1]=a[0];
            m[1][2]=a[1];
            m[1][3]=a[2]^a[9];
            m[1][4]=a[3];
            m[1][5]=a[4];
            m[1][6]=a[5];
            m[1][7]=a[6];
            m[1][8]=a[7];
            m[1][9]=a[8];

            m[2][1]=a[9];
            m[2][2]=m[1][1];
            m[2][3]=m[1][2]^m[1][9];
            m[2][4]=m[1][3];
            m[2][5]=m[1][4];
            m[2][6]=m[1][5];
            m[2][7]=m[1][6];
            m[2][8]=m[1][7];
            m[2][9]=m[1][8];

            m[3][1]=m[1][9];
            m[3][2]=m[2][1];
            m[3][3]=m[2][2]^m[2][9];
            m[3][4]=m[2][3];
            m[3][5]=m[2][4];
            m[3][6]=m[2][5];
            m[3][7]=m[2][6];
            m[3][8]=m[2][7];
            m[3][9]=m[2][8];

            m[4][1]=m[2][9];
            m[4][2]=m[3][1];
            m[4][3]=m[3][2]^m[3][9];
            m[4][4]=m[3][3];
            m[4][5]=m[3][4];
            m[4][6]=m[3][5];
            m[4][7]=m[3][6];
            m[4][8]=m[3][7];
            m[4][9]=m[3][8];

            m[5][1]=m[3][9];
            m[5][2]=m[4][1];
            m[5][3]=m[4][2]^m[4][9];
            m[5][4]=m[4][3];
            m[5][5]=m[4][4];
            m[5][6]=m[4][5];
            m[5][7]=m[4][6];
            m[5][8]=m[4][7];
            m[5][9]=m[4][8];

            m[6][1]=m[4][9];
            m[6][2]=m[5][1];
            m[6][3]=m[5][2]^m[5][9];
            m[6][4]=m[5][3];
            m[6][5]=m[5][4];
            m[6][6]=m[5][5];
            m[6][7]=m[5][6];
            m[6][8]=m[5][7];
            m[6][9]=m[5][8];

            m[7][1]=m[5][9];
            m[7][2]=m[6][1];
            m[7][3]=m[6][2]^m[6][9];
            m[7][4]=m[6][3];
            m[7][5]=m[6][4];
            m[7][6]=m[6][5];
            m[7][7]=m[6][6];
            m[7][8]=m[6][7];
            m[7][9]=m[6][8];

            m[8][1]=m[6][9];
            m[8][2]=m[7][1];
            m[8][3]=m[7][2]^m[7][9];
            m[8][4]=m[7][3];
            m[8][5]=m[7][4];
            m[8][6]=m[7][5];
            m[8][7]=m[7][6];
            m[8][8]=m[7][7];
            m[8][9]=m[7][8];

            m[9][1]=m[7][9];
            m[9][2]=m[8][1];
            m[9][3]=m[8][2]^m[8][9];
            m[9][4]=m[8][3];
            m[9][5]=m[8][4];
            m[9][6]=m[8][5];
            m[9][7]=m[8][6];
            m[9][8]=m[8][7];
            m[9][9]=m[8][8];

            gf10_mult[0]=(a[0]&b[0])^(a[9]&b[1])^(m[1][9]&b[2])^(m[2][9]&b[3])^(m[3][9]&b[4])^(m[4][9]&b[5])^(m[5][9]&b[6])^(m[6][9]&b[7])^(m[7][9]&b[8])^(m[8][9]&b[9]);
            gf10_mult[1]=(a[1]&b[0])^(m[1][1]&b[1])^(m[2][1]&b[2])^(m[3][1]&b[3])^(m[4][1]&b[4])^(m[5][1]&b[5])^(m[6][1]&b[6])^(m[7][1]&b[7])^(m[8][1]&b[8])^(m[9][1]&b[9]);
            gf10_mult[2]=(a[2]&b[0])^(m[1][2]&b[1])^(m[2][2]&b[2])^(m[3][2]&b[3])^(m[4][2]&b[4])^(m[5][2]&b[5])^(m[6][2]&b[6])^(m[7][2]&b[7])^(m[8][2]&b[8])^(m[9][2]&b[9]);
            gf10_mult[3]=(a[3]&b[0])^(m[1][3]&b[1])^(m[2][3]&b[2])^(m[3][3]&b[3])^(m[4][3]&b[4])^(m[5][3]&b[5])^(m[6][3]&b[6])^(m[7][3]&b[7])^(m[8][3]&b[8])^(m[9][3]&b[9]);
            gf10_mult[4]=(a[4]&b[0])^(m[1][4]&b[1])^(m[2][4]&b[2])^(m[3][4]&b[3])^(m[4][4]&b[4])^(m[5][4]&b[5])^(m[6][4]&b[6])^(m[7][4]&b[7])^(m[8][4]&b[8])^(m[9][4]&b[9]);
            gf10_mult[5]=(a[5]&b[0])^(m[1][5]&b[1])^(m[2][5]&b[2])^(m[3][5]&b[3])^(m[4][5]&b[4])^(m[5][5]&b[5])^(m[6][5]&b[6])^(m[7][5]&b[7])^(m[8][5]&b[8])^(m[9][5]&b[9]);
            gf10_mult[6]=(a[6]&b[0])^(m[1][6]&b[1])^(m[2][6]&b[2])^(m[3][6]&b[3])^(m[4][6]&b[4])^(m[5][6]&b[5])^(m[6][6]&b[6])^(m[7][6]&b[7])^(m[8][6]&b[8])^(m[9][6]&b[9]);
            gf10_mult[7]=(a[7]&b[0])^(m[1][7]&b[1])^(m[2][7]&b[2])^(m[3][7]&b[3])^(m[4][7]&b[4])^(m[5][7]&b[5])^(m[6][7]&b[6])^(m[7][7]&b[7])^(m[8][7]&b[8])^(m[9][7]&b[9]);
            gf10_mult[8]=(a[8]&b[0])^(m[1][8]&b[1])^(m[2][8]&b[2])^(m[3][8]&b[3])^(m[4][8]&b[4])^(m[5][8]&b[5])^(m[6][8]&b[6])^(m[7][8]&b[7])^(m[8][8]&b[8])^(m[9][8]&b[9]);
            gf10_mult[9]=(a[9]&b[0])^(m[1][9]&b[1])^(m[2][9]&b[2])^(m[3][9]&b[3])^(m[4][9]&b[4])^(m[5][9]&b[5])^(m[6][9]&b[6])^(m[7][9]&b[7])^(m[8][9]&b[8])^(m[9][9]&b[9]);
        end
    endfunction

    function automatic[7:0] gf8_mult;
        input [7:0] a;
        input [7:0] b;
        reg m[1:7][1:7];
        // integer i;
        begin
            m[1][1]=a[0];
            m[1][2]=a[1]^a[7];
            m[1][3]=a[2]^a[7];
            m[1][4]=a[3]^a[7];
            m[1][5]=a[4];
            m[1][6]=a[5];
            m[1][7]=a[6];

            m[2][1]=a[7];
            m[2][2]=m[1][1]^m[1][7];
            m[2][3]=m[1][2]^m[1][7];
            m[2][4]=m[1][3]^m[1][7];
            m[2][5]=m[1][4];
            m[2][6]=m[1][5];
            m[2][7]=m[1][6];

            m[3][1]=m[1][7];
            m[3][2]=m[2][1]^m[2][7];
            m[3][3]=m[2][2]^m[2][7];
            m[3][4]=m[2][3]^m[2][7];
            m[3][5]=m[2][4];
            m[3][6]=m[2][5];
            m[3][7]=m[2][6];

            m[4][1]=m[2][7];
            m[4][2]=m[3][1]^m[3][7];
            m[4][3]=m[3][2]^m[3][7];
            m[4][4]=m[3][3]^m[3][7];
            m[4][5]=m[3][4];
            m[4][6]=m[3][5];
            m[4][7]=m[3][6];

            m[5][1]=m[3][7];
            m[5][2]=m[4][1]^m[4][7];
            m[5][3]=m[4][2]^m[4][7];
            m[5][4]=m[4][3]^m[4][7];
            m[5][5]=m[4][4];
            m[5][6]=m[4][5];
            m[5][7]=m[4][6];

            m[6][1]=m[4][7];
            m[6][2]=m[5][1]^m[5][7];
            m[6][3]=m[5][2]^m[5][7];
            m[6][4]=m[5][3]^m[5][7];
            m[6][5]=m[5][4];
            m[6][6]=m[5][5];
            m[6][7]=m[5][6];

            m[7][1]=m[5][7];
            m[7][2]=m[6][1]^m[6][7];
            m[7][3]=m[6][2]^m[6][7];
            m[7][4]=m[6][3]^m[6][7];
            m[7][5]=m[6][4];
            m[7][6]=m[6][5];
            m[7][7]=m[6][6];

            gf8_mult[0]=(a[0]&b[0])^(a[7]&b[1])^(m[1][7]&b[2])^(m[2][7]&b[3])^(m[3][7]&b[4])^(m[4][7]&b[5])^(m[5][7]&b[6])^(m[6][7]&b[7]);
            gf8_mult[1]=(a[1]&b[0])^(m[1][1]&b[1])^(m[2][1]&b[2])^(m[3][1]&b[3])^(m[4][1]&b[4])^(m[5][1]&b[5])^(m[6][1]&b[6])^(m[7][1]&b[7]);
            gf8_mult[2]=(a[2]&b[0])^(m[1][2]&b[1])^(m[2][2]&b[2])^(m[3][2]&b[3])^(m[4][2]&b[4])^(m[5][2]&b[5])^(m[6][2]&b[6])^(m[7][2]&b[7]);
            gf8_mult[3]=(a[3]&b[0])^(m[1][3]&b[1])^(m[2][3]&b[2])^(m[3][3]&b[3])^(m[4][3]&b[4])^(m[5][3]&b[5])^(m[6][3]&b[6])^(m[7][3]&b[7]);
            gf8_mult[4]=(a[4]&b[0])^(m[1][4]&b[1])^(m[2][4]&b[2])^(m[3][4]&b[3])^(m[4][4]&b[4])^(m[5][4]&b[5])^(m[6][4]&b[6])^(m[7][4]&b[7]);
            gf8_mult[5]=(a[5]&b[0])^(m[1][5]&b[1])^(m[2][5]&b[2])^(m[3][5]&b[3])^(m[4][5]&b[4])^(m[5][5]&b[5])^(m[6][5]&b[6])^(m[7][5]&b[7]);
            gf8_mult[6]=(a[6]&b[0])^(m[1][6]&b[1])^(m[2][6]&b[2])^(m[3][6]&b[3])^(m[4][6]&b[4])^(m[5][6]&b[5])^(m[6][6]&b[6])^(m[7][6]&b[7]);
            gf8_mult[7]=(a[7]&b[0])^(m[1][7]&b[1])^(m[2][7]&b[2])^(m[3][7]&b[3])^(m[4][7]&b[4])^(m[5][7]&b[5])^(m[6][7]&b[6])^(m[7][7]&b[7]);
        end
    endfunction
    
    function automatic[5:0] gf6_mult;
        input [5:0] a;
        input [5:0] b;
        reg m[1:5][1:5];
        begin
            m[1][1]=a[0]^a[5];
            m[1][2]=a[1];
            m[1][3]=a[2];
            m[1][4]=a[3];
            m[1][5]=a[4];

            m[2][1]=a[5]^m[1][5];
            m[2][2]=m[1][1];
            m[2][3]=m[1][2];
            m[2][4]=m[1][3];
            m[2][5]=m[1][4];

            m[3][1]=m[1][5]^m[2][5];
            m[3][2]=m[2][1];
            m[3][3]=m[2][2];
            m[3][4]=m[2][3];
            m[3][5]=m[2][4];

            m[4][1]=m[2][5]^m[3][5];
            m[4][2]=m[3][1];
            m[4][3]=m[3][2];
            m[4][4]=m[3][3];
            m[4][5]=m[3][4];

            m[5][1]=m[3][5]^m[4][5];
            m[5][2]=m[4][1];
            m[5][3]=m[4][2];
            m[5][4]=m[4][3];
            m[5][5]=m[4][4];

            gf6_mult[0]=(a[0]&b[0])^(a[5]&b[1])^(m[1][5]&b[2])^(m[2][5]&b[3])^(m[3][5]&b[4])^(m[4][5]&b[5]);
            gf6_mult[1]=(a[1]&b[0])^(m[1][1]&b[1])^(m[2][1]&b[2])^(m[3][1]&b[3])^(m[4][1]&b[4])^(m[5][1]&b[5]);
            gf6_mult[2]=(a[2]&b[0])^(m[1][2]&b[1])^(m[2][2]&b[2])^(m[3][2]&b[3])^(m[4][2]&b[4])^(m[5][2]&b[5]);
            gf6_mult[3]=(a[3]&b[0])^(m[1][3]&b[1])^(m[2][3]&b[2])^(m[3][3]&b[3])^(m[4][3]&b[4])^(m[5][3]&b[5]);
            gf6_mult[4]=(a[4]&b[0])^(m[1][4]&b[1])^(m[2][4]&b[2])^(m[3][4]&b[3])^(m[4][4]&b[4])^(m[5][4]&b[5]);
            gf6_mult[5]=(a[5]&b[0])^(m[1][5]&b[1])^(m[2][5]&b[2])^(m[3][5]&b[3])^(m[4][5]&b[4])^(m[5][5]&b[5]);
        end
    endfunction

    function automatic[9:0] gf_mult;
        input [1:0] mode;
        input [9:0] a; // polynomial
        input [9:0] b; // polynomial

        reg [5:0] out6;
        reg [7:0] out8;
        reg [9:0] out10;
        begin
            out6 = gf6_mult (a[5:0], b[5:0]);
            out8 = gf8_mult (a[7:0], b[7:0]);
            out10 = gf10_mult (a[9:0], b[9:0]);
            gf_mult = (mode == 3)? out10 :(mode == 2)? {2'b0, out8} :{4'b0, out6};
        end
    endfunction
endmodule