// KernelPatches/CPUFrequencyA7.h
// A7 CPU Frequency Register Definitions (iPhone 5s)

#ifndef CPUFREQUENCY_A7_H
#define CPUFREQUENCY_A7_H

// A7 (iPhone 5s)
#define CPU_FREQ_BASE_A7 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A7 0xFFFFFFF01EA00000

// Frequency levels for A7 (GHz)
#define FREQ_MIN_A7 0x000  // 266 MHz
#define FREQ_NORMAL_A7 0x100  // 1.3 GHz
#define FREQ_HIGH_A7 0x200  // 1.3 GHz (capped)
#define FREQ_MAX_A7 0x300  // 1.3 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A7 0x1000
#define THROTTLE_DISABLE_A7 0x0

// GPU frequencies for A7 (MHz)
#define GPU_FREQ_MIN_A7 50
#define GPU_FREQ_NORMAL_A7 150
#define GPU_FREQ_MAX_A7 250

#endif
