
`timescale 1ns/1ps

module tb_fpga_wrapper;

    logic CLOCK_50;
    logic [9:0] SW;
    logic [3:0] KEY;

    logic [6:0] HEX0, HEX1, HEX2;
    logic [6:0] HEX3, HEX4, HEX5;
    logic [9:0] LEDR;

    integer total = 0;
    integer errors = 0;

    top_fpga_wrapper dut (
        .CLOCK_50(CLOCK_50),
        .SW(SW),
        .KEY(KEY),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5),
        .LEDR(LEDR)
    );

    initial CLOCK_50 = 0;
    always #10 CLOCK_50 = ~CLOCK_50;

    // ------------------------------------------
    // RESET
    // ------------------------------------------

    task automatic reset_system;
        begin
            @(negedge CLOCK_50);
            KEY[0] = 0;

            repeat (2) @(negedge CLOCK_50);

            KEY[0] = 1;

            repeat (2) @(negedge CLOCK_50);
        end
    endtask

    // ------------------------------------------
    // SIMULASI TEKAN TOMBOL
    // ------------------------------------------

    task automatic press_key(input integer index);
        begin
            @(negedge CLOCK_50);
            KEY[index] = 0;

            @(negedge CLOCK_50);
            KEY[index] = 1;

            repeat (2) @(negedge CLOCK_50);
        end
    endtask

    // ------------------------------------------
    // TEST CASE
    // ------------------------------------------

    task automatic test_case(
        input integer a,
        input integer b,
        input integer mode
    );

        integer expected;
        integer expected_cycle;
        integer timeout;

        reg signed [15:0] got;

        begin

            expected = a * b;

            if (mode == 0)
                expected_cycle = 1;
            else
                expected_cycle = 4;

            // Reset sistem
            reset_system();

            // Masukkan dan simpan A
            SW[7:0] = a[7:0];
            press_key(1);

            // Masukkan dan simpan B
            SW[7:0] = b[7:0];
            press_key(2);

            // Pilih mode
            SW[9] = mode;

            // Mulai perkalian
            press_key(3);

            // Tunggu proses selesai
            timeout = 0;

            while (LEDR[0] !== 1'b1 && timeout < 20) begin
                @(negedge CLOCK_50);
                timeout = timeout + 1;
            end

            #1;

            got = dut.result_hold;

            total = total + 1;

            // Periksa hasil dan jumlah siklus
            if (
                timeout >= 20 ||
                $signed(got) !== expected ||
                dut.cycle_hold !== expected_cycle ||
                LEDR[0] !== 1'b1
            ) begin

                errors = errors + 1;

                $display(
                    "[FAIL] Mode=%0d A=%0d B=%0d Expected=%0d Got=%0d Cycle=%0d",
                    mode, a, b, expected,
                    $signed(got), dut.cycle_hold
                );

            end else begin

                $display(
                    "[PASS] Mode=%0d A=%0d B=%0d Product=%0d Cycle=%0d",
                    mode, a, b, $signed(got),
                    dut.cycle_hold
                );

            end

            // Pastikan hasil tetap tersimpan
            repeat (5) @(negedge CLOCK_50);

            if (
                dut.result_hold !== got ||
                LEDR[0] !== 1'b1 ||
                dut.cycle_hold !== expected_cycle
            ) begin

                errors = errors + 1;

                $display("[FAIL] Output hold tidak stabil");

            end

        end

    endtask

    // ------------------------------------------
    // MAIN TEST
    // ------------------------------------------

    initial begin

        SW = 10'b0;
        KEY = 4'b1111;

        reset_system();

        // ARRAY MULTIPLIER
        $display("===== ARRAY MULTIPLIER =====");

        test_case(15, 10, 0);
        test_case(-5, 10, 0);
        test_case(-42, 37, 0);
        test_case(-128, -128, 0);
        test_case(127, 127, 0);
        test_case(-128, 127, 0);
        test_case(0, 0, 0);
        test_case(-1, -1, 0);

        // BOOTH MULTIPLIER
        $display("===== BOOTH MULTIPLIER =====");

        test_case(15, 10, 1);
        test_case(-5, 10, 1);
        test_case(-42, 37, 1);
        test_case(-128, -128, 1);
        test_case(127, 127, 1);
        test_case(-128, 127, 1);
        test_case(0, 0, 1);
        test_case(-1, -1, 1);

        // --------------------------------------
        // HASIL AKHIR
        // --------------------------------------

        $display("--------------------------------");
        $display("Total tests : %0d", total);
        $display("Errors      : %0d", errors);

        if (errors == 0)
            $display("FPGA WRAPPER STATUS: PASS");
        else
            $display("FPGA WRAPPER STATUS: FAIL");

        $display("--------------------------------");

        $finish;

    end

endmodule
