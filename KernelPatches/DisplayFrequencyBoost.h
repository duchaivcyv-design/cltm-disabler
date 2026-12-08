// KernelPatches/DisplayFrequencyBoost.h
// Screen/Pixel Frequency Boost - FPS Unlock

#ifndef DISPLAY_FREQUENCY_BOOST_H
#define DISPLAY_FREQUENCY_BOOST_H

#include <IOKit/IOKitLib.h>

typedef struct {
    uint32_t current_hz;
    uint32_t max_hz;
    uint32_t pixel_clock_mhz;
} DisplayInfo;

// Display frequency table by device
static const uint32_t display_freq_table[] = {
    30,   // Min safe
    40,
    50,
    60,   // Standard
    75,
    90,
    100,
    110,
    120,  // High refresh
    130,
    140,
    144,  // Max unlock
};

#define DISPLAY_FREQ_TABLE_SIZE (sizeof(display_freq_table) / sizeof(display_freq_table[0]))

// Get pixel clock frequency (MHz) for refresh rate
static uint32_t get_pixel_clock(uint32_t hz) {
    // Calculate pixel clock based on Hz
    // Typical formula: width * height * hz * 1.1 (overhead)
    // For iPhone display: ~1920x1080 @ 60Hz = ~240 MHz
    switch (hz) {
        case 30:    return 120;
        case 40:    return 160;
        case 50:    return 200;
        case 60:    return 240;   // Standard
        case 75:    return 300;
        case 90:    return 360;
        case 100:   return 400;
        case 110:   return 440;
        case 120:   return 480;   // High refresh
        case 130:   return 520;
        case 140:   return 560;
        case 144:   return 576;   // Max
        default:    return 240;
    }
}

// Set display refresh rate (requires kernel access)
// Note: This is logged but cannot be directly applied from userspace
static int log_display_refresh_rate(uint32_t target_hz) {
    if (target_hz < 30 || target_hz > 144) {
        os_log(OS_LOG_DEFAULT, "ERROR: Refresh rate out of bounds: %u Hz", target_hz);
        return -1;  // Out of bounds
    }
    
    // Get pixel clock requirement
    uint32_t pixel_clock = get_pixel_clock(target_hz);
    
    os_log(OS_LOG_DEFAULT, "Display Frequency Target: %u Hz", target_hz);
    os_log(OS_LOG_DEFAULT, "Pixel Clock Required: %u MHz", pixel_clock);
    os_log(OS_LOG_DEFAULT, "Note: Actual frequency change requires kernel coordination");
    
    return 0;  // Success (logging only)
}

// Lock panel at specific Hz (prevent throttle back) - deprecated
// Use DisplayFrequencyExploit.h display_set_refresh_rate() instead
static inline int lock_display_hz(uint32_t hz) {
    (void)hz;  // Suppress unused parameter warning
    return log_display_refresh_rate(hz);
}

#endif
