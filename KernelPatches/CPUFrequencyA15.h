// KernelPatches/CPUFrequencyA15.h
// A15 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A15_H
#define CPUFREQUENCY_A15_H

// A15 Bionic (iPhone 13/13 Pro)
#define CPU_FREQ_BASE_A15 0xFFFFFFF01E500000
#define GPU_FREQ_BASE_A15 0xFFFFFFF01E900000

// Frequency levels for A15 (GHz)
#define FREQ_MIN_A15 0x000  // 400 MHz
#define FREQ_NORMAL_A15 0x100  // 1.8 GHz
#define FREQ_HIGH_A15 0x200  // 2.8 GHz
#define FREQ_MAX_A15 0x300  // 3.23 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A15 0x1000
#define THROTTLE_DISABLE_A15 0x0

// GPU frequencies for A15 (MHz)
#define GPU_FREQ_MIN_A15 300
#define GPU_FREQ_NORMAL_A15 900
#define GPU_FREQ_MAX_A15 1700

#endif
