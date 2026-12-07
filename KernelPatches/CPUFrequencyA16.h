// KernelPatches/CPUFrequencyA16.h
// A16 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A16_H
#define CPUFREQUENCY_A16_H

// A16 Bionic (iPhone 14 Pro)
#define CPU_FREQ_BASE_A16 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A16 0xFFFFFFF01EA00000

// Frequency levels for A16 (GHz)
#define FREQ_MIN_A16 0x000  // 400 MHz
#define FREQ_NORMAL_A16 0x100  // 1.9 GHz
#define FREQ_HIGH_A16 0x200  // 2.9 GHz
#define FREQ_MAX_A16 0x300  // 3.46 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A16 0x1000
#define THROTTLE_DISABLE_A16 0x0

// GPU frequencies for A16 (MHz)
#define GPU_FREQ_MIN_A16 300
#define GPU_FREQ_NORMAL_A16 1000
#define GPU_FREQ_MAX_A16 2400

#endif
