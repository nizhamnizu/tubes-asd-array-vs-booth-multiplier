
`timescale 1ns/1ps

module tb_fpga_wrapper;

    logic CLOCK_50;
    logic [17:0] SW;
    logic [3:0] KEY;

    logic [6:0] HEX0, HEX1, HEX2, HEX3;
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
        .LEDR(LEDR)
    );

    initial CLOCK_50 = 0;
    always #10 CLOCK_50 = ~CLOCK_50;

    task automatic test_case(
        input integer a,
        input integer b
    );
        integer expected;
        integer timeout;
        begin
            expected = a * b;

            // Reset
            @(negedge CLOCK_50);
            KEY[1] = 0;
            KEY[0] = 1;
            repeat (2) @(negedge CLOCK_50);
            KEY[1] = 1;

            // Masukkan operand
            SW[7:0] = a;
            SW[15:8] = b;

            // Pulsa START
            @(negedge CLOCK_50);
            KEY[0] = 0;
            @(negedge CLOCK_50);
            KEY[0] = 1;

            // Tunggu DONE
            timeout = 0;
            while (LEDR[0] !== 1'b1 && timeout < 10) begin
                @(negedge CLOCK_50);
                timeout = timeout + 1;
            end

            #1;
            total = total + 1;

            if (timeout >= 10 ||
                $signed(dut.product_out) !== expected ||
                LEDR[4:1] !== 4'd1) begin

                errors = errors + 1;
                $display("[FAIL] A=%0d B=%0d Expected=%0d Got=%0d",
                    a, b, expected, $signed(dut.product_out));
            end else begin
                $display("[PASS] A=%0d B=%0d Product=%0d HEX=%h%h%h%h",
                    a, b, $signed(dut.product_out),
                    HEX3, HEX2, HEX1, HEX0);
            end
        end
    endtask

    initial begin
        SW = 0;
        KEY = 4'b1111;

        test_case(15, 10);
        test_case(-5, 10);
        test_case(-42, 37);
        test_case(-128, -128);
        test_case(127, 127);
        test_case(-128, 127);
        test_case(0, 0);
        test_case(-1, -1);

        $display("--------------------------------");
        $display("Total tests : %0d", total);
        $display("Errors      : %0d", errors);

        if (errors == 0)
            $display("FPGA WRAPPER STATUS: PASS");
        else
            $display("FPGA WRAPPER STATUS: FAIL");

        $finish;
    end

endmodule

