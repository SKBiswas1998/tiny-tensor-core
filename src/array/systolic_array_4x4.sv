// =============================================================================
// 4x4 Weight-Stationary Systolic Array
// =============================================================================
//
// Computes: C[4?4] = A[4?4] ? B[4?4]
// 
// Architecture:
//   - 16 Processing Elements arranged in 4?4 grid
//   - Weight-stationary dataflow
//   - Weights (matrix B): preloaded column-by-column into PE registers
//   - Activations (matrix A): streamed row-by-row from left, skewed
//   - Results (matrix C): collected from bottom row
//
// Timing (for 4?4 multiply):
//   - Weight load: 4 cycles
//   - Compute: 7 cycles (4 + 2?(4-1) for wavefront)
//   - Drain: 4 cycles
//   - Total: ~15 cycles
//
// Performance:
//   - 16 MACs per cycle during steady state
//   - Peak: 16 INT8 ops/cycle
//
// =============================================================================

module systolic_array_4x4 #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 32,
    parameter ARRAY_SIZE = 4
)(
    input  logic                    clk,
    input  logic                    rst_n,
    input  logic                    enable,
    input  logic                    clear_acc,
    
    // Weight loading interface (from top)
    input  logic                    weight_load,
    input  logic [DATA_WIDTH-1:0]   weight_in [ARRAY_SIZE],
    
    // Activation input interface (from left, should be skewed)
    input  logic [DATA_WIDTH-1:0]   act_in [ARRAY_SIZE],
    
    // Result output interface (from bottom)
    output logic [ACC_WIDTH-1:0]    result_out [ARRAY_SIZE],
    
    // Optional: partial sum input for chaining (normally 0)
    input  logic [ACC_WIDTH-1:0]    psum_in [ARRAY_SIZE]
);

    // =========================================================================
    // Internal Interconnect Wires
    // =========================================================================
    
    // Weights flow vertically (top ? bottom)
    logic [DATA_WIDTH-1:0] weight_wire [ARRAY_SIZE+1][ARRAY_SIZE];
    
    // Activations flow horizontally (left ? right)  
    logic [DATA_WIDTH-1:0] act_wire [ARRAY_SIZE][ARRAY_SIZE+1];
    
    // Partial sums flow vertically (top ? bottom)
    logic [ACC_WIDTH-1:0] psum_wire [ARRAY_SIZE+1][ARRAY_SIZE];
    
    // =========================================================================
    // Input Connections
    // =========================================================================
    
    genvar i;
    generate
        // Connect weight inputs to top row
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_weight_input
            assign weight_wire[0][i] = weight_in[i];
        end
        
        // Connect activation inputs to left column
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_act_input
            assign act_wire[i][0] = act_in[i];
        end
        
        // Connect partial sum inputs to top row (usually zeros)
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_psum_input
            assign psum_wire[0][i] = psum_in[i];
        end
    endgenerate
    
    // =========================================================================
    // PE Array Instantiation (4?4 = 16 PEs)
    // =========================================================================
    
    genvar row, col;
    generate
        for (row = 0; row < ARRAY_SIZE; row++) begin : gen_row
            for (col = 0; col < ARRAY_SIZE; col++) begin : gen_col
                
                processing_element #(
                    .DATA_WIDTH(DATA_WIDTH),
                    .ACC_WIDTH(ACC_WIDTH)
                ) pe_inst (
                    .clk(clk),
                    .rst_n(rst_n),
                    .enable(enable),
                    .clear_acc(clear_acc),
                    
                    // Weight connections (vertical)
                    .weight_in(weight_wire[row][col]),
                    .weight_load(weight_load),
                    .weight_out(weight_wire[row+1][col]),
                    
                    // Activation connections (horizontal)
                    .act_in(act_wire[row][col]),
                    .act_out(act_wire[row][col+1]),
                    
                    // Partial sum connections (vertical)
                    .psum_in(psum_wire[row][col]),
                    .psum_out(psum_wire[row+1][col])
                );
                
            end
        end
    endgenerate
    
    // =========================================================================
    // Output Connections (from bottom row)
    // =========================================================================
    
    generate
        for (i = 0; i < ARRAY_SIZE; i++) begin : gen_result_output
            assign result_out[i] = psum_wire[ARRAY_SIZE][i];
        end
    endgenerate

endmodule
