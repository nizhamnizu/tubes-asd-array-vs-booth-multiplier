module booth_measure_top (
    input  logic        CLOCK_50,
    input  logic        RESET_N,
    input  logic        START,
    input  logic signed [7:0] A,
    input  logic signed [7:0] B,
    output logic signed [15:0] PRODUCT,
    output logic        DONE,
    output logic [3:0]  CYCLE_COUNT
);

    booth_mult_core u_booth (
        .clk         (CLOCK_50),
        .rst_n       (RESET_N),
        .start       (START),
        .a_in        (A),
        .b_in        (B),
        .product_out (PRODUCT),
        .done        (DONE),
        .cycle_cnt   (CYCLE_COUNT)
    );

endmodule
