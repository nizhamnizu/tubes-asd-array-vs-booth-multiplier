#!/usr/bin/env python3
"""
Golden Model Verifikasi 8-Bit Signed Multiplier
Tugas Besar ACK3DAB3 - Aplikasi Sistem Digital (Tema 05)
Perbandingan Array Multiplier (Baugh-Wooley) vs. Radix-4 Booth Multiplier

Menguji seluruh 256 x 256 = 65.536 kombinasi input 8-bit signed (-128 .. 127)
untuk memverifikasi kesetaraan fungsional model referensi, Baugh-Wooley Array,
dan Radix-4 Booth Recoding.
"""

import argparse
import sys


def to_unsigned(val: int, bits: int) -> int:
    """Konversi integer Python ke representasi unsigned two's complement N-bit."""
    return val & ((1 << bits) - 1)


def to_signed(val: int, bits: int) -> int:
    """Konversi nilai unsigned N-bit ke integer Python signed two's complement."""
    mask = (1 << bits) - 1
    val &= mask
    sign_bit = 1 << (bits - 1)
    return val - (1 << bits) if (val & sign_bit) else val


def array_mult_baugh_wooley(a: int, b: int) -> tuple[int, int]:
    """
    Model bit-accurate 8-bit signed Baugh-Wooley Array Multiplier.
    Mengembalikan (product_signed_16bit, cycle_cnt).
    """
    a_u = to_unsigned(a, 8)
    b_u = to_unsigned(b, 8)

    # 1. Pembangkitan Partial Product (Baugh-Wooley)
    pp = [[0] * 8 for _ in range(8)]
    for j in range(7):
        for i in range(7):
            pp[j][i] = ((a_u >> i) & 1) & ((b_u >> j) & 1)
        pp[j][7] = 1 - (((a_u >> 7) & 1) & ((b_u >> j) & 1))

    for i in range(7):
        pp[7][i] = 1 - (((a_u >> i) & 1) & ((b_u >> 7) & 1))
    pp[7][7] = ((a_u >> 7) & 1) & ((b_u >> 7) & 1)

    # 2. Jaringan Adder 2D (Ripple-Carry Array)
    s = [[0] * 8 for _ in range(8)]
    c = [[0] * 8 for _ in range(8)]
    raw_prod = 0

    for i in range(8):
        s[0][i] = pp[0][i]
        c[0][i] = 0
    raw_prod |= s[0][0]

    for j in range(1, 8):
        for i in range(7):
            total = pp[j][i] + s[j - 1][i + 1] + c[j - 1][i]
            s[j][i] = total & 1
            c[j][i] = (total >> 1) & 1
        const_bit = 1 if j == 1 else 0
        total_msb = pp[j][7] + const_bit + c[j - 1][7]
        s[j][7] = total_msb & 1
        c[j][7] = (total_msb >> 1) & 1
        raw_prod |= s[j][0] << j

    # 3. Penjumlah Baris Akhir + Konstanta +2^15
    top_c = [0] * 8
    for i in range(7):
        total = s[7][i + 1] + c[7][i] + top_c[i]
        raw_prod |= (total & 1) << (8 + i)
        top_c[i + 1] = (total >> 1) & 1

    msb = c[7][7] ^ top_c[7] ^ 1
    raw_prod |= msb << 15

    return to_signed(raw_prod, 16), 1


def radix4_booth_mult(a: int, b: int) -> tuple[int, int]:
    """
    Model bit-accurate 8-bit signed Radix-4 Booth Multiplier (4 siklus).
    Mengembalikan (product_signed_16bit, cycle_cnt).
    """
    m_ext = a  # Sudah signed Python int; jangkauan 10-bit signed cukup untuk +/-2*M
    # acc[16:0] = {A[7:0], Q[7:0], Q_-1}
    acc = (to_unsigned(b, 8) << 1) & 0x1FFFF

    product_out = 0
    for iter_cnt in range(4):
        booth_bits = acc & 0b111
        a_hi = to_signed((acc >> 9) & 0xFF, 8)

        if booth_bits in (0b000, 0b111):
            a_next = a_hi
        elif booth_bits in (0b001, 0b010):
            a_next = a_hi + m_ext
        elif booth_bits == 0b011:
            a_next = a_hi + (m_ext << 1)
        elif booth_bits == 0b100:
            a_next = a_hi - (m_ext << 1)
        elif booth_bits in (0b101, 0b110):
            a_next = a_hi - m_ext
        else:
            a_next = a_hi

        a_next_u10 = to_unsigned(a_next, 10)
        q_shifted = (acc >> 2) & 0x7F  # acc[8:2] (7 bit)
        acc = ((a_next_u10 << 7) | q_shifted) & 0x1FFFF

        if iter_cnt == 3:
            # acc[16:0] = {a_next[9:0], acc_prev[8:2]}, sehingga product_out = acc[16:1]
            raw_prod = (acc >> 1) & 0xFFFF
            product_out = to_signed(raw_prod, 16)

    return product_out, 4


