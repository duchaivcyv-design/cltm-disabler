// KernelPatches/CPUFrequencyA19Pro.h
// A19 Pro CPU Frequency Register Definitions (iPhone 17 Pro)

#ifndef CPUFREQUENCY_A19PRO_H
#define CPUFREQUENCY_A19PRO_H

// A19 Pro (iPhone 17 Pro/Pro Max)
#define CPU_FREQ_BASE_A19PRO 0xFFFFFFF01E650000
#define GPU_FREQ_BASE_A19PRO 0xFFFFFFF01EA50000

// Frequency levels for A19 Pro (GHz)
#define FREQ_MIN_A19PRO 0x000  // 500 MHz
#define FREQ_NORMAL_A19PRO 0x100  // 2.8 GHz
#define FREQ_HIGH_A19PRO 0x200  // 3.4 GHz
#define FREQ_MAX_A19PRO 0x300  // 3.70 GHz (improved from A18 Pro)

// Register offsets for thermal throttle
#define THROTTLE_REG_A19PRO 0x1000
#define THROTTLE_DISABLE_A19PRO 0x0

// GPU frequencies for A19 Pro (MHz)
#define GPU_FREQ_MIN_A19PRO 200
#define GPU_FREQ_NORMAL_A19PRO 1800
#define GPU_FREQ_MAX_A19PRO 3000

#endif
