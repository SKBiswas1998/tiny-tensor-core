`timescale 1ns/1ns
module professional_tb;
    reg clk, rst_n, enable, clear_acc, weight_load;
    reg signed [7:0] weight_col0, weight_col1, weight_col2, weight_col3;
    reg signed [7:0] act_row0, act_row1, act_row2, act_row3;
    wire signed [31:0] result_col0, result_col1, result_col2, result_col3;
    systolic_array_4x4 dut (.clk(clk), .rst_n(rst_n), .enable(enable), .clear_acc(clear_acc),
        .weight_load(weight_load), .weight_col0(weight_col0), .weight_col1(weight_col1),
        .weight_col2(weight_col2), .weight_col3(weight_col3), .act_row0(act_row0), 
        .act_row1(act_row1), .act_row2(act_row2), .act_row3(act_row3),
        .result_col0(result_col0), .result_col1(result_col1), .result_col2(result_col2), .result_col3(result_col3));
    initial clk = 0; always #5 clk = ~clk;
    reg signed [7:0] A [0:3][0:3]; reg signed [7:0] B [0:3][0:3];
    reg signed [31:0] C_hw [0:3][0:3]; reg signed [31:0] C_ref [0:3][0:3];
    reg signed [7:0] bounds [0:4];
    integer total_tests, passed, failed, i, j, k, row, test_num, seed;
    integer bi, bj, boundary_pass, random_pass;
    reg test_failed;
    task compute_ref; begin
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin
            C_ref[i][j] = 0; for (k = 0; k < 4; k = k + 1) C_ref[i][j] = C_ref[i][j] + A[i][k] * B[k][j];
        end
    end endtask
    task run_matmul; begin
        for (row = 0; row < 4; row = row + 1) begin
            rst_n = 0; #20; rst_n = 1; #10; enable = 1; clear_acc = 1; weight_load = 1;
            weight_col0 = B[3][0]; weight_col1 = B[3][1]; weight_col2 = B[3][2]; weight_col3 = B[3][3]; #10; clear_acc = 0;
            weight_col0 = B[2][0]; weight_col1 = B[2][1]; weight_col2 = B[2][2]; weight_col3 = B[2][3]; #10;
            weight_col0 = B[1][0]; weight_col1 = B[1][1]; weight_col2 = B[1][2]; weight_col3 = B[1][3]; #10;
            weight_col0 = B[0][0]; weight_col1 = B[0][1]; weight_col2 = B[0][2]; weight_col3 = B[0][3]; #10;
            weight_load = 0; weight_col0 = 0; weight_col1 = 0; weight_col2 = 0; weight_col3 = 0;
            act_row0 = A[row][0]; act_row1 = 0; act_row2 = 0; act_row3 = 0; #10;
            act_row0 = 0; act_row1 = A[row][1]; act_row2 = 0; act_row3 = 0; #10;
            act_row0 = 0; act_row1 = 0; act_row2 = A[row][2]; act_row3 = 0; #10;
            act_row0 = 0; act_row1 = 0; act_row2 = 0; act_row3 = A[row][3]; #10;
            act_row0 = 0; act_row1 = 0; act_row2 = 0; act_row3 = 0;
            #10; C_hw[row][0] = result_col0; #10; C_hw[row][1] = result_col1;
            #10; C_hw[row][2] = result_col2; #10; C_hw[row][3] = result_col3;
        end
    end endtask
    task check_results; begin test_failed = 0;
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1)
            if (C_hw[i][j] !== C_ref[i][j]) begin test_failed = 1; failed = failed + 1; end
            else passed = passed + 1;
    end endtask
    initial begin
        $display(""); $display("================================================================");
        $display("  PROFESSIONAL VERIFICATION TESTBENCH"); $display("================================================================"); $display("");
        total_tests = 0; passed = 0; failed = 0;
        rst_n = 0; enable = 0; clear_acc = 0; weight_load = 0;
        weight_col0 = 0; weight_col1 = 0; weight_col2 = 0; weight_col3 = 0;
        act_row0 = 0; act_row1 = 0; act_row2 = 0; act_row3 = 0;
        $display("=== TESTBENCH SELF-VALIDATION ===");
        if (-128 * -128 !== 16384) begin $display("FATAL"); $finish; end $display("  [PASS] -128 * -128 = 16384");
        if (127 * -128 !== -16256) begin $display("FATAL"); $finish; end $display("  [PASS] 127 * -128 = -16256");
        if (-128 * -1 !== 128) begin $display("FATAL"); $finish; end $display("  [PASS] -128 * -1 = 128"); $display("");
        $display("=== MUTATION-RESISTANT PATTERNS ===");
        $display("Pattern 1: All 7s");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = 7; B[i][j] = 7; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS] each=196");
        $display("Pattern 2: Alternating signs");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin
            A[i][j] = ((i + j) % 2 == 0) ? 1 : -1; B[i][j] = ((i + j) % 2 == 0) ? 1 : -1; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS]");
        $display("Pattern 3: Single element");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin
            A[i][j] = (i == 1 && j == 2) ? 100 : 0; B[i][j] = (i == 2 && j == 1) ? 50 : 0; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS]");
        $display("Pattern 4: Powers of 2");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = 1 << i; B[i][j] = 1 << j; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS]");
        $display("Pattern 5: Identity");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin
            A[i][j] = (j == i) ? 1 : 0; B[i][j] = i * 4 + j + 1; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS]");
        $display("Pattern 6: -128 x -128");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = -128; B[i][j] = -128; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS] each=65536");
        $display("Pattern 7: 127 x -128");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = 127; B[i][j] = -128; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS] each=-65024");
        $display("Pattern 8: -128 x -1 DANGEROUS");
        for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = -128; B[i][j] = -1; end
        compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
        if (test_failed) $display("  [FAIL]"); else $display("  [PASS] each=512"); $display("");
        $display("=== BOUNDARY EXHAUSTIVE (25 combinations) ===");
        bounds[0] = -128; bounds[1] = -1; bounds[2] = 0; bounds[3] = 1; bounds[4] = 127;
        boundary_pass = 0;
        for (bi = 0; bi < 5; bi = bi + 1) for (bj = 0; bj < 5; bj = bj + 1) begin
            for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin A[i][j] = bounds[bi]; B[i][j] = bounds[bj]; end
            compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
            if (!test_failed) boundary_pass = boundary_pass + 1;
        end
        $display("  Boundary: %0d/25 passed", boundary_pass); $display("");
        $display("=== RANDOM STRESS (1000 matrices) ===");
        random_pass = 0;
        for (test_num = 0; test_num < 1000; test_num = test_num + 1) begin
            seed = test_num * 7919 + 12345;
            for (i = 0; i < 4; i = i + 1) for (j = 0; j < 4; j = j + 1) begin
                seed = (seed * 1103515245 + 12345) & 32'h7FFFFFFF; A[i][j] = seed[22:15];
                seed = (seed * 1103515245 + 12345) & 32'h7FFFFFFF; B[i][j] = seed[22:15];
            end
            compute_ref(); run_matmul(); check_results(); total_tests = total_tests + 1;
            if (!test_failed) random_pass = random_pass + 1;
            if ((test_num + 1) % 250 == 0) $display("  Progress: %0d/1000 passed: %0d", test_num + 1, random_pass);
        end
        $display("  Random: %0d/1000 passed", random_pass); $display("");
        $display("================================================================");
        $display("  Tests: %0d | Passed: %0d | Failed: %0d", total_tests, passed, failed);
        if (failed == 0) begin $display("  *** ALL TESTS PASSED ***"); end
        else begin $display("  *** FAILED ***"); end
        $display("================================================================"); $display(""); $finish;
    end
endmodule
