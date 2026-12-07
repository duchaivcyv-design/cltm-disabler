// KernelPatches/CPUFrequencyA12.h
// A12 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A12_H
#define CPUFREQUENCY_A12_H

// A12 Bionic (iPhone XS/XS Max/XR)
#define CPU_FREQ_BASE_A12 0xFFFFFFF01E300000
#define GPU_FREQ_BASE_A12 0xFFFFFFF01E700000

// Frequency levels for A12 (GHz)
#define FREQ_MIN_A12 0x000  // 400 MHz
#define FREQ_NORMAL_A12 0x100  // 1.6 GHz
#define FREQ_HIGH_A12 0x200  // 2.3 GHz
#define FREQ_MAX_A12 0x300  // 2.49 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A12 0x1000
#define THROTTLE_DISABLE_A12 0x0

// GPU frequencies for A12 (MHz)
#define GPU_FREQ_MIN_A12 300
#define GPU_FREQ_NORMAL_A12 700
#define GPU_FREQ_MAX_A12 1200

#endif
