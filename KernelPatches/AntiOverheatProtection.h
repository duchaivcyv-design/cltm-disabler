// KernelPatches/AntiOverheatProtection.h
// Extreme Fire Protection - 超强防火

#ifndef ANTI_OVERHEAT_PROTECTION_H
#define ANTI_OVERHEAT_PROTECTION_H

#include <os/log.h>
#include <mach/mach_time.h>

typedef struct {
    float current_temp;
    float warning_temp;
    float critical_temp;
    float max_allowed_temp;
    int thermal_state;
    int fan_level;
    uint64_t last_check_time;
} ThermalMonitor;

// Temperature thresholds (Celsius)
#define TEMP_SAFE 45           // Green zone
#define TEMP_WARM 55           // Yellow zone
#define TEMP_HOT 65            // Orange zone
#define TEMP_CRITICAL 85       // Red zone
#define TEMP_EMERGENCY 95      // SHUTDOWN zone

// Throttle levels
typedef enum {
    THROTTLE_NONE = 0,
    THROTTLE_LIGHT = 1,
    THROTTLE_MEDIUM = 2,
    THROTTLE_HEAVY = 3,
    THROTTLE_EXTREME = 4,
    THROTTLE_EMERGENCY = 5,
} ThrottleLevel;

// CPU frequency step-down on overheat (MHz)
static const uint32_t cpu_throttle_steps[] = {
    3460,   // Level 0: Max (A16)
    3000,   // Level 1: Light
    2500,   // Level 2: Medium
    1800,   // Level 3: Heavy
    1200,   // Level 4: Extreme
    800,    // Level 5: Emergency
};

// GPU frequency step-down on overheat (MHz)
static const uint32_t gpu_throttle_steps[] = {
    2400,   // Level 0: Max
    2000,   // Level 1: Light
    1600,   // Level 2: Medium
    1200,   // Level 3: Heavy
    800,    // Level 4: Extreme
    400,    // Level 5: Emergency
};

// Fan speed levels (0-100%)
static const int fan_speed_levels[] = {
    0,      // Off
    25,     // Low
    50,     // Medium
    75,     // High
    100,    // Max
};

// Smart thermal management with override possibility
static ThrottleLevel get_throttle_level(float current_temp) {
    if (current_temp < TEMP_SAFE) {
        return THROTTLE_NONE;
    } else if (current_temp < TEMP_WARM) {
        return THROTTLE_LIGHT;
    } else if (current_temp < TEMP_HOT) {
        return THROTTLE_MEDIUM;
    } else if (current_temp < TEMP_CRITICAL) {
        return THROTTLE_HEAVY;
    } else if (current_temp < TEMP_EMERGENCY) {
        return THROTTLE_EXTREME;
    } else {
        return THROTTLE_EMERGENCY;
    }
}

// Log thermal protection level
static void log_thermal_state(float temp) {
    ThrottleLevel level = get_throttle_level(temp);
    
    os_log(OS_LOG_DEFAULT, "Temperature: %.1f°C", temp);
    
    switch (level) {
        case THROTTLE_NONE:
            os_log(OS_LOG_DEFAULT, "Thermal State: 🟢 SAFE");
            break;
        case THROTTLE_LIGHT:
            os_log(OS_LOG_DEFAULT, "Thermal State: 🟡 WARM (Light throttle)");
            break;
        case THROTTLE_MEDIUM:
            os_log(OS_LOG_DEFAULT, "Thermal State: 🟠 HOT (Medium throttle)");
            break;
        case THROTTLE_HEAVY:
            os_log(OS_LOG_DEFAULT, "Thermal State: 🔴 CRITICAL (Heavy throttle)");
            break;
        case THROTTLE_EXTREME:
            os_log(OS_LOG_DEFAULT, "Thermal State: 🔥 EXTREME (Max throttle)");
            break;
        case THROTTLE_EMERGENCY:
            os_log(OS_LOG_DEFAULT, "Thermal State: 💥 EMERGENCY (SHUTDOWN)");
            break;
    }
}

#endif
