// KernelPatches/CPUFrequencyA18.h
// A18 CPU Frequency Register Definitions (iPhone 16)

#ifndef CPUFREQUENCY_A18_H
#define CPUFREQUENCY_A18_H

// A18 (iPhone 16)
#define CPU_FREQ_BASE_A18 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A18 0xFFFFFFF01EA00000

// Frequency levels for A18 (GHz)
#define FREQ_MIN_A18 0x000  // 500 MHz
#define FREQ_NORMAL_A18 0x100  // 2.6 GHz
#define FREQ_HIGH_A18 0x200  // 3.2 GHz
#define FREQ_MAX_A18 0x300  // 3.50 GHz (aggressive within thermal limits)

// Register offsets for thermal throttle
#define THROTTLE_REG_A18 0x1000
#define THROTTLE_DISABLE_A18 0x0

// GPU frequencies for A18 (MHz)
#define GPU_FREQ_MIN_A18 200
#define GPU_FREQ_NORMAL_A18 1500
#define GPU_FREQ_MAX_A18 2800

#endif
