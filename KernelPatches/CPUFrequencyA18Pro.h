// KernelPatches/CPUFrequencyA18Pro.h
// A18 Pro CPU Frequency Register Definitions (iPhone 16 Pro)

#ifndef CPUFREQUENCY_A18PRO_H
#define CPUFREQUENCY_A18PRO_H

// A18 Pro (iPhone 16 Pro/Pro Max)
#define CPU_FREQ_BASE_A18PRO 0xFFFFFFF01E600000
#define GPU_FREQ_BASE_A18PRO 0xFFFFFFF01EA00000

// Frequency levels for A18 Pro (GHz)
#define FREQ_MIN_A18PRO 0x000  // 500 MHz
#define FREQ_NORMAL_A18PRO 0x100  // 2.8 GHz
#define FREQ_HIGH_A18PRO 0x200  // 3.4 GHz
#define FREQ_MAX_A18PRO 0x300  // 3.50 GHz (aggressive within thermal limits)

// Register offsets for thermal throttle
#define THROTTLE_REG_A18PRO 0x1000
#define THROTTLE_DISABLE_A18PRO 0x0

// GPU frequencies for A18 Pro (MHz)
#define GPU_FREQ_MIN_A18PRO 200
#define GPU_FREQ_NORMAL_A18PRO 1600
#define GPU_FREQ_MAX_A18PRO 2800

#endif
