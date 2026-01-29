// =============================================================================
// Processing Element (PE) for Systolic Array
// =============================================================================
// 
// Performs multiply-accumulate: psum_out = psum_in + (weight ? activation)
//
// Dataflow (Weight-Stationary):
//   - Weights: Loaded once, held in register during computation
//   - Activations: Flow left ? right (1 cycle delay per PE)
//   - Partial Sums: Flow top ? bottom (accumulated at each PE)
//
// Timing:
//   - 1 cycle latency for each operation
//   - Pipeline: multiply and accumulate in same cycle
//
// =============================================================================

module processing_element #(
    parameter DATA_WIDTH = 8,       // Input data width (INT8)
    parameter ACC_WIDTH  = 32       // Accumulator width
)(
    input  logic                    clk,
    input  logic                    rst_n,
    input  logic                    enable,         // Global enable
    input  logic                    clear_acc,      // Clear accumulator
    
    // Weight interface (from top neighbor)
    input  logic [DATA_WIDTH-1:0]   weight_in,
    input  logic                    weight_load,    // Load weight into register
    output logic [DATA_WIDTH-1:0]   weight_out,     // To bottom neighbor
    
    // Activation interface (from left neighbor)
    input  logic [DATA_WIDTH-1:0]   act_in,
    output logic [DATA_WIDTH-1:0]   act_out,        // To right neighbor
    
    // Partial sum interface
    input  logic [ACC_WIDTH-1:0]    psum_in,        // From top neighbor
    output logic [ACC_WIDTH-1:0]    psum_out        // To bottom neighbor
);

    // =========================================================================
    // Internal Registers
    // =========================================================================
    
    logic [DATA_WIDTH-1:0]  weight_reg;     // Stationary weight
    logic [DATA_WIDTH-1:0]  act_reg;        // Activation passing through
    logic [ACC_WIDTH-1:0]   acc_reg;        // Accumulated result
    
    // =========================================================================
    // Multiplication (signed 8-bit ? 8-bit = 16-bit)
    // =========================================================================
    
    logic signed [2*DATA_WIDTH-1:0] product;
    
    // Signed multiplication
    assign product = $signed(weight_reg) * $signed(act_reg);
    
    // Sign-extended product for accumulation
    wire signed [ACC_WIDTH-1:0] product_extended = 
        {{(ACC_WIDTH-2*DATA_WIDTH){product[2*DATA_WIDTH-1]}}, product};
    
    // =========================================================================
    // Sequential Logic
    // =========================================================================
    
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            weight_reg <= '0;
            act_reg    <= '0;
            acc_reg    <= '0;
        end else if (enable) begin
            // Weight: load new value or hold
            if (weight_load)
                weight_reg <= weight_in;
            
            // Activation: pass to right neighbor (1 cycle delay)
            act_reg <= act_in;
            
            // Accumulator: clear or accumulate
            if (clear_acc)
                acc_reg <= '0;
            else
                acc_reg <= psum_in + product_extended;
        end
    end
    
    // =========================================================================
    // Output Assignments
    // =========================================================================
    
    assign weight_out = weight_reg;
    assign act_out    = act_reg;
    assign psum_out   = acc_reg;

endmodule
