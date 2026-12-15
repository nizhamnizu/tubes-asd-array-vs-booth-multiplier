# Array vs Booth Multiplier — FPGA & ASIC Results

## 1. FPGA Implementation (Quartus Prime Lite)

### Experimental Setup
- FPGA Family: Cyclone V
- Device: 5CSEMA6F31C6
- Tool: Quartus Prime Lite 25.1
- Clock constraint: 20 ns (50 MHz)
- Timing model: Slow 1100mV 85C and Slow 1100mV 0C
- Array and Booth were synthesized and fitted as separate projects.
- Each design uses its own measurement wrapper.

### FPGA Resource and Timing Comparison

| Metric | Array Multiplier | Booth Multiplier |
|---|---:|---:|
| Logic utilization (ALMs) | 137 | 54 |
| Total registers | 41 | 54 |
| RAM blocks | 0 | 0 |
| DSP blocks | 0 | 0 |
| Fmax (Slow 85C) | 62.70 MHz | 217.72 MHz |
| Fmax (Slow 0C) | 61.17 MHz | 218.29 MHz |
| Setup slack (Slow 85C) | 4.052 ns | 15.407 ns |
| Setup slack (Slow 0C) | 3.653 ns | 15.419 ns |
| TNS (Slow 85C) | 0.000 ns | 0.000 ns |

### FPGA Analysis
The Booth implementation uses fewer ALMs than the Array implementation:
- Array: 137 ALMs
- Booth: 54 ALMs
- Booth uses approximately 60.6% fewer ALMs.

The Booth implementation uses 13 more registers than Array.

The reported Fmax of Booth is approximately 3.47 times higher than Array under the Slow 1100mV 85C timing model.

These Fmax values are Quartus timing estimates for the analyzed register-to-register paths. They are not a guarantee of complete board-level operation at those frequencies.

The measurement projects do not include physical pin assignments. They are intended for resource and timing comparison, not direct FPGA board programming.

## 2. ASIC Implementation (LibreLane / Sky130)

### ASIC Results

| Metric | Array Multiplier | Booth Multiplier |
|---|---:|---:|
| Core area | 8635.78 um^2 | 6794.02 um^2 |
| Standard cells | 614 | 506 |
| Standard-cell area | 5768.03 um^2 | 4863.41 um^2 |
| Power | 0.259027 mW | 0.285957 mW |
| Worst setup slack | 5.408338 ns | 9.508835 ns |
| DRC | Passed | Passed |
| LVS | Passed | Passed |
| Antenna | Passed | Passed |

### ASIC Analysis
The Booth implementation has approximately 21.3% smaller core area and uses 108 fewer standard cells than Array.

The reported power for Booth is approximately 10.4% higher than Array. Therefore, the smaller area does not imply lower power in this implementation.

Both implementations completed the LibreLane flow with DRC, LVS, and antenna checks passing.

## 3. Overall Conclusion

In the measured Cyclone V FPGA implementation, Booth provides lower ALM utilization and higher reported Fmax, while requiring more registers.

In the Sky130 ASIC implementation, Booth provides a smaller core area and fewer standard cells, but its reported power is higher.

These results suggest that Booth is more area-efficient in both measured implementations. However, the trade-off in register usage and power should also be considered.

FPGA and ASIC metrics come from different technologies and implementation flows. Their area and resource values should not be compared directly.
