// KernelPatches/CPUFrequencyA14.h
// A14 Bionic CPU Frequency Register Definitions

#ifndef CPUFREQUENCY_A14_H
#define CPUFREQUENCY_A14_H

// A14 Bionic (iPhone 12/12 mini)
#define CPU_FREQ_BASE_A14 0xFFFFFFF01E4A0000
#define GPU_FREQ_BASE_A14 0xFFFFFFF01E8A0000

// Frequency levels for A14 (GHz)
#define FREQ_MIN_A14 0x000  // 400 MHz
#define FREQ_NORMAL_A14 0x100  // 1.6 GHz
#define FREQ_HIGH_A14 0x200  // 2.4 GHz
#define FREQ_MAX_A14 0x300  // 2.99 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A14 0x1000
#define THROTTLE_DISABLE_A14 0x0

// GPU frequencies for A14 (MHz)
#define GPU_FREQ_MIN_A14 300
#define GPU_FREQ_NORMAL_A14 800
#define GPU_FREQ_MAX_A14 1600

#endif
