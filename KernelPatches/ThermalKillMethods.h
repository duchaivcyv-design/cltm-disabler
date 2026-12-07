// KernelPatches/ThermalKillMethods.h
// Thermal Management Method Interception

#ifndef THERMAL_KILL_METHODS_H
#define THERMAL_KILL_METHODS_H

// CLTM Methods to hook and disable
static const char *thermal_kill_methods[] = {
    "setCLTMMonitoringEnabled:",
    "setCLTMEnabled:",
    "initializeCLTM",
    "getCLTMState",
    "setThermalState:",
    "getThermalState",
    "setThrottlingLevel:",
    "getThrottlingLevel",
    "setTemperatureLimit:",
    "getTemperatureLimit",
    "disableThermalThrottling",
    "enableThermalThrottling",
    "resetThermalState",
    "powerManagementEnabled",
    "setPowerManagementEnabled:",
    NULL
};

// Return values for disabled methods
#define THERMAL_STATE_DISABLED 0
#define THERMAL_ENABLED NO
#define THROTTLE_LEVEL_DISABLED 0

#endif
