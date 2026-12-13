`timescale 1ns/1ps

module tb_mult;

    // Sinyal bersama
    logic               clk;
    logic               rst_n;
    logic               start;
    logic signed [7:0]  a_in;
    logic signed [7:0]  b_in;

    // Output DUT 1: Array Multiplier (Baugh-Wooley, 1 siklus CALC)
    logic signed [15:0] prod_array;
    logic               done_array;
    logic        [3:0]  cyc_array;

    // Output DUT 2: Radix-4 Booth Multiplier (4 siklus CALC)
    logic signed [15:0] prod_booth;
    logic               done_booth;
    logic        [3:0]  cyc_booth;

    // Instansiasi kedua modul inti asli
    array_mult_core dut_array (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (start),
        .a_in        (a_in),
        .b_in        (b_in),
        .product_out (prod_array),
        .done        (done_array),
        .cycle_cnt   (cyc_array)
    );

    booth_mult_core dut_booth (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (start),
        .a_in        (a_in),
        .b_in        (b_in),
        .product_out (prod_booth),
        .done        (done_booth),
        .cycle_cnt   (cyc_booth)
    );

    // Pembangkit clock 100 MHz (periode 10 ns)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Penghitung statistik verifikasi
    int total_tests;
    int array_prod_err;
    int array_cyc_err;
    int booth_prod_err;
    int booth_cyc_err;

    // Task menjalankan 1 transaksi penuh untuk kedua DUT dan memeriksa hasil
    task automatic run_single_case(
        input logic signed [7:0] a_val,
        input logic signed [7:0] b_val,
        input bit                verbose
    );
        logic signed [15:0] expected;
        logic signed [15:0] cap_prod_array;
        logic        [3:0]  cap_cyc_array;
        logic signed [15:0] cap_prod_booth;
        logic        [3:0]  cap_cyc_booth;
        int                 timeout;
        bit                 arr_done_seen;
        bit                 bth_done_seen;
        bit                 case_ok;
    begin
        expected      = a_val * b_val;
        arr_done_seen = 1'b0;
        bth_done_seen = 1'b0;

        // Pastikan berada di IDLE sebelum memberi pulsa start
        @(negedge clk);
        a_in  = a_val;
        b_in  = b_val;
        start = 1'b1;

        // Tahan start 1 siklus agar kedua FSM masuk IDLE -> LOAD
        @(negedge clk);
        start = 1'b0;

        // Tunggu sampai kedua DUT mencapai DONE (dengan timeout pengaman)
        timeout = 0;
        while (!(arr_done_seen && bth_done_seen) && (timeout < 20)) begin
            @(posedge clk);
            #1;
            if (!arr_done_seen && done_array) begin
                cap_prod_array = prod_array;
                cap_cyc_array  = cyc_array;
                arr_done_seen  = 1'b1;
            end
            if (!bth_done_seen && done_booth) begin
                cap_prod_booth = prod_booth;
                cap_cyc_booth  = cyc_booth;
                bth_done_seen  = 1'b1;
            end
            timeout++;
        end

        // Beri 1 siklus lagi agar kedua FSM kembali ke IDLE (DONE -> IDLE)
        @(posedge clk);
        #1;

        total_tests++;
        case_ok = 1'b1;

        if (!arr_done_seen || (cap_prod_array !== expected)) begin
            array_prod_err++;
            case_ok = 1'b0;
            if (array_prod_err <= 10) begin
                $display("[FAIL][ARRAY] A=%0d, B=%0d | got=%0d (0x%04h), expected=%0d (0x%04h), done=%0b",
                         a_val, b_val, cap_prod_array, cap_prod_array, expected, expected, arr_done_seen);
            end
        end
        if (!arr_done_seen || (cap_cyc_array !== 4'd1)) begin
            array_cyc_err++;
            case_ok = 1'b0;
            if (array_cyc_err <= 5) begin
                $display("[FAIL][ARRAY-CYC] A=%0d, B=%0d | cyc=%0d, expected=1",
                         a_val, b_val, cap_cyc_array);
            end
        end

        if (!bth_done_seen || (cap_prod_booth !== expected)) begin
            booth_prod_err++;
            case_ok = 1'b0;
            if (booth_prod_err <= 10) begin
                $display("[FAIL][BOOTH] A=%0d, B=%0d | got=%0d (0x%04h), expected=%0d (0x%04h), done=%0b",
                         a_val, b_val, cap_prod_booth, cap_prod_booth, expected, expected, bth_done_seen);
            end
        end
        if (!bth_done_seen || (cap_cyc_booth !== 4'd4)) begin
            booth_cyc_err++;
            case_ok = 1'b0;
            if (booth_cyc_err <= 5) begin
                $display("[FAIL][BOOTH-CYC] A=%0d, B=%0d | cyc=%0d, expected=4",
                         a_val, b_val, cap_cyc_booth);
            end
        end

        if (verbose) begin
            $display("  A=%4d | B=%4d | Exp=%6d | Array=%6d (cyc=%0d) | Booth=%6d (cyc=%0d) | %s",
                     a_val, b_val, expected,
                     cap_prod_array, cap_cyc_array,
                     cap_prod_booth, cap_cyc_booth,
                     case_ok ? "PASS" : "FAIL");
        end
    end
    endtask

    initial begin
        // Rekam waveform VCD untuk transisi state FSM (IDLE -> LOAD -> CALC -> DONE -> IDLE)
        $dumpfile("tb/waveform.vcd");
        $dumpvars(0, tb_mult);

        total_tests    = 0;
        array_prod_err = 0;
        array_cyc_err  = 0;
        booth_prod_err = 0;
        booth_cyc_err  = 0;

        rst_n = 1'b0;
        start = 1'b0;
        a_in  = 8'sd0;
        b_in  = 8'sd0;

        // Tahan reset selama 2 siklus clock
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        $display("========================================================================");
        $display("SELF-CHECKING TESTBENCH: ARRAY MULTIPLIER vs. RADIX-4 BOOTH (8-BIT SIGNED)");
        $display("========================================================================");
        $display("[PHASE 1] Directed Corner Cases (Recorded to tb/waveform.vcd)");

        // Kasus-kasus representatif direkam penuh ke waveform.vcd
        run_single_case( 8'sd0,    8'sd0,   1'b1);
        run_single_case( 8'sd15,   8'sd10,  1'b1);
        run_single_case( 8'sd15,  -8'sd10,  1'b1);
        run_single_case(-8'sd42,   8'sd37,  1'b1);
        run_single_case(-8'sd128, -8'sd128, 1'b1);
        run_single_case(-8'sd128,  8'sd127, 1'b1);
        run_single_case( 8'sd127,  8'sd127, 1'b1);
        run_single_case(-8'sd1,   -8'sd1,   1'b1);

        // Hentikan dump VCD sebelum exhaustive sweep 65.536 kasus agar ukuran VCD ringkas
        $dumpoff;

        // Reset statistik untuk hitung murni 65.536 kombinasi penuh
        total_tests    = 0;
        array_prod_err = 0;
        array_cyc_err  = 0;
        booth_prod_err = 0;
        booth_cyc_err  = 0;

        $display("------------------------------------------------------------------------");
        $display("[PHASE 2] Exhaustive Sweep: 256 x 256 = 65,536 Signed Combinations");

        for (int a = -128; a <= 127; a++) begin
            for (int b = -128; b <= 127; b++) begin
                run_single_case(a[7:0], b[7:0], 1'b0);
            end
        end

        $display("------------------------------------------------------------------------");
        $display("SUMMARY (Exhaustive 8-bit Signed):");
        $display("  Total Cases Tested    : %0d", total_tests);
        $display("  array_mult_core       : prod_err=%0d, cyc_err=%0d -> %s",
                 array_prod_err, array_cyc_err,
                 (array_prod_err == 0 && array_cyc_err == 0) ? "PASS" : "FAIL");
        $display("  booth_mult_core       : prod_err=%0d, cyc_err=%0d -> %s",
                 booth_prod_err, booth_cyc_err,
                 (booth_prod_err == 0 && booth_cyc_err == 0) ? "PASS" : "FAIL");
        $display("========================================================================");

        if (total_tests == 65536 &&
            array_prod_err == 0 && array_cyc_err == 0 &&
            booth_prod_err == 0 && booth_cyc_err == 0) begin
            $display("OVERALL TESTBENCH STATUS: PASS");
        end else begin
            $display("OVERALL TESTBENCH STATUS: FAIL");
        end
        $display("========================================================================");

        $finish;
    end

endmodule
