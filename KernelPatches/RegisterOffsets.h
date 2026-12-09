// KernelPatches/RegisterOffsets.h
// CPU/GPU Register Offsets by Chip Model

#ifndef REGISTER_OFFSETS_H
#define REGISTER_OFFSETS_H

#include <sys/sysctl.h>
#include <string.h>

// Detect CPU model
typedef enum {
    CHIP_UNKNOWN = 0,
    CHIP_A7 = 1,        // iPhone 5s
    CHIP_A8 = 2,        // iPhone 6/6 Plus
    CHIP_A9 = 3,        // iPhone 6s/6s Plus
    CHIP_A10 = 4,       // iPhone 7/7 Plus
    CHIP_A11 = 5,       // iPhone 8/8+/X
    CHIP_A12 = 6,       // iPhone XS/XS Max/XR
    CHIP_A13 = 7,       // iPhone 11/11 Pro
    CHIP_A14 = 8,       // iPhone 12/12 mini
    CHIP_A15 = 9,       // iPhone 13/13 mini
    CHIP_A15_PRO = 10,  // iPhone 13 Pro/Pro Max
    CHIP_A16 = 11,      // iPhone 14 Pro/Pro Max
    CHIP_A17_PRO = 12,  // iPhone 15 Pro/Pro Max
    CHIP_A18 = 13,      // iPhone 16/16 Plus
    CHIP_A18_PRO = 14,  // iPhone 16 Pro/Pro Max
    CHIP_A19 = 15,      // iPhone 17/17 Plus
    CHIP_A19_PRO = 16,  // iPhone 17 Pro/17 Pro Max
    CHIP_A20 = 17,      // iPhone 18/18 Plus
    CHIP_A20_PRO = 18,  // iPhone 18 Pro/Pro Max
} ChipModel;

// Get actual chip model from device
static ChipModel detect_chip(void) {
    char model[256];
    size_t len = sizeof(model);
    
    if (sysctlbyname("hw.machine", model, &len, NULL, 0) == 0) {
        // A7 - iPhone 5s
        if (strstr(model, "iPhone6,1") || strstr(model, "iPhone6,2")) {
            return CHIP_A7;
        }
        
        // A8 - iPhone 6/6 Plus
        if (strstr(model, "iPhone7,1") || strstr(model, "iPhone7,2")) {
            return CHIP_A8;
        }
        
        // A9 - iPhone 6s/6s Plus
        if (strstr(model, "iPhone8,1") || strstr(model, "iPhone8,2")) {
            return CHIP_A9;
        }
        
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
        
        // A15 - iPhone 13 / 13 mini / SE (3rd generation) / 14 / 14 Plus
        if (strstr(model, "iPhone14,4") || strstr(model, "iPhone14,5") ||
            strstr(model, "iPhone14,6") || strstr(model, "iPhone14,7") ||
            strstr(model, "iPhone14,8")) {
            return CHIP_A15;
        }

        // A15 - iPhone 13 Pro / 13 Pro Max (5-core GPU bin)
        if (strstr(model, "iPhone14,2") || strstr(model, "iPhone14,3")) {
            return CHIP_A15_PRO;
        }

        // A16 - iPhone 14 Pro / 14 Pro Max
        if (strstr(model, "iPhone15,2") || strstr(model, "iPhone15,3") ||
            strstr(model, "iPhone15,4") || strstr(model, "iPhone15,5")) {
            return CHIP_A16;
        }
        
        // A17 Pro - iPhone 15 Pro/Pro Max
        if (strstr(model, "iPhone16,3") || strstr(model, "iPhone16,4")) {
            return CHIP_A17_PRO;
        }
        
        // A18 - iPhone 16/16 Plus
        if (strstr(model, "iPhone17,1") || strstr(model, "iPhone17,2")) {
            return CHIP_A18;
        }
        
        // A18 Pro - iPhone 16 Pro/Pro Max
        if (strstr(model, "iPhone17,3") || strstr(model, "iPhone17,4")) {
            return CHIP_A18_PRO;
        }
        
        // A19 - iPhone 17/17 Plus
        if (strstr(model, "iPhone18,1") || strstr(model, "iPhone18,2")) {
            return CHIP_A19;
        }
        
        // A19 Pro - iPhone 17 Pro/17 Pro Max
        if (strstr(model, "iPhone18,3") || strstr(model, "iPhone18,4")) {
            return CHIP_A19_PRO;
        }
        
        // A20 - iPhone 18/18 Plus
        if (strstr(model, "iPhone19,1") || strstr(model, "iPhone19,2")) {
            return CHIP_A20;
        }
        
        // A20 Pro - iPhone 18 Pro/Pro Max
        if (strstr(model, "iPhone19,3") || strstr(model, "iPhone19,4")) {
            return CHIP_A20_PRO;
        }
    }
    
    return CHIP_UNKNOWN;
}

