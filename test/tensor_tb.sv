`timescale 1ns/1ns

// =============================================================================
// Tensor Core Testbench
// =============================================================================
// Tests 4?4 matrix multiplication: C = A ? B
// 
// Test matrices:
//   A = | 1  2  3  4 |    B = | 1  2  3  4 |
//       | 5  6  7  8 |        | 5  6  7  8 |
//       | 9 10 11 12 |        | 9 10 11 12 |
//       |13 14 15 16 |        |13 14 15 16 |
//
// Expected C = A ? B:
//       | 90 100 110 120 |
//       |202 228 254 280 |
//       |314 356 398 440 |
//       |426 484 542 600 |
//
// =============================================================================

module tensor_tb;

    // =========================================================================
    // Parameters
    // =========================================================================
    
    parameter DATA_WIDTH = 8;
    parameter ACC_WIDTH = 32;
    parameter ARRAY_SIZE = 4;
    parameter CLK_PERIOD = 10;
    
    // =========================================================================
    // Signals
    // =========================================================================
    
    logic clk;
    logic rst_n;
    logic start;
    logic busy;
    logic done;
    
    // Memory interface signals
    logic [1:0] weight_row_addr;
    logic weight_rd_en;
    logic [DATA_WIDTH-1:0] weight_row_data [ARRAY_SIZE];
    
    logic [1:0] act_row_addr;
    logic act_rd_en;
    logic [DATA_WIDTH-1:0] act_row_data [ARRAY_SIZE];
    
    logic [1:0] result_row_addr;
    logic result_wr_en;
    logic [ACC_WIDTH-1:0] result_row_data [ARRAY_SIZE];
    
    // =========================================================================
    // Memory Arrays
    // =========================================================================
    
    // Weight matrix B (stored row-major, but we transpose when loading)
    logic [DATA_WIDTH-1:0] weight_mem [ARRAY_SIZE][ARRAY_SIZE];
    
    // Activation matrix A
    logic [DATA_WIDTH-1:0] act_mem [ARRAY_SIZE][ARRAY_SIZE];
    
    // Result matrix C
    logic [ACC_WIDTH-1:0] result_mem [ARRAY_SIZE][ARRAY_SIZE];
    
    // Expected results
    logic [ACC_WIDTH-1:0] expected [ARRAY_SIZE][ARRAY_SIZE];
    
    // =========================================================================
    // DUT Instantiation
    // =========================================================================
    
    tensor_controller #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .ARRAY_SIZE(ARRAY_SIZE)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .busy(busy),
        .done(done),
        .weight_row_addr(weight_row_addr),
        .weight_rd_en(weight_rd_en),
        .weight_row_data(weight_row_data),
        .act_row_addr(act_row_addr),
        .act_rd_en(act_rd_en),
        .act_row_data(act_row_data),
        .result_row_addr(result_row_addr),
        .result_wr_en(result_wr_en),
        .result_row_data(result_row_data)
    );
    
    // =========================================================================
    // Clock Generation
    // =========================================================================
    
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;
    
    // =========================================================================
    // Memory Read Logic
    // =========================================================================
    
    // Weight memory read (transpose on read for proper systolic flow)
    always_comb begin
        for (int i = 0; i < ARRAY_SIZE; i++) begin
            // Transpose: column becomes row
            weight_row_data[i] = weight_mem[weight_row_addr][i];
        end
    end
    
    // Activation memory read
    always_comb begin
        for (int i = 0; i < ARRAY_SIZE; i++) begin
            act_row_data[i] = act_mem[act_row_addr][i];
        end
    end
    
    // =========================================================================
    // Memory Write Logic (Results)
    // =========================================================================
    
    always_ff @(posedge clk) begin
        if (result_wr_en) begin
            for (int i = 0; i < ARRAY_SIZE; i++) begin
                result_mem[result_row_addr][i] <= result_row_data[i];
            end
            $display("[RESULT] Row %0d: [%0d, %0d, %0d, %0d]", 
                result_row_addr,
                result_row_data[0], result_row_data[1],
                result_row_data[2], result_row_data[3]);
        end
    end
    
    // =========================================================================
    // Test Sequence
    // =========================================================================
    
    integer i, j, k;
    integer errors;
    integer cycle_count;
    
    initial begin
        // =====================================================================
        // Banner
        // =====================================================================
        
        $display("");
        $display("?????????????????????????????????????????????????????????????");
        $display("?       TINY TENSOR CORE - 4?4 Matrix Multiply Test         ?");
        $display("?????????????????????????????????????????????????????????????");
        $display("?  Architecture: 4?4 Weight-Stationary Systolic Array       ?");
        $display("?  Data Width:   INT8 (8-bit signed)                        ?");
        $display("?  Accumulator:  32-bit signed                              ?");
        $display("?  Operation:    C[4?4] = A[4?4] ? B[4?4]                   ?");
        $display("?????????????????????????????????????????????????????????????");
        $display("");
        
        // =====================================================================
        // Initialize Matrices
        // =====================================================================
        
        // Matrix A (activations): standard 1-16 pattern
        for (i = 0; i < ARRAY_SIZE; i++) begin
            for (j = 0; j < ARRAY_SIZE; j++) begin
                act_mem[i][j] = i * ARRAY_SIZE + j + 1;
            end
        end
        
        // Matrix B (weights): same pattern for easy verification  
        for (i = 0; i < ARRAY_SIZE; i++) begin
            for (j = 0; j < ARRAY_SIZE; j++) begin
                weight_mem[i][j] = i * ARRAY_SIZE + j + 1;
            end
        end
        
        // Calculate expected results: C = A ? B
        for (i = 0; i < ARRAY_SIZE; i++) begin
            for (j = 0; j < ARRAY_SIZE; j++) begin
                expected[i][j] = 0;
                for (k = 0; k < ARRAY_SIZE; k++) begin
                    expected[i][j] = expected[i][j] + 
                        $signed({{24{act_mem[i][k][7]}}, act_mem[i][k]}) * 
                        $signed({{24{weight_mem[k][j][7]}}, weight_mem[k][j]});
                end
            end
        end
        
        // Initialize result memory
        for (i = 0; i < ARRAY_SIZE; i++) begin
            for (j = 0; j < ARRAY_SIZE; j++) begin
                result_mem[i][j] = 0;
            end
        end
        
        // =====================================================================
        // Display Input Matrices
        // =====================================================================
        
        $display("Input Matrix A (Activations):");
        $display("  ?                 ?");
        for (i = 0; i < ARRAY_SIZE; i++) begin
            $display("  ? %3d %3d %3d %3d ?", 
                act_mem[i][0], act_mem[i][1], act_mem[i][2], act_mem[i][3]);
        end
        $display("  ?                 ?");
        $display("");
        
        $display("Input Matrix B (Weights):");
        $display("  ?                 ?");
        for (i = 0; i < ARRAY_SIZE; i++) begin
            $display("  ? %3d %3d %3d %3d ?", 
                weight_mem[i][0], weight_mem[i][1], weight_mem[i][2], weight_mem[i][3]);
        end
        $display("  ?                 ?");
        $display("");
        
        $display("Expected Result C = A ? B:");
        $display("  ?                     ?");
        for (i = 0; i < ARRAY_SIZE; i++) begin
            $display("  ? %4d %4d %4d %4d ?", 
                expected[i][0], expected[i][1], expected[i][2], expected[i][3]);
        end
        $display("  ?                     ?");
        $display("");
        
        // =====================================================================
        // Reset Sequence
        // =====================================================================
        
        $display("?????????????????????????????????????????????????????????????");
        $display("Starting Simulation...");
        $display("?????????????????????????????????????????????????????????????");
        $display("");
        
        rst_n = 0;
        start = 0;
        #(CLK_PERIOD * 5);
        
        rst_n = 1;
        #(CLK_PERIOD * 2);
        
        // =====================================================================
        // Start Computation
        // =====================================================================
        
        $display("[CTRL] Asserting START signal");
        cycle_count = 0;
        start = 1;
        #(CLK_PERIOD);
        start = 0;
        
        // Wait for completion
        while (!done) begin
            #(CLK_PERIOD);
            cycle_count = cycle_count + 1;
            
            if (cycle_count > 50) begin
                $display("");
                $display("ERROR: Timeout after %0d cycles!", cycle_count);
                $finish;
            end
        end
        
        #(CLK_PERIOD * 2);
        
        // =====================================================================
        // Verify Results
        // =====================================================================
        
        $display("");
        $display("?????????????????????????????????????????????????????????????");
        $display("Computation Complete! Total cycles: %0d", cycle_count);
        $display("?????????????????????????????????????????????????????????????");
        $display("");
        
        $display("Result Matrix C:");
        $display("  ?                     ?");
        for (i = 0; i < ARRAY_SIZE; i++) begin
            $display("  ? %4d %4d %4d %4d ?", 
                result_mem[i][0], result_mem[i][1], result_mem[i][2], result_mem[i][3]);
        end
        $display("  ?                     ?");
        $display("");
        
        // Check each element
        errors = 0;
        $display("Verification:");
        for (i = 0; i < ARRAY_SIZE; i++) begin
            for (j = 0; j < ARRAY_SIZE; j++) begin
                if (result_mem[i][j] === expected[i][j]) begin
                    $display("  C[%0d][%0d] = %4d ?", i, j, result_mem[i][j]);
                end else begin
                    $display("  C[%0d][%0d] = %4d ? (expected %4d)", 
                        i, j, result_mem[i][j], expected[i][j]);
                    errors = errors + 1;
                end
            end
        end
        
        // =====================================================================
        // Summary
        // =====================================================================
        
        $display("");
        $display("?????????????????????????????????????????????????????????????");
        if (errors == 0) begin
            $display("  ? ALL 16 TESTS PASSED!");
            $display("  Tensor Core is working correctly.");
            $display("  Performance: %0d cycles for 4?4 matmul", cycle_count);
            $display("  Throughput:  %0d MACs total", ARRAY_SIZE * ARRAY_SIZE * ARRAY_SIZE);
        end else begin
            $display("  ? %0d ERRORS FOUND", errors);
        end
        $display("?????????????????????????????????????????????????????????????");
        $display("");
        
        $finish;
    end

endmodule
