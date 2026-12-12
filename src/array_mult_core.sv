module array_mult_core (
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
    logic signed [7:0]  a_reg, b_reg;
    logic signed [15:0] array_prod_comb;

    // Datapath Kombinasional: 8-bit Signed Baugh-Wooley Array Multiplier
    logic [7:0]  pp [0:7];
    logic [7:0]  s  [0:7];
    logic [7:0]  c  [0:7];
    logic [7:0]  top_c;
    logic [15:0] raw_prod;

    always_comb begin
        // 1. Pembangkitan Partial Product (Baugh-Wooley)
        for (int j = 0; j < 7; j++) begin
            for (int i = 0; i < 7; i++) begin
                pp[j][i] = a_reg[i] & b_reg[j];
            end
            pp[j][7] = ~(a_reg[7] & b_reg[j]);
        end
        for (int i = 0; i < 7; i++) begin
            pp[7][i] = ~(a_reg[i] & b_reg[7]);
        end
        pp[7][7] = a_reg[7] & b_reg[7];

        // 2. Jaringan Adder 2D (Ripple-Carry Array)
        s[0]        = pp[0];
        c[0]        = 8'b0;
        raw_prod[0] = s[0][0];

        for (int j = 1; j < 8; j++) begin
            for (int i = 0; i < 7; i++) begin
                {c[j][i], s[j][i]} = {1'b0, pp[j][i]} + {1'b0, s[j-1][i+1]} + {1'b0, c[j-1][i]};
            end
            // Penambahan konstanta +2^8 pada baris j=1 bit ke-7
            if (j == 1) begin
                {c[j][7], s[j][7]} = {1'b0, pp[j][7]} + 2'b01 + {1'b0, c[j-1][7]};
            end else begin
                {c[j][7], s[j][7]} = {1'b0, pp[j][7]} + 2'b00 + {1'b0, c[j-1][7]};
            end
            raw_prod[j] = s[j][0];
        end

        // 3. Penjumlah Baris Akhir + Konstanta +2^15
        top_c[0] = 1'b0;
        for (int i = 0; i < 7; i++) begin
            {top_c[i+1], raw_prod[8+i]} = {1'b0, s[7][i+1]} + {1'b0, c[7][i]} + {1'b0, top_c[i]};
        end
        raw_prod[15]    = c[7][7] ^ top_c[7] ^ 1'b1;
        array_prod_comb = signed'(raw_prod);
    end

    // Register State & Datapath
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
                    product_out <= array_prod_comb;
                    cycle_cnt   <= cycle_cnt + 4'd1;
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
            CALC: next_state = DONE;
            DONE: begin
                done = 1'b1;
                if (!start) next_state = IDLE;
            end
        endcase
    end

endmodule