// KernelPatches/CPUFrequencyA9.h
// A9 CPU Frequency Register Definitions (iPhone 6s)

#ifndef CPUFREQUENCY_A9_H
#define CPUFREQUENCY_A9_H

// A9 (iPhone 6s)
#define CPU_FREQ_BASE_A9 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A9 0xFFFFFFF01EA00000

// Frequency levels for A9 (GHz)
#define FREQ_MIN_A9 0x000  // 400 MHz
#define FREQ_NORMAL_A9 0x100  // 1.85 GHz
#define FREQ_HIGH_A9 0x200  // 1.85 GHz
#define FREQ_MAX_A9 0x300  // 1.85 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A9 0x1000
#define THROTTLE_DISABLE_A9 0x0

// GPU frequencies for A9 (MHz)
#define GPU_FREQ_MIN_A9 100
#define GPU_FREQ_NORMAL_A9 450
#define GPU_FREQ_MAX_A9 600

#endif