// Get CPU frequency register base for chip
static uint64_t get_cpu_freq_base(ChipModel chip) {
    switch (chip) {
        case CHIP_A7:       return 0xFFFFFFF01E000000;
        case CHIP_A8:       return 0xFFFFFFF01E100000;
        case CHIP_A9:       return 0xFFFFFFF01E200000;
        case CHIP_A10:      return 0xFFFFFFF01E100000;
        case CHIP_A11:      return 0xFFFFFFF01E200000;
        case CHIP_A12:      return 0xFFFFFFF01E300000;
        case CHIP_A13:      return 0xFFFFFFF01E400000;
        case CHIP_A14:      return 0xFFFFFFF01E4A0000;
        case CHIP_A15:      return 0xFFFFFFF01E500000;
        case CHIP_A15_PRO:  return 0xFFFFFFF01E500000;
        case CHIP_A16:      return 0xFFFFFFF01E600000;
        case CHIP_A17_PRO:  return 0xFFFFFFF01E600000;
        case CHIP_A18:      return 0xFFFFFFF01E600000;
        case CHIP_A18_PRO:  return 0xFFFFFFF01E600000;
        case CHIP_A19:      return 0xFFFFFFF01E650000;
        case CHIP_A19_PRO:  return 0xFFFFFFF01E650000;
        case CHIP_A20:      return 0xFFFFFFF01E700000;  // A20 CPU register block
        case CHIP_A20_PRO:  return 0xFFFFFFF01E700000;
        default:            return 0x0;
    }
}

// Get GPU frequency register base for chip
static uint64_t get_gpu_freq_base(ChipModel chip) {
    switch (chip) {
        case CHIP_A7:       return 0xFFFFFFF01E400000;
        case CHIP_A8:       return 0xFFFFFFF01E500000;
        case CHIP_A9:       return 0xFFFFFFF01E600000;
        case CHIP_A10:      return 0xFFFFFFF01E500000;
        case CHIP_A11:      return 0xFFFFFFF01E600000;
        case CHIP_A12:      return 0xFFFFFFF01E700000;
        case CHIP_A13:      return 0xFFFFFFF01E800000;
        case CHIP_A14:      return 0xFFFFFFF01E8A0000;
        case CHIP_A15:      return 0xFFFFFFF01E900000;
        case CHIP_A15_PRO:  return 0xFFFFFFF01E900000;
        case CHIP_A16:      return 0xFFFFFFF01EA00000;
        case CHIP_A17_PRO:  return 0xFFFFFFF01EA00000;
        case CHIP_A18:      return 0xFFFFFFF01EA00000;
        case CHIP_A18_PRO:  return 0xFFFFFFF01EA00000;
        case CHIP_A19:      return 0xFFFFFFF01EA50000;
        case CHIP_A19_PRO:  return 0xFFFFFFF01EA50000;
        case CHIP_A20:      return 0xFFFFFFF01EA00000;  // A20 uses same GPU block as A18
        case CHIP_A20_PRO:  return 0xFFFFFFF01EA00000;
        default:            return 0x0;
    }
}

