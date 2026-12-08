// KernelPatches/CPUFrequencyA8.h
// A8 CPU Frequency Register Definitions (iPhone 6)

#ifndef CPUFREQUENCY_A8_H
#define CPUFREQUENCY_A8_H

// A8 (iPhone 6)
#define CPU_FREQ_BASE_A8 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A8 0xFFFFFFF01EA00000

// Frequency levels for A8 (GHz)
#define FREQ_MIN_A8 0x000  // 400 MHz
#define FREQ_NORMAL_A8 0x100  // 1.4 GHz
#define FREQ_HIGH_A8 0x200  // 1.4 GHz
#define FREQ_MAX_A8 0x300  // 1.4 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A8 0x1000
#define THROTTLE_DISABLE_A8 0x0

// GPU frequencies for A8 (MHz)
#define GPU_FREQ_MIN_A8 100
#define GPU_FREQ_NORMAL_A8 300
#define GPU_FREQ_MAX_A8 450

#endif
