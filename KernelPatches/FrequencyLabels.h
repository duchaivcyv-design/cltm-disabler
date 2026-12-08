#ifndef FREQUENCY_LABELS_H
#define FREQUENCY_LABELS_H

#include <stdio.h>
#include "RegisterOffsets.h"

// Generate CPU frequency labels for current chip
static inline void get_cpu_freq_labels(char **labels_low, char **labels_med, char **labels_high, char **labels_max) {
    ChipModel chip = detect_chip();
    
    static char buf_low[64], buf_med[64], buf_high[64], buf_max[64];
    
    switch (chip) {
        case CHIP_A7:
            snprintf(buf_low, sizeof(buf_low), "Low (800 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1000 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1300 MHz)");
            break;
        case CHIP_A8:
            snprintf(buf_low, sizeof(buf_low), "Low (800 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1000 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1400 MHz)");
            break;
        case CHIP_A9:
            snprintf(buf_low, sizeof(buf_low), "Low (1000 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1300 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1600 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1850 MHz)");
            break;
        case CHIP_A10:
            snprintf(buf_low, sizeof(buf_low), "Low (1200 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1700 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2050 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2340 MHz)");
            break;
        case CHIP_A11:
            snprintf(buf_low, sizeof(buf_low), "Low (1200 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1800 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2100 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2440 MHz)");
            break;
        case CHIP_A12:
            snprintf(buf_low, sizeof(buf_low), "Low (1400 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1900 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2540 MHz)");
            break;
        case CHIP_A13:
            snprintf(buf_low, sizeof(buf_low), "Low (1500 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2050 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2400 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2700 MHz)");
            break;
        case CHIP_A14:
            snprintf(buf_low, sizeof(buf_low), "Low (1600 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2200 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2650 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3050 MHz)");
            break;
        case CHIP_A15:
        case CHIP_A15_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1800 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2400 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2850 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3300 MHz)");
            break;
        case CHIP_A16:
            snprintf(buf_low, sizeof(buf_low), "Low (1900 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2500 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3000 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3500 MHz)");
            break;
        case CHIP_A17_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (2000 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2700 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3300 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3850 MHz)");
            break;
        case CHIP_A18:
        case CHIP_A18_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (2000 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2700 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3100 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3500 MHz)");
            break;
        case CHIP_A19:
            snprintf(buf_low, sizeof(buf_low), "Low (2050 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2750 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3150 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3650 MHz)");
            break;
        case CHIP_A19_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (2050 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2800 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3700 MHz)");
            break;
        case CHIP_A20:
            snprintf(buf_low, sizeof(buf_low), "Low (2100 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2800 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3700 MHz)");
            break;
        case CHIP_A20_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (2100 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2800 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (3300 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3750 MHz)");
            break;
        default:
            snprintf(buf_low, sizeof(buf_low), "Low");
            snprintf(buf_med, sizeof(buf_med), "Medium");
            snprintf(buf_high, sizeof(buf_high), "High");
            snprintf(buf_max, sizeof(buf_max), "Max");
    }
    
    *labels_low = buf_low;
    *labels_med = buf_med;
    *labels_high = buf_high;
    *labels_max = buf_max;
}

// Generate GPU frequency labels for current chip
static inline void get_gpu_freq_labels(char **labels_low, char **labels_med, char **labels_high, char **labels_max) {
    ChipModel chip = detect_chip();
    
    static char buf_low[64], buf_med[64], buf_high[64], buf_max[64];
    
    switch (chip) {
        case CHIP_A7:
            snprintf(buf_low, sizeof(buf_low), "Low (100 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (150 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (200 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (250 MHz)");
            break;
        case CHIP_A8:
            snprintf(buf_low, sizeof(buf_low), "Low (200 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (300 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (375 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (450 MHz)");
            break;
        case CHIP_A9:
            snprintf(buf_low, sizeof(buf_low), "Low (300 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (450 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (525 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (600 MHz)");
            break;
        case CHIP_A10:
            snprintf(buf_low, sizeof(buf_low), "Low (500 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (750 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (900 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1050 MHz)");
            break;
        case CHIP_A11:
            snprintf(buf_low, sizeof(buf_low), "Low (500 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (800 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (975 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1150 MHz)");
            break;
        case CHIP_A12:
            snprintf(buf_low, sizeof(buf_low), "Low (600 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (900 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1075 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1250 MHz)");
            break;
        case CHIP_A13:
            snprintf(buf_low, sizeof(buf_low), "Low (700 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1000 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1175 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1350 MHz)");
            break;
        case CHIP_A14:
            snprintf(buf_low, sizeof(buf_low), "Low (1000 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1350 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1525 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1700 MHz)");
            break;
        case CHIP_A15:
        case CHIP_A15_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1200 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (1500 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (1650 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (1800 MHz)");
            break;
        case CHIP_A16:
            snprintf(buf_low, sizeof(buf_low), "Low (1600 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2000 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2250 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2500 MHz)");
            break;
        case CHIP_A17_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1700 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2100 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2350 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2600 MHz)");
            break;
        case CHIP_A18:
        case CHIP_A18_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1800 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2250 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2575 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2900 MHz)");
            break;
        case CHIP_A19:
            snprintf(buf_low, sizeof(buf_low), "Low (1850 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2300 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2625 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (2950 MHz)");
            break;
        case CHIP_A19_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1850 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2350 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2675 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3000 MHz)");
            break;
        case CHIP_A20:
            snprintf(buf_low, sizeof(buf_low), "Low (1900 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2300 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2650 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3000 MHz)");
            break;
        case CHIP_A20_PRO:
            snprintf(buf_low, sizeof(buf_low), "Low (1900 MHz)");
            snprintf(buf_med, sizeof(buf_med), "Medium (2400 MHz)");
            snprintf(buf_high, sizeof(buf_high), "High (2750 MHz)");
            snprintf(buf_max, sizeof(buf_max), "Max (3100 MHz)");
            break;
        default:
            snprintf(buf_low, sizeof(buf_low), "Low");
            snprintf(buf_med, sizeof(buf_med), "Medium");
            snprintf(buf_high, sizeof(buf_high), "High");
            snprintf(buf_max, sizeof(buf_max), "Max");
    }
    
    *labels_low = buf_low;
    *labels_med = buf_med;
    *labels_high = buf_high;
    *labels_max = buf_max;
}

#endif
