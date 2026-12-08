// KernelPatches/CPUFrequencyA17Pro.h
// A17 Pro CPU Frequency Register Definitions (iPhone 15 Pro)

#ifndef CPUFREQUENCY_A17PRO_H
#define CPUFREQUENCY_A17PRO_H

// A17 Pro (iPhone 15 Pro/Pro Max)
#define CPU_FREQ_BASE_A17PRO 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A17PRO 0xFFFFFFF01EA00000

// Frequency levels for A17 Pro (GHz)
#define FREQ_MIN_A17PRO 0x000  // 500 MHz
#define FREQ_NORMAL_A17PRO 0x100  // 2.4 GHz
#define FREQ_HIGH_A17PRO 0x200  // 3.0 GHz
#define FREQ_MAX_A17PRO 0x300  // 3.78 GHz

// Register offsets for thermal throttle
#define THROTTLE_REG_A17PRO 0x1000
#define THROTTLE_DISABLE_A17PRO 0x0

// GPU frequencies for A17 Pro (MHz)
#define GPU_FREQ_MIN_A17PRO 200
#define GPU_FREQ_NORMAL_A17PRO 1200
#define GPU_FREQ_MAX_A17PRO 2400

#endif
