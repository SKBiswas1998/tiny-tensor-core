// =============================================================================
// Tensor Core Controller
// =============================================================================
//
// Orchestrates the systolic array operation:
//   1. IDLE: Wait for start signal
//   2. LOAD_WEIGHTS: Load 4?4 weight matrix into PE registers (4 cycles)
//   3. COMPUTE: Stream activations through array (7 cycles for wavefront)
//   4. DRAIN: Collect results from bottom row (4 cycles)
//   5. DONE: Signal completion
//
// Memory Interface:
//   - Weight memory: 4?4 = 16 bytes (stored row-major)
//   - Activation memory: 4?4 = 16 bytes (stored row-major)
//   - Result memory: 4?4 = 64 bytes (32-bit per element)
//
// =============================================================================

module tensor_controller #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 32,
    parameter ARRAY_SIZE = 4
)(
    input  logic                    clk,
    input  logic                    rst_n,
    
    // Control interface
    input  logic                    start,
    output logic                    busy,
    output logic                    done,
    
    // Weight memory interface
    output logic [1:0]              weight_row_addr,
    output logic                    weight_rd_en,
    input  logic [DATA_WIDTH-1:0]   weight_row_data [ARRAY_SIZE],
    
    // Activation memory interface  
    output logic [1:0]              act_row_addr,
    output logic                    act_rd_en,
    input  logic [DATA_WIDTH-1:0]   act_row_data [ARRAY_SIZE],
    
    // Result memory interface
    output logic [1:0]              result_row_addr,
    output logic                    result_wr_en,
    output logic [ACC_WIDTH-1:0]    result_row_data [ARRAY_SIZE]
);

    // =========================================================================
    // State Machine
    // =========================================================================
    
    typedef enum logic [2:0] {
        S_IDLE        = 3'd0,
        S_LOAD_WEIGHT = 3'd1,
        S_COMPUTE     = 3'd2,
        S_DRAIN       = 3'd3,
        S_DONE        = 3'd4
    } state_t;
    
    state_t state, next_state;
    
    // =========================================================================
    // Counters
    // =========================================================================
    
    logic [3:0] cycle_cnt;
    logic [1:0] row_cnt;
    
    // =========================================================================
    // Systolic Array Signals
    // =========================================================================
    
    logic                   sa_enable;
    logic                   sa_clear_acc;
    logic                   sa_weight_load;
    logic [DATA_WIDTH-1:0]  sa_weight_in [ARRAY_SIZE];
    logic [DATA_WIDTH-1:0]  sa_act_in [ARRAY_SIZE];
    logic [ACC_WIDTH-1:0]   sa_result_out [ARRAY_SIZE];
    logic [ACC_WIDTH-1:0]   sa_psum_in [ARRAY_SIZE];
    
    // Zero psum inputs
    genvar gi;
    generate
        for (gi = 0; gi < ARRAY_SIZE; gi++) begin : gen_zero_psum
            assign sa_psum_in[gi] = '0;
        end
    endgenerate
    
    // =========================================================================
    // Activation Skew Registers
    // =========================================================================
    // 
    // For proper systolic operation, activations must be skewed:
    //   Row 0: No delay
    //   Row 1: 1 cycle delay
    //   Row 2: 2 cycle delay
    //   Row 3: 3 cycle delay
    //
    // This creates the diagonal wavefront pattern.
    //
    
    logic [DATA_WIDTH-1:0] skew_reg [ARRAY_SIZE][ARRAY_SIZE];
    
    integer sr, sc;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (sr = 0; sr < ARRAY_SIZE; sr++) begin
                for (sc = 0; sc < ARRAY_SIZE; sc++) begin
                    skew_reg[sr][sc] <= '0;
                end
            end
        end else if (state == S_COMPUTE) begin
            // Shift in new data and shift existing data
            for (sr = 0; sr < ARRAY_SIZE; sr++) begin
                // Column 0 gets new data from memory (or zero if past input phase)
                skew_reg[sr][0] <= (cycle_cnt < ARRAY_SIZE) ? act_row_data[sr] : '0;
                // Other columns shift from previous column
                for (sc = 1; sc < ARRAY_SIZE; sc++) begin
                    skew_reg[sr][sc] <= skew_reg[sr][sc-1];
                end
            end
        end else begin
            // Clear skew registers
            for (sr = 0; sr < ARRAY_SIZE; sr++) begin
                for (sc = 0; sc < ARRAY_SIZE; sc++) begin
                    skew_reg[sr][sc] <= '0;
                end
            end
        end
    end
    
    // Select skewed activation for each row (row N uses column N of skew_reg)
    generate
        for (gi = 0; gi < ARRAY_SIZE; gi++) begin : gen_skew_select
            assign sa_act_in[gi] = skew_reg[gi][gi];
        end
    endgenerate
    
    // =========================================================================
    // Systolic Array Instance
    // =========================================================================
    
    systolic_array_4x4 #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .ARRAY_SIZE(ARRAY_SIZE)
    ) u_systolic_array (
        .clk(clk),
        .rst_n(rst_n),
        .enable(sa_enable),
        .clear_acc(sa_clear_acc),
        .weight_load(sa_weight_load),
        .weight_in(sa_weight_in),
        .act_in(sa_act_in),
        .result_out(sa_result_out),
        .psum_in(sa_psum_in)
    );
    
    // =========================================================================
    // State Machine - Sequential
    // =========================================================================
    
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            cycle_cnt <= '0;
            row_cnt <= '0;
        end else begin
            state <= next_state;
            
            case (state)
                S_IDLE: begin
                    cycle_cnt <= '0;
                    row_cnt <= '0;
                end
                
                S_LOAD_WEIGHT: begin
                    row_cnt <= row_cnt + 1;
                end
                
                S_COMPUTE: begin
                    cycle_cnt <= cycle_cnt + 1;
                end
                
                S_DRAIN: begin
                    row_cnt <= row_cnt + 1;
                end
                
                S_DONE: begin
                    cycle_cnt <= '0;
                    row_cnt <= '0;
                end
            endcase
        end
    end
    
    // =========================================================================
    // State Machine - Combinational (Next State Logic)
    // =========================================================================
    
    always_comb begin
        next_state = state;
        
        case (state)
            S_IDLE: begin
                if (start)
                    next_state = S_LOAD_WEIGHT;
            end
            
            S_LOAD_WEIGHT: begin
                // Load 4 rows of weights
                if (row_cnt == 2'd3)
                    next_state = S_COMPUTE;
            end
            
            S_COMPUTE: begin
                // Compute for ARRAY_SIZE + 2*(ARRAY_SIZE-1) = 10 cycles
                // This allows full wavefront propagation
                if (cycle_cnt == 4'd9)
                    next_state = S_DRAIN;
            end
            
            S_DRAIN: begin
                // Drain 4 rows of results
                if (row_cnt == 2'd3)
                    next_state = S_DONE;
            end
            
            S_DONE: begin
                next_state = S_IDLE;
            end
            
            default: next_state = S_IDLE;
        endcase
    end
    
    // =========================================================================
    // Output Logic
    // =========================================================================
    
    // Status signals
    assign busy = (state != S_IDLE) && (state != S_DONE);
    assign done = (state == S_DONE);
    
    // Weight memory interface
    assign weight_row_addr = row_cnt;
    assign weight_rd_en = (state == S_LOAD_WEIGHT);
    assign sa_weight_in = weight_row_data;
    
    // Activation memory interface
    assign act_row_addr = cycle_cnt[1:0];
    assign act_rd_en = (state == S_COMPUTE) && (cycle_cnt < ARRAY_SIZE);
    
    // Result memory interface
    assign result_row_addr = row_cnt;
    assign result_wr_en = (state == S_DRAIN);
    assign result_row_data = sa_result_out;
    
    // Systolic array control
    assign sa_enable = (state == S_LOAD_WEIGHT) || (state == S_COMPUTE);
    assign sa_clear_acc = (state == S_LOAD_WEIGHT) && (row_cnt == 0);
    assign sa_weight_load = (state == S_LOAD_WEIGHT);

endmodule
