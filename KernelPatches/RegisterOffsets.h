// KernelPatches/RegisterOffsets.h
// CPU/GPU Register Offsets by Chip Model

#ifndef REGISTER_OFFSETS_H
#define REGISTER_OFFSETS_H

#include <sys/sysctl.h>
#include <string.h>

// Detect CPU model
typedef enum {
    CHIP_UNKNOWN = 0,
    CHIP_A10 = 1,       // iPhone 7/7 Plus
    CHIP_A11 = 2,       // iPhone 8/8+/X
    CHIP_A12 = 3,       // iPhone XS/XS Max/XR
    CHIP_A13 = 4,       // iPhone 11/11 Pro
    CHIP_A14 = 5,       // iPhone 12/12 mini
    CHIP_A15 = 6,       // iPhone 13/13 mini
    CHIP_A15_PRO = 7,   // iPhone 13 Pro/Pro Max
    CHIP_A16 = 8,       // iPhone 14 Pro/Pro Max
} ChipModel;

// Get actual chip model from device
static ChipModel detect_chip(void) {
    char model[256];
    size_t len = sizeof(model);
    
    if (sysctlbyname("hw.machine", model, &len, NULL, 0) == 0) {
        // A10 - iPhone 7/7 Plus
        if (strstr(model, "iPhone9,1") || strstr(model, "iPhone9,3")) {
            return CHIP_A10;
        }
        
        // A11 - iPhone 8/8+/X
        if (strstr(model, "iPhone10,1") || strstr(model, "iPhone10,2") || 
            strstr(model, "iPhone10,3") || strstr(model, "iPhone10,6")) {
            return CHIP_A11;
        }
        
        // A12 - iPhone XS/XS Max/XR
        if (strstr(model, "iPhone11,1") || strstr(model, "iPhone11,2") || 
            strstr(model, "iPhone11,4") || strstr(model, "iPhone11,6") ||
            strstr(model, "iPhone11,8")) {
            return CHIP_A12;
        }
        
        // A13 - iPhone 11/11 Pro
        if (strstr(model, "iPhone12,1") || strstr(model, "iPhone12,3") || 
            strstr(model, "iPhone12,5")) {
            return CHIP_A13;
        }
        
        // A14 - iPhone 12/12 mini
        if (strstr(model, "iPhone13,1") || strstr(model, "iPhone13,2")) {
            return CHIP_A14;
        }
        
        // A15 - iPhone 13/13 mini
        if (strstr(model, "iPhone14,2") || strstr(model, "iPhone14,3")) {
            return CHIP_A15;
        }
        
        // A15 Pro - iPhone 13 Pro/Pro Max
        if (strstr(model, "iPhone14,5") || strstr(model, "iPhone14,6")) {
            return CHIP_A15_PRO;
        }
        
        // A16 - iPhone 14 Pro/Pro Max
        if (strstr(model, "iPhone15,1") || strstr(model, "iPhone15,2")) {
            return CHIP_A16;
        }
    }
    
    return CHIP_UNKNOWN;
}

// Get CPU frequency register base for chip
static uint64_t get_cpu_freq_base(ChipModel chip) {
    switch (chip) {
        case CHIP_A10:      return 0xFFFFFFF01E100000;
        case CHIP_A11:      return 0xFFFFFFF01E200000;
        case CHIP_A12:      return 0xFFFFFFF01E300000;
        case CHIP_A13:      return 0xFFFFFFF01E400000;
        case CHIP_A14:      return 0xFFFFFFF01E4A0000;
        case CHIP_A15:      return 0xFFFFFFF01E500000;
        case CHIP_A15_PRO:  return 0xFFFFFFF01E500000;
        case CHIP_A16:      return 0xFFFFFFF01E600000;
        default:            return 0x0;
    }
}

// Get GPU frequency register base for chip
static uint64_t get_gpu_freq_base(ChipModel chip) {
    switch (chip) {
        case CHIP_A10:      return 0xFFFFFFF01E500000;
        case CHIP_A11:      return 0xFFFFFFF01E600000;
        case CHIP_A12:      return 0xFFFFFFF01E700000;
        case CHIP_A13:      return 0xFFFFFFF01E800000;
        case CHIP_A14:      return 0xFFFFFFF01E8A0000;
        case CHIP_A15:      return 0xFFFFFFF01E900000;
        case CHIP_A15_PRO:  return 0xFFFFFFF01E900000;
        case CHIP_A16:      return 0xFFFFFFF01EA00000;
        default:            return 0x0;
    }
}

// Get max CPU frequency for chip (GHz)
static uint32_t get_cpu_max_freq(ChipModel chip) {
    switch (chip) {
        case CHIP_A10:      return 2340;  // 2.34 GHz
        case CHIP_A11:      return 2390;  // 2.39 GHz
        case CHIP_A12:      return 2490;  // 2.49 GHz
        case CHIP_A13:      return 2650;  // 2.65 GHz
        case CHIP_A14:      return 2990;  // 2.99 GHz
        case CHIP_A15:      return 3230;  // 3.23 GHz
        case CHIP_A15_PRO:  return 3230;  // 3.23 GHz
        case CHIP_A16:      return 3460;  // 3.46 GHz
        default:            return 0;
    }
}

// Get max GPU frequency for chip (MHz)
static uint32_t get_gpu_max_freq(ChipModel chip) {
    switch (chip) {
        case CHIP_A10:      return 1000;  // 1000 MHz
        case CHIP_A11:      return 1100;  // 1100 MHz
        case CHIP_A12:      return 1200;  // 1200 MHz
        case CHIP_A13:      return 1300;  // 1300 MHz
        case CHIP_A14:      return 1600;  // 1600 MHz
        case CHIP_A15:      return 1700;  // 1700 MHz
        case CHIP_A15_PRO:  return 1700;  // 1700 MHz
        case CHIP_A16:      return 2400;  // 2400 MHz
        default:            return 0;
    }
}

#endif
