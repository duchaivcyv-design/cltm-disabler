// KernelPatches/CPUFrequencyA10.h
// A10 Fusion CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A10_H
#define CPUFREQUENCY_A10_H

// A10 Fusion (iPhone 7/7 Plus)
#define CPU_FREQ_BASE_A10 0xFFFFFFF01E100000
#define GPU_FREQ_BASE_A10 0xFFFFFFF01E500000

// Frequency levels for A10 (GHz)
#define FREQ_MIN_A10 0x000  // 400 MHz
#define FREQ_NORMAL_A10 0x100  // 1.2 GHz
#define FREQ_HIGH_A10 0x200  // 1.9 GHz
#define FREQ_MAX_A10 0x300  // 2.34 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A10 0x1000
#define THROTTLE_DISABLE_A10 0x0

// GPU frequencies for A10 (MHz)
#define GPU_FREQ_MIN_A10 300
#define GPU_FREQ_NORMAL_A10 600
#define GPU_FREQ_MAX_A10 1000

#endif
