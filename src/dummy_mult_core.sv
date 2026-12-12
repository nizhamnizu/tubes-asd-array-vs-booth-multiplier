module dummy_mult_core (
    input  logic               clk,
    input  logic               rst_n,
    input  logic               start,
    input  logic signed [7:0]  a_in,
    input  logic signed [7:0]  b_in,
    output logic signed [15:0] product_out,
    output logic               done,
    output logic        [3:0]  cycle_cnt
);

    typedef enum logic [1:0] {
        IDLE = 2'b00,
        LOAD = 2'b01,
        CALC = 2'b10,
        DONE = 2'b11
    } state_t;

    state_t state, next_state;
    logic signed [7:0] a_reg, b_reg;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= IDLE;
            a_reg       <= 8'sd0;
            b_reg       <= 8'sd0;
            product_out <= 16'sd0;
            cycle_cnt   <= 4'd0;
        end else begin
            state <= next_state;
            case (state)
                IDLE: cycle_cnt <= 4'd0;
                LOAD: begin
                    a_reg     <= a_in;
                    b_reg     <= b_in;
                    cycle_cnt <= 4'd0;
                end
                CALC: begin
                    product_out <= a_reg * b_reg;
                    cycle_cnt   <= cycle_cnt + 4'd1;
                end
                DONE: ;
            endcase
        end
    end

    always_comb begin
        next_state = state;
        done       = 1'b0;
        case (state)
            IDLE: if (start) next_state = LOAD;
            LOAD: next_state = CALC;
            CALC: next_state = DONE;
            DONE: begin
                done = 1'b1;
                if (!start) next_state = IDLE;
            end
        endcase
    end

endmodule
