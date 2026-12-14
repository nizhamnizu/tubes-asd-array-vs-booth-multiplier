# Draf Laporan Tugas Besar — Porsi Anggota 2 (Verification Engineer)

**Mata Kuliah:** ACK3DAB3 — Aplikasi Sistem Digital (S1 Teknik Komputer, Telkom University)  
**Topik (Tema 05):** Perbandingan *Array Multiplier* vs. *Radix-4 Booth Multiplier* (8-Bit *Signed*)  
**Penyusun Porsi Ini:** Dimas (Anggota 2 — *Verification Engineer*, Branch `feat/verification`)  
**Cakupan Porsi:** Bab I (Pendahuluan), Bab IV (Bagian *Golden Model*), Bab V (Bagian Penjelasan *Testbench*), dan Bab VI (Bagian Hasil Verifikasi, Log `PASS/FAIL`, & Analisis *Waveform*).

> **Catatan Format Dokumen Akhir (Microsoft Word / Google Docs):**  
> Saat digabungkan dengan porsi Anggota 1 (Bab III, IV RTL, V RTL) dan Anggota 3 (Bab II, V Wrapper/Config, VI FPGA/ASIC, VII Kesimpulan), terapkan standar format: **Times New Roman 12 pt**, spasi **1,5**, margin **4-3-3-3 cm** (kiri-atas-kanan-bawah), serta **Courier New 10 pt** untuk seluruh blok kode program dan log terminal.

---

# BAB I  
# PENDAHULUAN

## 1.1 Latar Belakang

Operasi perkalian (*multiplication*) merupakan salah satu operasi aritmetika fundamental dalam sistem digital modern, mulai dari unit pemrosesan sinyal digital (*Digital Signal Processing* / DSP), filter FIR/IIR, akselerator pembelajaran mesin (*machine learning*), hingga *Arithmetic Logic Unit* (ALU) pada prosesor tujuan umum. Dibandingkan dengan operasi penjumlahan atau pergeseran bit, rangkaian pengali (*multiplier*) umumnya mengonsumsi area silikon yang lebih besar, memiliki jalur kritis (*critical path*) yang lebih panjang, serta menyumbang disipasi daya yang signifikan terhadap keseluruhan sistem.

