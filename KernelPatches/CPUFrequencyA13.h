// KernelPatches/CPUFrequencyA13.h
// A13 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A13_H
#define CPUFREQUENCY_A13_H

// A13 Bionic (iPhone 11/11 Pro)
#define CPU_FREQ_BASE_A13 0xFFFFFFF01E400000
#define GPU_FREQ_BASE_A13 0xFFFFFFF01E800000

// Frequency levels for A13 (GHz)
#define FREQ_MIN_A13 0x000  // 400 MHz
#define FREQ_NORMAL_A13 0x100  // 1.5 GHz
#define FREQ_HIGH_A13 0x200  // 2.2 GHz
#define FREQ_MAX_A13 0x300  // 2.65 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A13 0x1000
#define THROTTLE_DISABLE_A13 0x0

// GPU frequencies for A13 (MHz)
#define GPU_FREQ_MIN_A13 300
#define GPU_FREQ_NORMAL_A13 750
#define GPU_FREQ_MAX_A13 1300

#endif
