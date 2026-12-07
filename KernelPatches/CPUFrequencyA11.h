// KernelPatches/CPUFrequencyA11.h
// A11 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A11_H
#define CPUFREQUENCY_A11_H

// A11 Bionic (iPhone 8/8 Plus/X)
#define CPU_FREQ_BASE_A11 0xFFFFFFF01E200000
#define GPU_FREQ_BASE_A11 0xFFFFFFF01E600000

// Frequency levels for A11 (GHz)
#define FREQ_MIN_A11 0x000  // 400 MHz
#define FREQ_NORMAL_A11 0x100  // 1.4 GHz
#define FREQ_HIGH_A11 0x200  // 2.0 GHz
#define FREQ_MAX_A11 0x300  // 2.39 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A11 0x1000
#define THROTTLE_DISABLE_A11 0x0

// GPU frequencies for A11 (MHz)
#define GPU_FREQ_MIN_A11 300
#define GPU_FREQ_NORMAL_A11 650
#define GPU_FREQ_MAX_A11 1100

#endif
