
module top_fpga_wrapper (
    input  logic        CLOCK_50,
    input  logic [17:0] SW,
    input  logic [3:0]  KEY,

    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,

    output logic [9:0] LEDR
);

    logic signed [7:0] a_in, b_in;
    logic start, rst_n;

    logic signed [15:0] array_product;
    logic signed [15:0] booth_product;

    logic array_done, booth_done;
    logic [3:0] array_cycle, booth_cycle;

    logic signed [15:0] product_out;
    logic done;
    logic [3:0] cycle_cnt;

    // Input operand
    assign a_in = SW[7:0];
    assign b_in = SW[15:8];

    // Tombol aktif LOW
    assign start = ~KEY[0];
    assign rst_n = KEY[1];

    // Array Multiplier
    array_mult_core u_array (
        .clk         (CLOCK_50),
        .rst_n       (rst_n),
        .start       (start),
        .a_in        (a_in),
        .b_in        (b_in),
        .product_out (array_product),
        .done        (array_done),
        .cycle_cnt   (array_cycle)
    );

    // Booth Multiplier
    booth_mult_core u_booth (
        .clk         (CLOCK_50),
        .rst_n       (rst_n),
        .start       (start),
        .a_in        (a_in),
        .b_in        (b_in),
        .product_out (booth_product),
        .done        (booth_done),
        .cycle_cnt   (booth_cycle)
    );

    // SW[17]: 0 = Array, 1 = Booth
    always_comb begin
        if (SW[17] == 1'b0) begin
            product_out = array_product;
            done        = array_done;
            cycle_cnt   = array_cycle;
        end else begin
            product_out = booth_product;
            done        = booth_done;
            cycle_cnt   = booth_cycle;
        end
    end

    // Seven segment dan LED
    always_comb begin
        HEX0 = hex_decoder(product_out[3:0]);
        HEX1 = hex_decoder(product_out[7:4]);
        HEX2 = hex_decoder(product_out[11:8]);
        HEX3 = hex_decoder(product_out[15:12]);

        LEDR = '0;
        LEDR[0] = done;
        LEDR[4:1] = cycle_cnt;
        LEDR[5] = SW[17];
    end

    // Seven segment decoder active LOW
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

