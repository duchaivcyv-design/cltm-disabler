// KernelPatches/CPUFrequencyA20.h
// A20 CPU Frequency Register Definitions (iPhone 18/18 Pro)

#ifndef CPUFREQUENCY_A20_H
#define CPUFREQUENCY_A20_H

// GPU base address for A20 (same register block as A18)
#define GPU_FREQ_BASE_A20 0xFFFFFFF01EA00000

// Frequency levels for A20 (GHz)
#define FREQ_MIN_A20 0x000   // 500 MHz
#define FREQ_NORMAL_A20 0x100 // 2.8 GHz
#define FREQ_HIGH_A20 0x200   // 3.4 GHz
#define FREQ_MAX_A20 0x300    // 3.70 GHz (A20 improved)
#define FREQ_MAX_A20_PRO 0x310  // 3.75 GHz (A20 Pro max)

// Throttle control
#define THROTTLE_REG_A20 0x1000
#define THROTTLE_DISABLE_A20 0x0

// GPU frequencies for A20 (MHz)
#define GPU_FREQ_MIN_A20 250
#define GPU_FREQ_NORMAL_A20 1600
#define GPU_FREQ_MAX_A20 3000
#define GPU_FREQ_MAX_A20_PRO 3100

#endif