def run_exhaustive_verification(export_path: str | None = None) -> bool:
    """Jalankan verifikasi menyeluruh seluruh 65.536 kombinasi 8-bit signed."""
    total_cases = 0
    array_errors = 0
    booth_errors = 0
    cycle_errors = 0

    corner_cases = [
        (0, 0),
        (1, 1),
        (-1, -1),
        (127, 127),
        (-128, -128),
        (-128, 127),
        (127, -128),
        (-128, 1),
        (127, -1),
        (15, -10),
        (-42, 37),
        (85, -86),
    ]

    print("=" * 72)
    print("GOLDEN MODEL VERIFICATION: 8-BIT SIGNED ARRAY vs RADIX-4 BOOTH")
    print("=" * 72)
    print("Corner Cases Preview:")
    print(f"{'A':>5} | {'B':>5} | {'Expected':>8} | {'Array':>8} (Cyc) | {'Booth':>8} (Cyc) | Status")
    print("-" * 72)

    for a, b in corner_cases:
        expected = a * b
        arr_p, arr_c = array_mult_baugh_wooley(a, b)
        bth_p, bth_c = radix4_booth_mult(a, b)
        ok = (arr_p == expected) and (bth_p == expected) and (arr_c == 1) and (bth_c == 4)
        status = "PASS" if ok else "FAIL"
        print(
            f"{a:5d} | {b:5d} | {expected:8d} | "
            f"{arr_p:8d} ({arr_c:1d})   | {bth_p:8d} ({bth_c:1d})   | {status}"
        )

    out_file = open(export_path, "w", encoding="utf-8") if export_path else None
    try:
        for a in range(-128, 128):
            for b in range(-128, 128):
                total_cases += 1
                expected = a * b
                arr_p, arr_c = array_mult_baugh_wooley(a, b)
                bth_p, bth_c = radix4_booth_mult(a, b)

                if arr_p != expected:
                    array_errors += 1
                    if array_errors <= 5:
                        print(f"[FAIL][ARRAY] a={a}, b={b}: got {arr_p}, expected {expected}")
                if bth_p != expected:
                    booth_errors += 1
                    if booth_errors <= 5:
                        print(f"[FAIL][BOOTH] a={a}, b={b}: got {bth_p}, expected {expected}")
                if arr_c != 1 or bth_c != 4:
                    cycle_errors += 1

                if out_file is not None:
                    out_file.write(
                        f"{to_unsigned(a, 8):02x} {to_unsigned(b, 8):02x} {to_unsigned(expected, 16):04x}\n"
                    )
    finally:
        if out_file is not None:
            out_file.close()

    print("-" * 72)
    print(f"Total Test Cases   : {total_cases:,} (256 x 256 signed 8-bit)")
    print(f"Array Model Errors : {array_errors}")
    print(f"Booth Model Errors : {booth_errors}")
    print(f"Cycle Count Errors : {cycle_errors}")

    passed = (total_cases == 65536) and (array_errors == 0) and (booth_errors == 0) and (cycle_errors == 0)
    print("=" * 72)
    print(f"OVERALL GOLDEN MODEL STATUS: {'PASS' if passed else 'FAIL'}")
    print("=" * 72)
    return passed


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Golden Model 8-bit Signed Array & Radix-4 Booth Multiplier"
    )
    parser.add_argument(
        "--export-vectors",
        metavar="FILE",
        help="Opsional: ekspor 65.536 test vector (hex: a b product) ke file.",
    )
    args = parser.parse_args()

    ok = run_exhaustive_verification(export_path=args.export_vectors)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
