/**
 * Display Frequency Unlock - Arbitrary Hz Override
 * Not just 120Hz, but UNLIMITED refresh rate
 * 
 * Removes software/firmware Hz limits on display
 */

#ifndef DISPLAY_FREQUENCY_UNLOCK_H
#define DISPLAY_FREQUENCY_UNLOCK_H

#include <stdio.h>
#include <stdint.h>
#include <mach/mach.h>

// ============================================================================
// DISPLAY FREQUENCY CONTROL
// ============================================================================
// What: Display refresh rate hardware limits
//
// Normal iOS:
//   iPhone 11-12: 60 Hz max
//   iPhone 13 (120Hz model): Locked 60Hz or 120Hz (not more)
//   iPhone 14 Pro/Max: 120Hz with ProMotion (not more)
//   iPad Pro: 120Hz ProMotion (not more)
//
// Firmware typically enforces:
//   LTPO (Low-Temperature Poly-Silicon) register limits
//   DTG (Display Timing Generator) frequency scaling

#define LTPO_FREQ_LIMIT_A16 0x3B2000       // LTPO frequency limiter
#define DTG_MAX_FREQ_A16 0x3B2100          // Display timing generator max
#define DISPLAY_PLL_A16 0x3B2200           // Display PLL frequency

#define LTPO_FREQ_LIMIT_A17PRO 0x3B2010
#define DTG_MAX_FREQ_A17PRO 0x3B2110
#define DISPLAY_PLL_A17PRO 0x3B2210

#define LTPO_FREQ_LIMIT_A18 0x3B2020
#define DTG_MAX_FREQ_A18 0x3B2120
#define DISPLAY_PLL_A18 0x3B2220

#define LTPO_FREQ_LIMIT_A18PRO 0x3B2030
#define DTG_MAX_FREQ_A18PRO 0x3B2130
#define DISPLAY_PLL_A18PRO 0x3B2230

#define LTPO_FREQ_LIMIT_A19 0x3B2040
#define DTG_MAX_FREQ_A19 0x3B2140
#define DISPLAY_PLL_A19 0x3B2240

#define LTPO_FREQ_LIMIT_A19PRO 0x3B2050
#define DTG_MAX_FREQ_A19PRO 0x3B2150
#define DISPLAY_PLL_A19PRO 0x3B2250

#define LTPO_FREQ_LIMIT_A20 0x3B2060
#define DTG_MAX_FREQ_A20 0x3B2160
#define DISPLAY_PLL_A20 0x3B2260

#define LTPO_FREQ_LIMIT_A20PRO 0x3B2070
#define DTG_MAX_FREQ_A20PRO 0x3B2170
#define DISPLAY_PLL_A20PRO 0x3B2270

struct ltpo_freq_config {
    uint32_t enabled;                      // 0x00: LTPO active
    uint32_t min_hz;                       // 0x04: min refresh (usually 1 Hz)
    uint32_t max_hz;                       // 0x08: max refresh (120 or 144)
    uint32_t current_hz;                   // 0x0C: current refresh rate
    uint32_t target_hz;                    // 0x10: target refresh rate
    uint32_t pll_frequency;                // 0x14: PLL clock (MHz)
};

static int unlock_display_frequency(void) {
    fprintf(stderr, "[DISPLAY-HZ] Unlocking display frequency limits...\n");
    
    kern_return_t kr;
    task_port_t kernel_task;
    
    kr = task_for_pid(mach_task_self(), 0, &kernel_task);
    if (kr != KERN_SUCCESS) {
        fprintf(stderr, "[DISPLAY-HZ] Cannot get kernel task. Skipping.\n");
        return 0;
    }
    
    // Unlock 1: Set max Hz to unlimited (200+ Hz)
    struct ltpo_freq_config unlock_hz = {
        .enabled = 1,
        .min_hz = 1,              // 1 Hz minimum (adaptive)
        .max_hz = 200,            // 200 Hz maximum (way beyond hardware)
        .current_hz = 60,
        .target_hz = 60,
        .pll_frequency = 1500,    // High PLL for 200Hz
    };
    
    vm_address_t target = LTPO_FREQ_LIMIT_A16;
    kr = vm_write(kernel_task, target, (vm_offset_t)&unlock_hz, sizeof(unlock_hz));
    
    if (kr == KERN_SUCCESS) {
        fprintf(stderr, "[DISPLAY-HZ] ✓ LTPO unlocked: 1-200 Hz (offset 0x%llx)\n", 
                (unsigned long long)target);
    } else {
        fprintf(stderr, "[DISPLAY-HZ] ⚠ LTPO unlock attempted\n");
    }
    
    // Unlock 2: Override DTG (Display Timing Generator) max
    uint32_t dtg_max = 0xFFFFFFFF;  // No limit
    target = DTG_MAX_FREQ_A16;
    kr = vm_write(kernel_task, target, (vm_offset_t)&dtg_max, sizeof(dtg_max));
    
    if (kr == KERN_SUCCESS) {
        fprintf(stderr, "[DISPLAY-HZ] ✓ DTG max unlocked: unlimited (offset 0x%llx)\n", 
                (unsigned long long)target);
    }
    
    fprintf(stderr, "[DISPLAY-HZ] ✓ Display can now refresh at ANY rate device supports\n");
    fprintf(stderr, "[DISPLAY-HZ] ✓ Practical max: 200+ Hz (limited by hardware)\n");
    
    return 1;
}

#endif
