module booth_mult_core (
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

    logic signed [7:0]  m_reg;
    logic        [16:0] acc;       // {A[7:0], Q[7:0], Q_-1}
    logic        [1:0]  iter_cnt;  // 0 sampai 3 (4 siklus)

    // Sinyal kombinasi untuk operasi Radix-4 Booth
    logic signed [9:0]  a_ext;
    logic signed [9:0]  m_ext;
    logic signed [9:0]  a_next;
    logic        [2:0]  booth_bits;

    always_comb begin
        booth_bits = acc[2:0];
        a_ext      = signed'({{2{acc[16]}}, acc[16:9]});
        m_ext      = signed'({{2{m_reg[7]}}, m_reg});

        case (booth_bits)
            3'b000, 3'b111: a_next = a_ext;
            3'b001, 3'b010: a_next = a_ext + m_ext;
            3'b011:         a_next = a_ext + (m_ext <<< 1);
            3'b100:         a_next = a_ext - (m_ext <<< 1);
            3'b101, 3'b110: a_next = a_ext - m_ext;
            default:        a_next = a_ext;
        endcase
    end

    // Register State & Datapath Sekuensial
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= IDLE;
            m_reg       <= 8'sd0;
            acc         <= 17'd0;
            iter_cnt    <= 2'd0;
            product_out <= 16'sd0;
            cycle_cnt   <= 4'd0;
        end else begin
            state <= next_state;
            case (state)
                IDLE: begin
                    cycle_cnt <= 4'd0;
                    iter_cnt  <= 2'd0;
                end
                LOAD: begin
                    m_reg     <= a_in;
                    acc       <= {8'd0, b_in, 1'b0};
                    iter_cnt  <= 2'd0;
                    cycle_cnt <= 4'd0;
                end
                CALC: begin
                    // Geser kanan aritmatika 2-bit sekaligus simpan hasil a_next
                    acc       <= {a_next[9:0], acc[8:2]};
                    iter_cnt  <= iter_cnt + 2'd1;
                    cycle_cnt <= cycle_cnt + 4'd1;
                    if (iter_cnt == 2'd3) begin
                        product_out <= signed'({a_next[9:1], acc[8:2]});
                    end
                end
                DONE: ;
            endcase
        end
    end

    // Logika Transisi FSM (4 State)
    always_comb begin
        next_state = state;
        done       = 1'b0;
        case (state)
            IDLE: if (start) next_state = LOAD;
            LOAD: next_state = CALC;
            CALC: if (iter_cnt == 2'd3) next_state = DONE;
            DONE: begin
                done = 1'b1;
                if (!start) next_state = IDLE;
            end
        endcase
    end

endmodule