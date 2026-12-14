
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

    logic signed [7:0] a_in;
    logic signed [7:0] b_in;

    logic start;
    logic rst_n;

    logic signed [15:0] product_out;
    logic done;
    logic [3:0] cycle_cnt;

    // Mapping input switch
    assign a_in = SW[7:0];
    assign b_in = SW[15:8];

    // Mapping tombol aktif LOW
    assign start = ~KEY[0];
    assign rst_n = KEY[1];

    // Instansiasi multiplier
    dummy_mult_core u_mult (
        .clk         (CLOCK_50),
        .rst_n       (rst_n),
        .start       (start),
        .a_in        (a_in),
        .b_in        (b_in),
        .product_out (product_out),
        .done        (done),
        .cycle_cnt   (cycle_cnt)
    );

    // Output seven segment dan LED
    always_comb begin
        HEX0 = hex_decoder(product_out[3:0]);
        HEX1 = hex_decoder(product_out[7:4]);
        HEX2 = hex_decoder(product_out[11:8]);
        HEX3 = hex_decoder(product_out[15:12]);

        LEDR = '0;
        LEDR[0] = done;
        LEDR[4:1] = cycle_cnt;
    end

    // Decoder hexadecimal active LOW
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

