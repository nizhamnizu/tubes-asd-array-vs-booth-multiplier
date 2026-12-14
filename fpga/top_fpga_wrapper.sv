
module top_fpga_wrapper (
    input  logic        CLOCK_50,
    input  logic [9:0]  SW,
    input  logic [3:0]  KEY,

    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,

    output logic [9:0] LEDR
);

    // ==========================================
    // REGISTER DAN SINYAL INTERNAL
    // ==========================================

    logic signed [7:0] a_reg, b_reg;

    logic [3:0] key_prev;
    logic [3:0] key_press;

    logic a_valid, b_valid;
    logic mode_reg;

    logic start_array, start_booth;

    logic signed [15:0] array_product;
    logic signed [15:0] booth_product;

    logic array_done, booth_done;
    logic [3:0] array_cycle, booth_cycle;

    logic signed [15:0] result_hold;
    logic [3:0] cycle_hold;
    logic done_hold;

    // ==========================================
    // DETEKSI TOMBOL AKTIF LOW
    // ==========================================

    // Menghasilkan pulsa satu clock ketika tombol ditekan.
    assign key_press = key_prev & ~KEY;

    // ==========================================
    // PEMILIHAN MULTIPLIER
    // ==========================================

    // SW[9] = 0 : Array Multiplier
    // SW[9] = 1 : Booth Multiplier

    // Operasi hanya dapat dimulai jika A dan B valid.
    assign start_array =
        key_press[3] & a_valid & b_valid & ~SW[9];

    assign start_booth =
        key_press[3] & a_valid & b_valid & SW[9];

    // ==========================================
    // ARRAY MULTIPLIER
    // ==========================================

    array_mult_core u_array (
        .clk         (CLOCK_50),
        .rst_n       (KEY[0]),
        .start       (start_array),
        .a_in        (a_reg),
        .b_in        (b_reg),
        .product_out (array_product),
        .done        (array_done),
        .cycle_cnt   (array_cycle)
    );

    // ==========================================
    // BOOTH MULTIPLIER
    // ==========================================

    booth_mult_core u_booth (
        .clk         (CLOCK_50),
        .rst_n       (KEY[0]),
        .start       (start_booth),
        .a_in        (a_reg),
        .b_in        (b_reg),
        .product_out (booth_product),
        .done        (booth_done),
        .cycle_cnt   (booth_cycle)
    );

    // ==========================================
    // INPUT REGISTER DAN OUTPUT HOLD
    // ==========================================

    always_ff @(posedge CLOCK_50 or negedge KEY[0]) begin

        if (!KEY[0]) begin

            key_prev    <= 4'b1111;

            a_reg       <= 8'sd0;
            b_reg       <= 8'sd0;

            a_valid     <= 1'b0;
            b_valid     <= 1'b0;

            mode_reg    <= 1'b0;

            result_hold <= 16'sd0;
            cycle_hold  <= 4'd0;
            done_hold   <= 1'b0;

        end else begin

            // Cập nhật trạng thái tombol
            key_prev <= KEY;

            // Simpan operand A melalui KEY[1]
            if (key_press[1]) begin
                a_reg   <= $signed(SW[7:0]);
                a_valid <= 1'b1;
            end

            // Simpan operand B melalui KEY[2]
            if (key_press[2]) begin
                b_reg   <= $signed(SW[7:0]);
                b_valid <= 1'b1;
            end

            // Mulai operasi melalui KEY[3]
            if (key_press[3] && a_valid && b_valid) begin

                mode_reg    <= SW[9];

                // Hapus hasil operasi sebelumnya
                result_hold <= 16'sd0;
                cycle_hold  <= 4'd0;
                done_hold   <= 1'b0;

            end

            // Tangkap hasil Array saat DONE
            if (!mode_reg && array_done) begin

                result_hold <= array_product;
                cycle_hold  <= array_cycle;
                done_hold   <= 1'b1;

            end

            // Tangkap hasil Booth saat DONE
            if (mode_reg && booth_done) begin

                result_hold <= booth_product;
                cycle_hold  <= booth_cycle;
                done_hold   <= 1'b1;

            end

        end
    end

    // ==========================================
    // SEVEN SEGMENT DISPLAY
    // ==========================================

    always_comb begin

        // Menampilkan hasil perkalian 16-bit
        HEX0 = hex_decoder(result_hold[3:0]);
        HEX1 = hex_decoder(result_hold[7:4]);
        HEX2 = hex_decoder(result_hold[11:8]);
        HEX3 = hex_decoder(result_hold[15:12]);

        // HEX4 tidak digunakan
        HEX4 = 7'b1111111;

        // HEX5 menampilkan jumlah siklus
        // Array = 1, Booth = 4
        HEX5 = hex_decoder(cycle_hold);

        // LED indikator
        LEDR = 10'b0000000000;

        LEDR[0]   = done_hold;
        LEDR[4:1] = cycle_hold;
        LEDR[5]   = mode_reg;
        LEDR[6]   = a_valid;
        LEDR[7]   = b_valid;

    end

    // ==========================================
    // HEX DECODER ACTIVE LOW
    // ==========================================

    function automatic logic [6:0] hex_decoder(
        input logic [3:0] value
    );

        case (value)

            4'h0: hex_decoder = 7'b1000000;
            4'h1: hex_decoder = 7'b1111001;
            4'h2: hex_decoder = 7'b0100100;
            4'h3: hex_decoder = 7'b0110000;
            4'h4: hex_decoder = 7'b0011001;
            4'h5: hex_decoder = 7'b0010010;
            4'h6: hex_decoder = 7'b0000010;
            4'h7: hex_decoder = 7'b1111000;
            4'h8: hex_decoder = 7'b0000000;
            4'h9: hex_decoder = 7'b0010000;
            4'hA: hex_decoder = 7'b0001000;
            4'hB: hex_decoder = 7'b0000011;
            4'hC: hex_decoder = 7'b1000110;
            4'hD: hex_decoder = 7'b0100001;
            4'hE: hex_decoder = 7'b0000110;
            4'hF: hex_decoder = 7'b0001110;

            default: hex_decoder = 7'b1111111;

        endcase

    endfunction

endmodule