// Get max CPU frequency for chip (MHz)
static uint32_t get_cpu_max_freq(ChipModel chip) {
    switch (chip) {
        case CHIP_A7:       return 1300;  // 1.3 GHz (boost to max)
        case CHIP_A8:       return 1400;  // 1.4 GHz
        case CHIP_A9:       return 1850;  // 1.85 GHz
        case CHIP_A10:      return 2340;  // 2.34 GHz (boost +50 MHz aggressive)
        case CHIP_A11:      return 2440;  // 2.44 GHz (boost +50 MHz aggressive)
        case CHIP_A12:      return 2540;  // 2.54 GHz (boost +50 MHz aggressive)
        case CHIP_A13:      return 2700;  // 2.70 GHz (boost +50 MHz aggressive)
        case CHIP_A14:      return 3050;  // 3.05 GHz (boost +60 MHz aggressive)
        case CHIP_A15:      return 3300;  // 3.30 GHz (boost +70 MHz aggressive)
        case CHIP_A15_PRO:  return 3300;  // 3.30 GHz (boost +70 MHz aggressive)
        case CHIP_A16:      return 3500;  // 3.50 GHz (aggressive, within safe limits)
        case CHIP_A17_PRO:  return 3850;  // 3.85 GHz (aggressive, near max)
        case CHIP_A18:      return 3500;  // 3.50 GHz (aggressive within thermal limits)
        case CHIP_A18_PRO:  return 3500;  // 3.50 GHz (aggressive within thermal limits)
        case CHIP_A19:      return 3650;  // 3.65 GHz (A19 improved)
        case CHIP_A19_PRO:  return 3700;  // 3.70 GHz (A19 Pro improved)
        case CHIP_A20:      return 3700;  // 3.70 GHz (A20 improved)
        case CHIP_A20_PRO:  return 3750;  // 3.75 GHz (A20 Pro max)
        default:            return 0;
    }
}

// Get max GPU frequency for chip (MHz)
static uint32_t get_gpu_max_freq(ChipModel chip) {
    switch (chip) {
        case CHIP_A7:       return 250;   // 250 MHz (boost to max)
        case CHIP_A8:       return 450;   // 450 MHz
        case CHIP_A9:       return 600;   // 600 MHz
        case CHIP_A10:      return 1050;  // 1050 MHz (boost +50 MHz aggressive)
        case CHIP_A11:      return 1150;  // 1150 MHz (boost +50 MHz aggressive)
        case CHIP_A12:      return 1250;  // 1250 MHz (boost +50 MHz aggressive)
        case CHIP_A13:      return 1350;  // 1350 MHz (boost +50 MHz aggressive)
        case CHIP_A14:      return 1700;  // 1700 MHz (boost +100 MHz aggressive)
        case CHIP_A15:      return 1800;  // 1800 MHz (boost +100 MHz aggressive)
        case CHIP_A15_PRO:  return 1800;  // 1800 MHz (boost +100 MHz aggressive)
        case CHIP_A16:      return 2500;  // 2500 MHz (boost +100 MHz aggressive)
        case CHIP_A17_PRO:  return 2600;  // 2600 MHz (boost +200 MHz aggressive)
        case CHIP_A18:      return 2900;  // 2900 MHz (boost +100 MHz aggressive)
        case CHIP_A18_PRO:  return 2900;  // 2900 MHz (boost +100 MHz aggressive)
        case CHIP_A19:      return 2950;  // 2950 MHz (A19 improved GPU)
        case CHIP_A19_PRO:  return 3000;  // 3000 MHz (A19 Pro GPU)
        case CHIP_A20:      return 3000;  // 3000 MHz (A20 improved GPU)
        case CHIP_A20_PRO:  return 3100;  // 3100 MHz (A20 Pro max GPU)
        default:            return 0;
    }
}

#endif
