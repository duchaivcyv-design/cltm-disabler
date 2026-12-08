// KernelPatches/CPUFrequencyA19.h
// A19 CPU Frequency Register Definitions (iPhone 17)

#ifndef CPUFREQUENCY_A19_H
#define CPUFREQUENCY_A19_H

// A19 (iPhone 17/17 Plus)
#define CPU_FREQ_BASE_A19 0xFFFFFFF01E650000
#define GPU_FREQ_BASE_A19 0xFFFFFFF01EA50000

// Frequency levels for A19 (GHz)
#define FREQ_MIN_A19 0x000  // 500 MHz
#define FREQ_NORMAL_A19 0x100  // 2.8 GHz
#define FREQ_HIGH_A19 0x200  // 3.4 GHz
#define FREQ_MAX_A19 0x300  // 3.65 GHz (improved from A18)

// Register offsets for thermal throttle
#define THROTTLE_REG_A19 0x1000
#define THROTTLE_DISABLE_A19 0x0

// GPU frequencies for A19 (MHz)
#define GPU_FREQ_MIN_A19 200
#define GPU_FREQ_NORMAL_A19 1700
#define GPU_FREQ_MAX_A19 2950

#endif