Dalam perancangan pengali bilangan bertanda (*signed multiplier*) berbasis representasi komplemen dua (*two's complement*), terdapat dua pendekatan arsitektur klasik yang merepresentasikan spektrum kompromi (*trade-off*) antara kecepatan (*throughput*/latensi), luas area (*area*), dan konsumsi daya (*power*) — atau dikenal sebagai metrik **PPA** (*Power, Performance, and Area*):

1. ***Array Multiplier* (Struktural Baugh-Wooley):**  
   Membangkitkan seluruh *partial product* secara paralel dan menjumlahkannya melalui jaringan *adder* dua dimensi secara kombinasional. Pendekatan ini mampu menyelesaikan komputasi perkalian dalam **1 siklus clock** pada tahap perhitungan (`CALC`), namun membutuhkan jumlah gerbang logika yang besar serta jalur propagasi *carry* kombinasional yang panjang, sehingga berpotensi membatasi frekuensi clock maksimum ($F_{\max}$) dan memperbesar luas area.
2. ***Radix-4 Booth Multiplier* (Sekuensial Iteratif):**  
   Memanfaatkan teknik *recoding* Booth berbasis Radix-4 yang memeriksa 3 bit pengali sekaligus (2 bit aktif ditambah 1 bit *overlap* dari iterasi sebelumnya) pada setiap siklus. Untuk operan 8-bit *signed*, jumlah *partial product* berkurang separuhnya dari 8 menjadi hanya **4 iterasi** (**4 siklus clock** pada tahap `CALC`). Dengan menggunakan kembali satu rangkaian penjumlah/pengurang secara berulang, arsitektur ini secara teoritis menghemat area kombinasional dan memperpendek jalur kritis per siklus, dengan kompromi latensi siklus yang lebih panjang.

Agar perbandingan antara kedua arsitektur tersebut bersifat adil (*apple-to-apple*) baik pada implementasi **FPGA** (menggunakan DESim / papan FPGA) maupun **ASIC** (menggunakan alur RTL-to-GDSII LibreLane pada PDK Sky130), kedua inti pengali harus mematuhi kontrak antarmuka (*port contract*) dan protokol *Finite State Machine* (FSM) 4-state (`IDLE` → `LOAD` → `CALC` → `DONE`) yang identik, serta terlebih dahulu dibuktikan kebenaran fungsionalnya secara menyeluruh sebelum masuk ke tahap sintesis fisik.

Oleh karena itu, tugas besar ini merancang, memverifikasi secara menyeluruh (*exhaustive verification* pada seluruh $256 \times 256 = 65.536$ kombinasi input 8-bit *signed*), dan mengimplementasikan kedua arsitektur pengali tersebut pada target FPGA dan ASIC untuk menganalisis karakteristik PPA secara kuantitatif.

## 1.2 Rumusan Masalah

Berdasarkan latar belakang di atas, rumusan masalah dalam tugas besar ini adalah sebagai berikut:
1. Bagaimana merancang modul inti *8-bit signed Array Multiplier* (algoritma Baugh-Wooley) dan *Radix-4 Booth Multiplier* dalam SystemVerilog yang portabel, bebas *latch*, dan menggunakan kontrak port serta FSM 4-state yang seragam?
2. Bagaimana membangun *golden model* Python dan *self-checking testbench* SystemVerilog yang mampu memverifikasi seluruh $256 \times 256 = 65.536$ kombinasi input 8-bit *signed* secara otomatis, sekaligus membuktikan seluruh transisi state FSM melalui rekaman gelombang (*waveform*)?
3. Bagaimana perbandingan kinerja, penggunaan sumber daya, luas area, frekuensi maksimum ($F_{\max}$), dan daya antara *Array Multiplier* dan *Radix-4 Booth Multiplier* pada implementasi FPGA (DESim/board) dibandingkan dengan implementasi ASIC (LibreLane PDK Sky130)?

## 1.3 Tujuan

Tujuan dari pelaksanaan tugas besar ini adalah:
1. Menghasilkan dua modul inti RTL SystemVerilog (`array_mult_core.sv` dan `booth_mult_core.sv`) dengan antarmuka identik dan FSM 4-state (`IDLE`, `LOAD`, `CALC`, `DONE`) yang menyelesaikan komputasi masing-masing dalam 1 siklus dan 4 siklus pada state `CALC`.
2. Membuktikan kebenaran fungsional kedua modul inti secara 100% menyeluruh (*exhaustive*) terhadap seluruh 65.536 kombinasi input 8-bit *signed* menggunakan *golden model* Python (`tb/golden_model.py`) dan *self-checking testbench* (`tb/tb_mult.sv`), serta memvalidasi transisi FSM melalui file `tb/waveform.vcd`.
3. Mengintegrasikan kedua modul inti ke dalam *wrapper* FPGA (`fpga/top_fpga_wrapper.sv`) dan menjalankan alur RTL-to-GDSII pada LibreLane (PDK Sky130) hingga bersih dari pelanggaran DRC dan LVS, lalu membandingkan metrik PPA hasil sintesis dan implementasi fisik keduanya.

## 1.4 Batasan Masalah

Agar perancangan dan analisis tetap terfokus, ditetapkan batasan masalah sebagai berikut:
1. Lebar operan input adalah **8-bit *signed*** dalam format komplemen dua (*two's complement*), yaitu `a_in[7:0]` dan `b_in[7:0]` dengan rentang nilai desimal $-128$ hingga $+127$.
2. Lebar hasil perkalian adalah **16-bit *signed*** (`product_out[15:0]`) dengan rentang nilai desimal $-16.256$ (dari $-128 \times 127$) hingga $+16.384$ (dari $-128 \times -128$), sehingga tidak terjadi *overflow* representasi keluaran.
3. Kode RTL inti di folder `src/` bersifat 100% portabel tanpa primitif khusus vendor dan tanpa pemetaan pin perangkat keras; seluruh pemetaan antarmuka papan FPGA ditempatkan terpisah di folder `fpga/`.
4. Modul `array_mult_core.sv` dirancang secara struktural menggunakan algoritma Baugh-Wooley tanpa operator `*` bawaan SystemVerilog agar kakas sintesis (Yosys/Quartus) tidak secara otomatis menggantinya menjadi arsitektur Booth atau blok DSP.
5. Verifikasi fungsional dilakukan pada level RTL (*behavioral/RTL simulation*) secara menyeluruh terhadap 65.536 pasangan input, dilengkapi simulasi transisi FSM yang direkam ke dalam format VCD (*Value Change Dump*).

## 1.5 Sistematika Penulisan

Laporan tugas besar ini disusun ke dalam tujuh bab dengan sistematika sebagai berikut:
- **Bab I Pendahuluan:** Menguraikan latar belakang, rumusan masalah, tujuan, batasan masalah, dan sistematika penulisan laporan.
- **Bab II Landasan Teori:** Membahas konsep aritmetika komplemen dua, arsitektur *Array Multiplier* (Baugh-Wooley), algoritma *Radix-4 Booth Recoding*, konsep FSM, serta alur perancangan FPGA dan ASIC (LibreLane/Sky130).
- **Bab III Spesifikasi Sistem:** Menjelaskan spesifikasi fungsional, kebutuhan antarmuka, parameter kinerja, dan kontrak port modul.
- **Bab IV Perancangan Sistem:** Memaparkan diagram blok (*datapath-control*), diagram state FSM 4-state, tabel antarmuka modul, serta perancangan *golden model* Python untuk verifikasi.
- **Bab V Implementasi:** Menjelaskan implementasi kode RTL inti (`src/`), *self-checking testbench* (`tb/`), *wrapper* FPGA (`fpga/`), serta konfigurasi LibreLane (`librelane/`).
- **Bab VI Pengujian dan Analisis:** Menyajikan hasil verifikasi *golden model*, log `PASS/FAIL` testbench, analisis *waveform* FSM, demo FPGA, tata letak GDSII di KLayout, serta perbandingan PPA FPGA vs. ASIC.
- **Bab VII Kesimpulan dan Saran:** Merangkum temuan utama dari perbandingan kedua arsitektur dan saran pengembangan selanjutnya.

---

# BAB IV  
# PERANCANGAN SISTEM (BAGIAN GOLDEN MODEL)

> *(Catatan integrasi: Subbab ini ditempatkan di Bab IV setelah Subbab Diagram Blok, State Diagram FSM, dan Tabel Port yang disusun oleh Anggota 1).*

## 4.4 Perancangan *Golden Model* Verifikasi (`tb/golden_model.py`)

Sebelum maupun bersamaan dengan pengujian RTL pada simulator HDL, diperlukan sebuah model referensi perangkat lunak (*golden model*) yang independen untuk memastikan bahwa algoritma *Baugh-Wooley Array Multiplier* dan *Radix-4 Booth Multiplier* yang dirancang telah benar secara matematis hingga tingkat bit (*bit-accurate*).

### 4.4.1 Representasi Data 8-Bit *Signed* dan Ruang Uji Menyeluruh

Pada sistem bilangan komplemen dua 8-bit:
- Setiap input $A, B \in [-128, +127]$ memiliki 256 kemungkinan nilai unik (`8'h80` hingga `8'h7F`).
- Jumlah total kombinasi pasangan input $(A, B)$ adalah:
  $$N_{\text{total}} = 2^8 \times 2^8 = 256 \times 256 = 65.536 \text{ kasus uji}$$
- Nilai ekstrem (*corner cases*) yang wajib teruji antara lain:
  - Perkalian nol: $0 \times 0 = 0$
  - Perkalian satuan dan tanda negatif: $1 \times 1 = 1$, $-1 \times -1 = 1$, $127 \times -1 = -127$
  - Nilai minimum × minimum (sering menjadi sumber bug *overflow* bit tanda pada pengali *signed*): $-128 \times -128 = +16.384$ (`16'h4000`)
  - Nilai minimum × maksimum: $-128 \times 127 = -16.256$ (`16'hC080`) dan $127 \times -128 = -16.256$
  - Nilai maksimum × maksimum: $127 \times 127 = +16.129$ (`16'h3F01`)

Karena ruang uji hanya berjumlah 65.536 kombinasi, verifikasi tidak perlu bergantung pada sampling acak (*random testing*), melainkan dapat dilakukan secara **menyeluruh (*exhaustive verification*)** dengan cakupan 100% ruang input.

### 4.4.2 Arsitektur *Golden Model* Python

File `tb/golden_model.py` dirancang dengan tiga lapisan pemodelan:
1. **Referensi Aritmetika Eksak:** Menggunakan perkalian integer *signed* bawaan Python (`expected = a * b`) sebagai kebenaran dasar (*ground truth*).
2. **Model *Bit-Accurate* Baugh-Wooley (`array_mult_baugh_wooley`):** Mereplikasi secara eksak pembentukan matriks *partial product* $8 \times 8$ dengan inversi bit tanda pada kolom $i=7$ (baris $j=0..6$) dan baris $j=7$ (kolom $i=0..6$), jaringan *ripple-carry adder* 2D, penambahan konstanta $+2^8$ pada baris $j=1$ bit ke-7, serta penambahan konstanta $+2^{15}$ pada MSB akhir. Model ini juga mengembalikan ekspektasi jumlah siklus `cycle_cnt = 1`.
3. **Model *Bit-Accurate* Radix-4 Booth (`radix4_booth_mult`):** Mereplikasi register akumulator 17-bit `acc = {A[7:0], Q[7:0], Q_-1}`, pembacaan 3-bit `booth_bits = acc[2:0]`, operasi penjumlahan/pengurangan $0, \pm M, \pm 2M$ pada lebar 10-bit *signed* (`a_next`), pergeseran kanan aritmetika 2-bit sebanyak 4 iterasi (`iter_cnt = 0..3`), serta ekstraksi hasil akhir 16-bit dari `acc[16:1]`. Model ini mengembalikan ekspektasi jumlah siklus `cycle_cnt = 4`.

Selain menjalankan verifikasi langsung, `tb/golden_model.py` menyediakan opsi argumen `--export-vectors <FILE>` apabila dibutuhkan ekspor seluruh 65.536 vektor uji dalam format heksadesimal (`a b product`).

### 4.4.3 Diagram Alir Verifikasi

```mermaid
flowchart TD
    A["Mulai Verifikasi"] --> B["Golden Model Python (tb/golden_model.py)"]
    B --> C["Uji 65.536 Kasus: Baugh-Wooley & Radix-4 Booth vs a*b"]
    C --> D{"100% PASS?"}
    D -- "Tidak" --> E["Perbaiki Model / Algoritma"]
    E --> B
    D -- "Ya" --> F["Simulasi RTL Testbench (tb/tb_mult.sv) di ModelSim"]
    F --> G["Fase 1: Directed Corner Cases -> Rekam tb/waveform.vcd"]
    G --> H["Fase 2: Exhaustive Sweep 65.536 Kasus (Array & Booth)"]
    H --> I{"prod_err == 0 dan cyc_err == 0?"}
    I -- "Tidak" --> J["Laporkan Bug RTL ke Anggota 1 (src/)"]
    J --> F
    I -- "Ya" --> K["Verifikasi 100% PASS -> Siap Integrasi FPGA & ASIC"]
```

---

# BAB V  
# IMPLEMENTASI (BAGIAN VERIFIKASI & TESTBENCH)

> *(Catatan integrasi: Subbab ini ditempatkan di Bab V setelah Penjelasan Kode RTL oleh Anggota 1 dan sebelum Wrapper FPGA & Config LibreLane oleh Anggota 3).*

## 5.2 Implementasi *Golden Model* Python (`tb/golden_model.py`)

Untuk menjaga akurasi konversi komplemen dua di Python (yang secara bawaan memiliki presisi integer tak terbatas), digunakan dua fungsi bantu `to_unsigned(val, bits)` dan `to_signed(val, bits)`. Cuplikan inti fungsi verifikasi pada `tb/golden_model.py` adalah sebagai berikut:

```python
def to_unsigned(val: int, bits: int) -> int:
    return val & ((1 << bits) - 1)

def to_signed(val: int, bits: int) -> int:
    mask = (1 << bits) - 1
    val &= mask
    sign_bit = 1 << (bits - 1)
    return val - (1 << bits) if (val & sign_bit) else val
```

Pada `radix4_booth_mult(a, b)`, setiap iterasi membaca 3 bit terbawah akumulator `booth_bits = acc & 0b111` untuk menentukan kelipatan *multiplicand* $M$, kemudian melakukan pergeseran kanan 2-bit dan mengambil 16 bit hasil akhir dari `acc[16:1]`:

```python
a_next_u10 = to_unsigned(a_next, 10)
q_shifted = (acc >> 2) & 0x7F  # acc[8:2] (7 bit)
acc = ((a_next_u10 << 7) | q_shifted) & 0x1FFFF

if iter_cnt == 3:
    # acc[16:0] = {a_next[9:0], acc_prev[8:2]}, sehingga product_out = acc[16:1]
    raw_prod = (acc >> 1) & 0xFFFF
    product_out = to_signed(raw_prod, 16)
```

Fungsi `run_exhaustive_verification()` menjalankan perulangan bersarang `for a in range(-128, 128): for b in range(-128, 128):`, menghitung `expected = a * b`, membandingkan keluaran kedua model beserta `cycle_cnt`, lalu mencetak tabel pratinjau *corner cases* serta ringkasan status `PASS/FAIL`.

## 5.3 Implementasi *Self-Checking Testbench* SystemVerilog (`tb/tb_mult.sv`)

*Testbench* `tb/tb_mult.sv` dirancang bersifat *self-checking* (memeriksa kebenaran hasil secara otomatis tanpa inspeksi manual satu per satu) dan menguji kedua modul inti asli secara paralel dengan stimulus clock, reset, `start`, `a_in`, dan `b_in` yang identik.

### 5.3.1 Instansiasi Paralel Kedua DUT dan Pembangkit Clock

Kedua modul (`array_mult_core` sebagai `dut_array` dan `booth_mult_core` sebagai `dut_booth`) dihubungkan pada sinyal input bersama dengan frekuensi clock simulasi 100 MHz (periode 10 ns, `always #5 clk = ~clk;`):

```systemverilog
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
```

### 5.3.2 Mekanisme Transaksi dan Pemeriksaan Otomatis (`run_single_case`)

Setiap kasus uji dieksekusi melalui `task automatic run_single_case(a_val, b_val, verbose)` dengan urutan protokol berikut:
1. Menetapkan nilai `a_in`, `b_in`, dan menaikkan `start = 1'b1` pada `negedge clk` agar stabil sebelum `posedge clk` berikutnya (memicu transisi `IDLE` → `LOAD`).
2. Menurunkan `start = 1'b0` pada `negedge clk` berikutnya sehingga setelah mencapai `DONE`, FSM otomatis kembali ke `IDLE` tanpa terjebak di state `DONE`.
3. Memantau sinyal `done_array` dan `done_booth` pada setiap `posedge clk` (dilengkapi *watchdog timeout* 20 siklus untuk mencegah *hang* jika FSM macet). Segera setelah `done` aktif, nilai `product_out` dan `cycle_cnt` ditangkap (*captured*) secara terpisah untuk masing-masing DUT karena `dut_array` selesai lebih cepat (1 siklus `CALC`) dibandingkan `dut_booth` (4 siklus `CALC`).
4. Membandingkan hasil tangkapan terhadap `expected = a_val * b_val` serta memverifikasi `cyc_array === 4'd1` dan `cyc_booth === 4'd4`. Setiap ketidaksesuaian langsung menaikkan penghitung error (`array_prod_err`, `array_cyc_err`, `booth_prod_err`, `booth_cyc_err`) dan mencetak pesan `[FAIL]`.

### 5.3.3 Strategi Perekaman *Waveform* (`tb/waveform.vcd`)

Simulasi dibagi menjadi dua fase:
- **Fase 1 (*Directed Corner Cases* — 8 kasus representatif):** Menjalankan perekaman `$dumpfile("tb/waveform.vcd")` dan `$dumpvars(0, tb_mult)` untuk kasus `0×0`, `15×10`, `15×-10`, `-42×37`, `-128×-128`, `-128×127`, `127×127`, dan `-1×-1`. Seluruh sinyal internal termasuk `dut_array.state[1:0]` dan `dut_booth.state[1:0]` terekam lengkap.
- **Fase 2 (*Exhaustive Sweep* — 65.536 kasus):** Memanggil `$dumpoff` sebelum menyapu seluruh pasangan `a = -128..127` dan `b = -128..127`. Pemisahan ini menjaga ukuran file `tb/waveform.vcd` tetap ringan (~12 KB) sehingga cepat dibuka di GTKWave maupun ModelSim tanpa mengurangi kelengkapan uji 100% ruang input.

---

# BAB VI  
# PENGUJIAN DAN ANALISIS (BAGIAN VERIFIKASI & WAVEFORM)

> *(Catatan integrasi: Subbab ini ditempatkan di awal Bab VI sebelum Demo FPGA, GDS KLayout, dan Perbandingan FPGA vs. ASIC oleh Anggota 3).*

## 6.1 Hasil Verifikasi *Golden Model* Python

Pengujian *golden model* dijalankan menggunakan perintah `python tb/golden_model.py` pada lingkungan Python 3.14.8. Seluruh 65.536 kombinasi input 8-bit *signed* selesai diuji dengan hasil **0 error** untuk model *Baugh-Wooley Array* maupun *Radix-4 Booth*.

```text
========================================================================
GOLDEN MODEL VERIFICATION: 8-BIT SIGNED ARRAY vs RADIX-4 BOOTH
========================================================================
Corner Cases Preview:
    A |     B | Expected |    Array (Cyc) |    Booth (Cyc) | Status
------------------------------------------------------------------------
    0 |     0 |        0 |        0 (1)   |        0 (4)   | PASS
    1 |     1 |        1 |        1 (1)   |        1 (4)   | PASS
   -1 |    -1 |        1 |        1 (1)   |        1 (4)   | PASS
  127 |   127 |    16129 |    16129 (1)   |    16129 (4)   | PASS
 -128 |  -128 |    16384 |    16384 (1)   |    16384 (4)   | PASS
 -128 |   127 |   -16256 |   -16256 (1)   |   -16256 (4)   | PASS
  127 |  -128 |   -16256 |   -16256 (1)   |   -16256 (4)   | PASS
 -128 |     1 |     -128 |     -128 (1)   |     -128 (4)   | PASS
  127 |    -1 |     -127 |     -127 (1)   |     -127 (4)   | PASS
   15 |   -10 |     -150 |     -150 (1)   |     -150 (4)   | PASS
  -42 |    37 |    -1554 |    -1554 (1)   |    -1554 (4)   | PASS
   85 |   -86 |    -7310 |    -7310 (1)   |    -7310 (4)   | PASS
------------------------------------------------------------------------
Total Test Cases   : 65,536 (256 x 256 signed 8-bit)
Array Model Errors : 0
Booth Model Errors : 0
Cycle Count Errors : 0
========================================================================
OVERALL GOLDEN MODEL STATUS: PASS
========================================================================
```

> **[Placeholder Gambar 6.1]:** *Screenshot hasil eksekusi terminal `python tb/golden_model.py` yang menampilkan status `OVERALL GOLDEN MODEL STATUS: PASS`.*

## 6.2 Temuan *Bug* RTL Selama Verifikasi Awal dan Perbaikannya

Salah satu kontribusi utama proses verifikasi menyeluruh sebelum masuk ke tahap implementasi FPGA dan ASIC adalah deteksi dini kesalahan desain RTL. Pada pengujian awal terhadap *commit* `7db96c9` di branch `main` menggunakan ModelSim (`vlog -sv` dan `vsim -c`), diperoleh hasil sebagai berikut:

| Modul RTL | Total Kasus Uji | Error Produk (`prod_err`) | Error Siklus (`cyc_err`) | Status Awal |
| :--- | :---: | :---: | :---: | :---: |
| `array_mult_core.sv` | 65.536 | 0 | 0 | **PASS** |
| `booth_mult_core.sv` (sebelum fix) | 65.536 | 64.256 | 0 | **FAIL** |

Analisis pada log kegagalan menunjukkan pola yang konsisten, misalnya `15 × 10 = 172` (seharusnya `150`), `-128 × -128 = 16385` (seharusnya `16384`), dan `-1 × -1 = 3` (seharusnya `1`). Penelusuran lebih lanjut terhadap `src/booth_mult_core.sv` baris 70–75 menemukan akar masalah pada pengirisan bit (*bit-slicing*) keluaran akhir:
- Register akumulator 17-bit diperbarui sebagai `acc <= {a_next[9:0], acc[8:2]}`, di mana bit `acc_next[0]` (`acc[2]`) adalah bit ekstra `Q_-1` yang harus dibuang, sedangkan hasil perkalian 16-bit berada pada `acc_next[16:1]`.
- Pada versi awal, baris 74 menuliskan `product_out <= signed'({a_next[9:1], acc[8:2]});`, yang membuang `a_next[0]` dan secara keliru memasukkan bit `Q_-1` (`acc[2]`) ke LSB `product_out[0]`.
- Setelah dilaporkan kepada Anggota 1 dan diperbaiki pada *commit* `95d14d4` menjadi `product_out <= signed'({a_next[9:0], acc[8:3]});` (10 bit `a_next[9:0]` + 6 bit `acc[8:3]` = 16 bit), seluruh 64.256 kasus yang sebelumnya gagal langsung terselesaikan.

## 6.3 Hasil Verifikasi Akhir *Self-Checking Testbench* (100% `PASS`)

Setelah melakukan sinkronisasi *commit* perbaikan `95d14d4` dari `main` ke branch `feat/verification`, kompilasi dan simulasi ulang dilakukan menggunakan ModelSim Intel FPGA Edition 2020.1 (`vlog -sv src/array_mult_core.sv src/booth_mult_core.sv tb/tb_mult.sv` dan `vsim -c -do "run -all; quit -f" work.tb_mult`). Kompilasi selesai dengan **0 error dan 0 warning**, serta hasil simulasi menunjukkan **100% PASS** pada seluruh 65.536 kasus untuk kedua modul inti:

```text
# ========================================================================
# SELF-CHECKING TESTBENCH: ARRAY MULTIPLIER vs. RADIX-4 BOOTH (8-BIT SIGNED)
# ========================================================================
# [PHASE 1] Directed Corner Cases (Recorded to tb/waveform.vcd)
#   A=   0 | B=   0 | Exp=     0 | Array=     0 (cyc=1) | Booth=     0 (cyc=4) | PASS
#   A=  15 | B=  10 | Exp=   150 | Array=   150 (cyc=1) | Booth=   150 (cyc=4) | PASS
#   A=  15 | B= -10 | Exp=  -150 | Array=  -150 (cyc=1) | Booth=  -150 (cyc=4) | PASS
#   A= -42 | B=  37 | Exp= -1554 | Array= -1554 (cyc=1) | Booth= -1554 (cyc=4) | PASS
#   A=-128 | B=-128 | Exp= 16384 | Array= 16384 (cyc=1) | Booth= 16384 (cyc=4) | PASS
#   A=-128 | B= 127 | Exp=-16256 | Array=-16256 (cyc=1) | Booth=-16256 (cyc=4) | PASS
#   A= 127 | B= 127 | Exp= 16129 | Array= 16129 (cyc=1) | Booth= 16129 (cyc=4) | PASS
#   A=  -1 | B=  -1 | Exp=     1 | Array=     1 (cyc=1) | Booth=     1 (cyc=4) | PASS
# ------------------------------------------------------------------------
# [PHASE 2] Exhaustive Sweep: 256 x 256 = 65,536 Signed Combinations
# ------------------------------------------------------------------------
# SUMMARY (Exhaustive 8-bit Signed):
#   Total Cases Tested    : 65536
#   array_mult_core       : prod_err=0, cyc_err=0 -> PASS
#   booth_mult_core       : prod_err=0, cyc_err=0 -> PASS
# ========================================================================
# OVERALL TESTBENCH STATUS: PASS
# ========================================================================
# ** Note: $finish    : tb/tb_mult.sv(231)
#    Time: 4588106 ns  Iteration: 0  Instance: /tb_mult
# Errors: 0, Warnings: 0
```

Ringkasan hasil verifikasi akhir disajikan pada Tabel 6.1.

**Tabel 6.1 Ringkasan Hasil Verifikasi Fungsional RTL (ModelSim 2020.1)**

| Modul Inti | Metode Uji | Total Kasus | `prod_err` | `cyc_err` | `cycle_cnt` (State `CALC`) | Status |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `array_mult_core` | Exhaustive 8-bit Signed | 65.536 | 0 | 0 | 1 siklus | **PASS** |
| `booth_mult_core` | Exhaustive 8-bit Signed | 65.536 | 0 | 0 | 4 siklus | **PASS** |

> **[Placeholder Gambar 6.2]:** *Screenshot log konsol ModelSim yang menampilkan kompilasi 0 error/0 warning dan status `OVERALL TESTBENCH STATUS: PASS` untuk 65.536 kasus.*

## 6.4 Analisis *Waveform* Transisi FSM (`tb/waveform.vcd`)

Rekaman gelombang `tb/waveform.vcd` membuktikan perilaku sekuensial kedua FSM secara paralel ketika menerima stimulus input yang sama pada periode clock 10 ns (100 MHz). Pengkodean state pada kedua modul mengikuti definisi `typedef enum logic [1:0]`: `2'b00` = `IDLE`, `2'b01` = `LOAD`, `2'b10` = `CALC`, dan `2'b11` = `DONE`.

**Tabel 6.2 Kronologi Transisi State FSM per Siklus Clock (Contoh Kasus `A = 15, B = 10`)**

| Siklus Relatif | Sinyal `start` | `dut_array.state` | `cyc_array` | `done_array` | `dut_booth.state` | `cyc_booth` | `done_booth` | Keterangan |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| $T_0$ | `1` | `IDLE` (`00`) | `0` | `0` | `IDLE` (`00`) | `0` | `0` | Input `a_in=15`, `b_in=10` diberikan; `start` aktif |
| $T_1$ | `0` | `LOAD` (`01`) | `0` | `0` | `LOAD` (`01`) | `0` | `0` | Kedua DUT memuat operan ke register internal |
| $T_2$ | `0` | `CALC` (`10`) | `0 → 1` | `0` | `CALC` (`10`) | `0 → 1` | `0` | Array selesai menghitung (1 siklus); Booth iterasi ke-1 |
| $T_3$ | `0` | `DONE` (`11`) | `1` | `1` | `CALC` (`10`) | `1 → 2` | `0` | `prod_array = 150` valid & `done_array=1`; Booth iterasi ke-2 |
| $T_4$ | `0` | `IDLE` (`00`) | `0` | `0` | `CALC` (`10`) | `2 → 3` | `0` | Array kembali ke `IDLE`; Booth iterasi ke-3 |
| $T_5$ | `0` | `IDLE` (`00`) | `0` | `0` | `CALC` (`10`) | `3 → 4` | `0` | Booth iterasi ke-4 (akhir) & menyimpan `prod_booth = 150` |
| $T_6$ | `0` | `IDLE` (`00`) | `0` | `0` | `DONE` (`11`) | `4` | `1` | `prod_booth = 150` valid & `done_booth=1` |
| $T_7$ | `0` | `IDLE` (`00`) | `0` | `0` | `IDLE` (`00`) | `0` | `0` | Booth kembali ke `IDLE`; siap transaksi berikutnya |

Dari analisis *waveform* pada Tabel 6.2 dapat disimpulkan tiga hal utama:
1. **Kepatuhan FSM 4-State:** Kedua modul melewati seluruh 4 state secara deterministik (`IDLE` → `LOAD` → `CALC` → `DONE` → `IDLE`) tanpa adanya state ilegal maupun *glitch* pada sinyal `done`.
2. **Perbedaan Latensi Komputasi:** Pada fase `CALC`, `array_mult_core` hanya memerlukan **1 siklus clock** (total 3 siklus dari `start` hingga `done` aktif), sedangkan `booth_mult_core` memerlukan **4 siklus clock** (total 6 siklus dari `start` hingga `done` aktif).
3. **Kesetaraan Hasil Akhir:** Meskipun memiliki latensi berbeda, nilai `prod_array` dan `prod_booth` saat sinyal `done` masing-masing aktif adalah 100% identik untuk seluruh kombinasi positif, negatif, nol, maupun batas ekstrem `-128 × -128 = 16384`.

> **[Placeholder Gambar 6.3]:** *Screenshot `tb/waveform.vcd` (dibuka di GTKWave atau ModelSim Wave) yang menampilkan sinyal `clk`, `rst_n`, `start`, `a_in`, `b_in`, `dut_array.state`, `cyc_array`, `done_array`, `prod_array`, `dut_booth.state`, `cyc_booth`, `done_booth`, dan `prod_booth` pada salah satu kasus uji (misal `15 × -10 = -150` atau `-128 × -128 = 16384`).*
