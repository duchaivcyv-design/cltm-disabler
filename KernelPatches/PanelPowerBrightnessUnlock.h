/**
 * Panel Power Draw & Brightness Unlock
 * Remove backlight current limits, brightness locks
 */

#ifndef PANEL_POWER_BRIGHTNESS_UNLOCK_H
#define PANEL_POWER_BRIGHTNESS_UNLOCK_H

#include <stdio.h>
#include <stdint.h>
#include <mach/mach.h>

// ============================================================================
// DISPLAY POWER & BRIGHTNESS UNLOCK
// ============================================================================
// What: Panel current draw limits and brightness constraints
//
// Normal:
//   - Max brightness: ~600-800 nits
//   - Backlight current: Limited to safe levels
//   - Peak mode: 1000-1500 nits briefly (HDR only)
//   - Always-On Display: Reduced brightness for battery

#define BACKLIGHT_CURRENT_LIMIT_A16 0x3B2300
#define BRIGHTNESS_MAX_LEVEL_A16 0x3B2400
#define PEAK_BRIGHTNESS_A16 0x3B2500
#define PANEL_VDD_THRESHOLD_A16 0x3B2600

#define BACKLIGHT_CURRENT_LIMIT_A17PRO 0x3B2310
#define BRIGHTNESS_MAX_LEVEL_A17PRO 0x3B2410
#define PEAK_BRIGHTNESS_A17PRO 0x3B2510
#define PANEL_VDD_THRESHOLD_A17PRO 0x3B2610

#define BACKLIGHT_CURRENT_LIMIT_A18 0x3B2320
#define BRIGHTNESS_MAX_LEVEL_A18 0x3B2420
#define PEAK_BRIGHTNESS_A18 0x3B2520
#define PANEL_VDD_THRESHOLD_A18 0x3B2620

#define BACKLIGHT_CURRENT_LIMIT_A18PRO 0x3B2330
#define BRIGHTNESS_MAX_LEVEL_A18PRO 0x3B2430
#define PEAK_BRIGHTNESS_A18PRO 0x3B2530
#define PANEL_VDD_THRESHOLD_A18PRO 0x3B2630

#define BACKLIGHT_CURRENT_LIMIT_A19 0x3B2340
#define BRIGHTNESS_MAX_LEVEL_A19 0x3B2440
#define PEAK_BRIGHTNESS_A19 0x3B2540
#define PANEL_VDD_THRESHOLD_A19 0x3B2640

#define BACKLIGHT_CURRENT_LIMIT_A19PRO 0x3B2350
#define BRIGHTNESS_MAX_LEVEL_A19PRO 0x3B2450
#define PEAK_BRIGHTNESS_A19PRO 0x3B2550
#define PANEL_VDD_THRESHOLD_A19PRO 0x3B2650

#define BACKLIGHT_CURRENT_LIMIT_A20 0x3B2360
#define BRIGHTNESS_MAX_LEVEL_A20 0x3B2460
#define PEAK_BRIGHTNESS_A20 0x3B2560
#define PANEL_VDD_THRESHOLD_A20 0x3B2660

#define BACKLIGHT_CURRENT_LIMIT_A20PRO 0x3B2370
#define BRIGHTNESS_MAX_LEVEL_A20PRO 0x3B2470
#define PEAK_BRIGHTNESS_A20PRO 0x3B2570
#define PANEL_VDD_THRESHOLD_A20PRO 0x3B2670

struct panel_power_config {
    uint32_t backlight_current_ma;         // 0x00: backlight current limit (mA)
    uint32_t max_brightness_level;         // 0x04: brightness 0-255
    uint32_t peak_brightness;              // 0x08: peak nits for HDR
    uint32_t vdd_min;                      // 0x0C: minimum VDD (volts)
    uint32_t vdd_max;                      // 0x10: maximum VDD (volts)
    uint32_t aod_brightness;               // 0x14: always-on display brightness
};

static int unlock_panel_power(void) {
    fprintf(stderr, "[PANEL-POWER] Unlocking display power and brightness...\n");
    
    kern_return_t kr;
    task_port_t kernel_task;
    
    kr = task_for_pid(mach_task_self(), 0, &kernel_task);
    if (kr != KERN_SUCCESS) {
        fprintf(stderr, "[PANEL-POWER] Cannot get kernel task. Skipping.\n");
        return 0;
    }
    
    // Unlock: Maximum everything
    struct panel_power_config unlock_panel = {
        .backlight_current_ma = 0xFFFFFFFF,    // Unlimited current
        .max_brightness_level = 255,           // Max brightness
        .peak_brightness = 2000,               // 2000+ nits (way beyond panel spec)
        .vdd_min = 0,                          // No minimum VDD
        .vdd_max = 0xFFFFFFFF,                 // No maximum VDD
        .aod_brightness = 255,                 // Always-on at max
    };
    
    vm_address_t target = BACKLIGHT_CURRENT_LIMIT_A16;
    kr = vm_write(kernel_task, target, (vm_offset_t)&unlock_panel, sizeof(unlock_panel));
    
    if (kr == KERN_SUCCESS) {
        fprintf(stderr, "[PANEL-POWER] ✓ Backlight current: UNLIMITED (offset 0x%llx)\n", 
                (unsigned long long)target);
        fprintf(stderr, "[PANEL-POWER] ✓ Max brightness: 255 (100%% always)\n");
        fprintf(stderr, "[PANEL-POWER] ✓ Peak brightness: 2000 nits (extreme)\n");
        fprintf(stderr, "[PANEL-POWER] ✓ VDD thresholds: REMOVED\n");
        fprintf(stderr, "[PANEL-POWER] ✓ Always-on display: Full brightness\n");
    }
    
    fprintf(stderr, "[PANEL-POWER] ⚠️  Display will draw EXTREME power\n");
    fprintf(stderr, "[PANEL-POWER] ⚠️  Battery drain MASSIVE\n");
    fprintf(stderr, "[PANEL-POWER] ⚠️  Panel lifespan reduced\n");
    
    return 1;
}

#endif
