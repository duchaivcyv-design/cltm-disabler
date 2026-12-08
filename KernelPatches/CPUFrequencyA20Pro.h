// KernelPatches/CPUFrequencyA20Pro.h
// A20 Pro CPU Frequency Register Definitions (iPhone 18 Pro)

#ifndef CPUFREQUENCY_A20PRO_H
#define CPUFREQUENCY_A20PRO_H

// A20 Pro (iPhone 18 Pro/Pro Max)
#define CPU_FREQ_BASE_A20PRO 0xFFFFFFF01E700000
#define GPU_FREQ_BASE_A20PRO 0xFFFFFFF01EA00000

// Frequency levels for A20 Pro (GHz)
#define FREQ_MIN_A20PRO 0x000  // 500 MHz
#define FREQ_NORMAL_A20PRO 0x100  // 2.8 GHz
#define FREQ_HIGH_A20PRO 0x200  // 3.4 GHz
#define FREQ_MAX_A20PRO 0x300  // 3.75 GHz (top tier)

// Register offsets for thermal throttle
#define THROTTLE_REG_A20PRO 0x1000
#define THROTTLE_DISABLE_A20PRO 0x0

// GPU frequencies for A20 Pro (MHz)
#define GPU_FREQ_MIN_A20PRO 200
#define GPU_FREQ_NORMAL_A20PRO 1900
#define GPU_FREQ_MAX_A20PRO 3100

#endif
