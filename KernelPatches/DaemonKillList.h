// KernelPatches/DaemonKillList.h
// Thermal Daemons to Completely Kill

#ifndef DAEMON_KILL_LIST_H
#define DAEMON_KILL_LIST_H

// Processes to kill completely
static const char *daemon_kill_list[] = {
    "thermalmonitord",      // Primary thermal monitor
    "ThermalMonitor",       // macOS thermal monitor
    "powerd",               // Power management daemon
    "powerlogd",            // Power logging daemon
    "diagnosticsd",         // Diagnostics daemon
    "emond",                // Event monitoring daemon
    "mediaserverd",         // Media services
    "locationd",            // Location services
    "WeatherWidget",        // Weather widget thermal access
    "BackgroundAssets",     // Background task thermal access
    NULL
};

// LaunchD services to disable
static const char *launchd_services_disable[] = {
    "com.apple.thermalmonitord",
    "com.apple.thermal",
    "com.apple.powerd",
    "com.apple.powerlogd",
    "com.apple.diagnosticsd",
    "com.apple.emond",
    NULL
};

// System.framework paths to modify
static const char *thermal_plist_paths[] = {
    "/System/Library/LaunchDaemons/com.apple.thermalmonitord.plist",
    "/System/Library/LaunchDaemons/com.apple.thermal.plist",
    "/System/Library/LaunchDaemons/com.apple.powerd.plist",
    "/System/Library/PrivateFrameworks/ThermalMonitor.framework/thermalmonitord",
    "/System/Library/PrivateFrameworks/ThermalMonitor.framework/thermal",
    NULL
};

#endif
