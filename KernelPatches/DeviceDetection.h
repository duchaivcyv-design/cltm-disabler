// KernelPatches/DeviceDetection.h
// Surface-level device detection - no kernel access needed

#ifndef DEVICE_DETECTION_H
#define DEVICE_DETECTION_H

#include <sys/sysctl.h>
#include <string.h>
#include <stdio.h>
#include <os/log.h>

typedef struct {
    ChipModel chip;
    uint32_t cpu_max_freq;
    uint32_t gpu_max_freq;
    uint64_t cpu_freq_base;
    uint64_t gpu_freq_base;
    char device_model[256];
    char os_version[32];
    int ios_major;
    int ios_minor;
} DeviceInfo;

// Detect iOS version at surface level
static void detect_ios_version(DeviceInfo *info) {
    char version_str[32];
    size_t len = sizeof(version_str);
    
    // Try kern.osversion first (more reliable)
    if (sysctlbyname("kern.osversion", version_str, &len, NULL, 0) == 0) {
        strcpy(info->os_version, version_str);
        // Parse version like "21A123" -> iOS 17.0
        if (sscanf(version_str, "%d", &info->ios_major) == 1) {
            info->ios_major = (info->ios_major / 10) + 15;  // Rough conversion
        }
    } else {
        strcpy(info->os_version, "unknown");
        info->ios_major = 15;
    }
}

// Quick device scan - surface level only
static void scan_device_surface(DeviceInfo *info) {
    char model[256];
    size_t len = sizeof(model);
    
    // Get device model identifier
    if (sysctlbyname("hw.machine", model, &len, NULL, 0) == 0) {
        strcpy(info->device_model, model);
    }
    
    // Detect chip
    info->chip = detect_chip();
    
    // Get frequency bases
    info->cpu_freq_base = get_cpu_freq_base(info->chip);
    info->gpu_freq_base = get_gpu_freq_base(info->chip);
    
    // Get max frequencies
    info->cpu_max_freq = get_cpu_max_freq(info->chip);
    info->gpu_max_freq = get_gpu_max_freq(info->chip);
    
    // Get iOS version
    detect_ios_version(info);
}

// Log device info at startup
static void log_device_info(void) {
    DeviceInfo info = {0};
    scan_device_surface(&info);
    
    os_log(OS_LOG_DEFAULT, "╔════════════════════════════════════════╗");
    os_log(OS_LOG_DEFAULT, "║   DEVICE SCAN (SURFACE LEVEL)         ║");
    os_log(OS_LOG_DEFAULT, "╚════════════════════════════════════════╝");
    
    os_log(OS_LOG_DEFAULT, "Device Model: %s", info.device_model);
    os_log(OS_LOG_DEFAULT, "iOS Version: %s", info.os_version);
    os_log(OS_LOG_DEFAULT, "Chip: A%d%s", 
        (info.chip >= 11 ? info.chip + 10 : info.chip),
        (info.chip == CHIP_A15_PRO ? " Pro" : ""));
    
    os_log(OS_LOG_DEFAULT, "CPU Max Frequency: %u MHz", info.cpu_max_freq);
    os_log(OS_LOG_DEFAULT, "GPU Max Frequency: %u MHz", info.gpu_max_freq);
    os_log(OS_LOG_DEFAULT, "CPU Register Base: 0x%llx", info.cpu_freq_base);
    os_log(OS_LOG_DEFAULT, "GPU Register Base: 0x%llx", info.gpu_freq_base);
    
    // Check iOS compatibility
    if (info.ios_major >= 15 && info.ios_major <= 17) {
        os_log(OS_LOG_DEFAULT, "✓ iOS version compatible (15.0-17.0)");
    } else {
        os_log(OS_LOG_DEFAULT, "⚠ iOS version %d may not be fully supported", info.ios_major);
    }
    
    // Check chip support
    if (info.chip != CHIP_UNKNOWN) {
        os_log(OS_LOG_DEFAULT, "✓ Chip A%d supported", info.chip + 10);
    } else {
        os_log(OS_LOG_DEFAULT, "⚠ Unknown chip - using fallback registers");
    }
}

#endif
