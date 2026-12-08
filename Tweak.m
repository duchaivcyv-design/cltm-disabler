// Tweak.m — CLTM Disabler Pro v2.1.0
// Ép toàn bộ qua kernel primitive (libjailbreak/libkfd)

// Minimal objc runtime declarations
typedef struct objc_class *Class;
typedef struct objc_selector *SEL;
typedef struct objc_method *Method;
typedef void (*IMP)(void);
typedef void *id;

extern id objc_getClass(const char *name);
extern Class object_getClass(id obj);
extern Method *class_copyMethodList(Class cls, unsigned int *outCount);
extern SEL method_getName(Method m);
extern const char *method_getTypeEncoding(Method m);
extern void method_setImplementation(Method m, IMP imp);
extern const char *sel_getName(SEL sel);
extern SEL sel_getUid(const char *str);
extern Method class_getInstanceMethod(Class cls, SEL name);
extern const char *class_getName(Class cls);

// MobileSubstrate hooking
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
extern MSHookMessageEx_t MSHookMessageEx;

#define LOG_MSG(msg) fprintf(stderr, "[CLTM] %s\n", msg)

#import <dlfcn.h>
#import <notify.h>
#import <stdio.h>
#import <sys/sysctl.h>
#import <sys/types.h>
#import <mach/mach.h>
#import <mach/mach_time.h>
#import <mach/kern_return.h>
#import <signal.h>
#import <unistd.h>
#import <sys/resource.h>
#import <pthread.h>
#import <CoreFoundation/CoreFoundation.h>

// Kernel patches
#include "CPUFrequencyA7.h"
#include "CPUFrequencyA8.h"
#include "CPUFrequencyA9.h"
#include "CPUFrequencyA10.h"
#include "CPUFrequencyA11.h"
#include "CPUFrequencyA12.h"
#include "CPUFrequencyA13.h"
#include "CPUFrequencyA14.h"
#include "CPUFrequencyA15.h"
#include "CPUFrequencyA16.h"
#include "CPUFrequencyA17Pro.h"
#include "CPUFrequencyA18.h"
#include "CPUFrequencyA18Pro.h"
#include "CPUFrequencyA19.h"
#include "CPUFrequencyA19Pro.h"
#include "CPUFrequencyA20.h"
#include "CPUFrequencyA20Pro.h"
#include "ThermalKillMethods.h"
#include "DaemonKillList.h"
#include "RegisterOffsets.h"
#include "DeviceDetection.h"
#include "DisplayFrequencyBoost.h"
#include "AntiOverheatProtection.h"
#include "ThermalKernelLayers.h"
#include "ThermalPatchAudit.h"
#include "ThermalLayers7_8.h"
#include "ThermalLayer11.h"
#include "DisplayFrequencyUnlock.h"
#include "GPUFramerateUnlock.h"
#include "PanelPowerBrightnessUnlock.h"
#include "DisplayCodecUnlock.h"
#include "ExtremeDisplayUnlock.h"
#include "NuclearThermalDisable.h"

// =============== SETTINGS (CFPreferences-based) ===============
typedef struct {
    // CLTM Control - EXTREME
    int cltmNukeFromOrbit;
    int cltmKernelLevel;
    int cltmBlockAllCalls;
    int cltmHardwareDisable;
    
    // CPU EXTREME
    int cpuMaxFreqAlways;
    int cpuDisableDownscale;
    int cpuBoostMaxDuration;
    int cpuPinToMax;
    int cpuFreqLevel;
    
    // GPU EXTREME
    int gpuMaxFreqAlways;
    int gpuDisableThrottle;
    int gpuPinToMax;
    int gpuFreqLevel;
    
    // KERNEL LEVEL
    int kernelDirectControl;
    int kernelBypassThrottle;
    int kernelForcePerf;
    int kernelDisableAllThrottling;
    
    // PERFORMANCE EXTREME
    int perfMaxCores;
    int perfDisablePowerSaving;
    int perfConstantBoost;
    int perfIgnoreTemperature;
    
    // THERMAL NUKE
    int thermalCompletelyDisable;
    int thermalBlockKernel;
    int thermalKillAll;
    
    // DISPLAY UNLOCK
    int displayUnlockLevel;
    bool displayHz;
    bool gpuFramerate;
    bool panelPowerMax;
    bool codecsUnlock;
    
    // AUTO EXTREME
    int autoConstantMax;
    int autoAggressiveBoost;
    int autoBoostThreshold;
    
    // MONITORING EXTREME
    int monitorKernelStats;
    int monitorRealtime;
} CLTMSettingsExtreme;

static CLTMSettingsExtreme settings = {0};

static CFPropertyListRef get_pref(CFStringRef key) {
    CFStringRef appID = CFSTR("com.thermal.cltm.disabler");
    CFPreferencesAppSynchronize(appID);
    CFPropertyListRef val = CFPreferencesCopyValue(key, appID, CFSTR("mobile"), kCFPreferencesAnyHost);
    if (!val) {
        val = CFPreferencesCopyAppValue(key, appID);
    }
    return val;
}

static void load_settings_extreme(void) {
    CFPropertyListRef val;

    settings = (CLTMSettingsExtreme){0};
    settings.cltmBlockAllCalls = 0;
    settings.thermalCompletelyDisable = 0;

    // CLTM
    val = get_pref(CFSTR("CLTMDisabled"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMHardKill"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMBlockInit"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMBlockMethods"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMForceFalse"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMBlockAllCalls"));
    if (val) { settings.cltmBlockAllCalls |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMNukeFromOrbit"));
    if (val) { settings.cltmNukeFromOrbit = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // CPU
    val = get_pref(CFSTR("CPULocked"));
    if (val) { settings.cpuMaxFreqAlways = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CPUFrequency"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.cpuFreqLevel);
        CFRelease(val);
    }
    val = get_pref(CFSTR("CPUBoostEnabled"));
    if (val) { settings.perfConstantBoost = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CPUMinFreqLock"));
    if (val) { settings.cpuDisableDownscale = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CPUPerfBiasHigh"));
    if (val) { settings.kernelForcePerf = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CPUPinToMax"));
    if (val) { settings.cpuPinToMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // GPU
    val = get_pref(CFSTR("GPULocked"));
    if (val) { settings.gpuMaxFreqAlways = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("GPUFrequency"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.gpuFreqLevel);
        CFRelease(val);
    }
    val = get_pref(CFSTR("GPUBoostEnabled"));
    if (val) { settings.gpuDisableThrottle |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("GPUMinFreqLock"));
    if (val) { settings.gpuDisableThrottle |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("GPUPinToMax"));
    if (val) { settings.gpuPinToMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Daemon
    val = get_pref(CFSTR("KillThermalDaemon"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("KillThermalMonitor"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("KillPowerManagement"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("PreventRestartDaemon"));
    if (val) { settings.thermalBlockKernel = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Power
    val = get_pref(CFSTR("DisablePowerThrottle"));
    if (val) { settings.perfDisablePowerSaving = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("DisableThermalThrottle"));
    if (val) { settings.kernelDisableAllThrottling = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("PreventSpindown"));
    if (val) { settings.perfDisablePowerSaving |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Auto
    val = get_pref(CFSTR("AutoBoost"));
    if (val) { settings.autoAggressiveBoost = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("AutoBoostAggressive"));
    if (val) { settings.autoAggressiveBoost = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("BoostDuration"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.autoBoostThreshold);
        CFRelease(val);
    }

    // Monitoring
    val = get_pref(CFSTR("EnableDetailedLogging"));
    if (val) { settings.monitorRealtime = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("MonitorCPUTemp"));
    if (val) { settings.monitorRealtime |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("MonitorMemory"));
    if (val) { settings.monitorKernelStats = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Extreme
    val = get_pref(CFSTR("CLTMNukeFromOrbit"));
    if (val) { settings.cltmNukeFromOrbit = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CPUPinToMax"));
    if (val) { settings.perfMaxCores = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("GPUPinToMax"));
    if (val) { settings.gpuPinToMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("KernelDirectControl"));
    if (val) { settings.kernelDirectControl = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("ThermalCompletelyDisable"));
    if (val) { settings.thermalCompletelyDisable = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("PerfIgnoreTemperature"));
    if (val) { settings.perfIgnoreTemperature = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Kernel level
    val = get_pref(CFSTR("CLTMKernelLevel"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.cltmKernelLevel);
        CFRelease(val);
    }

    // Display
    val = get_pref(CFSTR("DisplayBoostEnable"));
    if (val) { settings.displayUnlockLevel |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("DisplayRefreshRate"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        int hz = 0;
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &hz);
        if (hz > 0) settings.displayHz = true;
        CFRelease(val);
    }
    val = get_pref(CFSTR("DisplayFPS"));
    if (val) { settings.gpuFramerate = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("DisplayPowerMax"));
    if (val) { settings.panelPowerMax |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("DisplayCodecs"));
    if (val) { settings.codecsUnlock |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("DisplayUnlockLevel"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.displayUnlockLevel);
        CFRelease(val);
    }
    val = get_pref(CFSTR("LockDisplayHz"));
    if (val) { settings.autoConstantMax |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("BoostPixelFreq"));
    if (val) { settings.autoConstantMax |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("Unlock120Hz"));
    if (val) { settings.autoConstantMax |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("Unlock144Hz"));
    if (val) { settings.autoConstantMax |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Fire protection
    val = get_pref(CFSTR("FireProtectionEnable"));
    if (val) { settings.thermalBlockKernel |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("TripleRedundantMonitoring"));
    if (val) { settings.monitorKernelStats |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("AggressiveFanControl"));
    if (val) { settings.autoAggressiveBoost |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("EmergencyShutdown95C"));
    if (val) { settings.kernelBypassThrottle = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("CLTMEmergencyNetSafety"));
    if (val) { settings.thermalBlockKernel |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    // Final overrides (kernel level + display)
    settings.cltmKernelLevel = 0;
    val = get_pref(CFSTR("cltmKernelLevel"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.cltmKernelLevel);
        CFRelease(val);
    }

    settings.displayUnlockLevel = 0;
    settings.displayHz = false;
    settings.gpuFramerate = false;
    settings.panelPowerMax = false;
    settings.codecsUnlock = false;

    val = get_pref(CFSTR("DisplayUnlockLevel"));
    if (val) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.displayUnlockLevel);
        CFRelease(val);
    }
    val = get_pref(CFSTR("DisplayHz"));
    if (val) { settings.displayHz = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("GPUFramerate"));
    if (val) { settings.gpuFramerate = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFSTR("PanelPowerMax"));
    if (val) { settings.panelPowerMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    val = get_pref(CFStringCreateWithCString(NULL, "CodecsUnlock", kCFStringEncodingUTF8));
    if (val) { settings.codecsUnlock = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }

    LOG_MSG("✓ All settings loaded");
}

static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

static int hook_thermal_always_false(id self, SEL cmd) {
    return 0;
}

static __attribute__((unused)) const char* hook_thermal_always_disabled(id self, SEL cmd) {
    (void)self; (void)cmd;
    return "Disabled";
}

static id hook_thermal_always_nil(id self, SEL cmd) {
    return nil;
}

static long hook_thermal_always_zero(id self, SEL cmd) {
    return 0;
}

static void hook_thermal_setter_ignore(id self, SEL cmd, int val) {
    (void)self; (void)cmd; (void)val;
}

// ===== CPU/GPU FREQUENCY LEVEL MAPPING =====

static uint32_t get_cpu_freq_from_level(ChipModel chip, int level) {
    if (level < 0 || level > 3) level = 3;
    switch (chip) {
        case CHIP_A7:  return (level == 0) ? 800 : (level == 1) ? 1000 : (level == 2) ? 1200 : 1300;
        case CHIP_A8:  return (level == 0) ? 800 : (level == 1) ? 1000 : (level == 2) ? 1200 : 1400;
        case CHIP_A9:  return (level == 0) ? 1000 : (level == 1) ? 1300 : (level == 2) ? 1600 : 1850;
        case CHIP_A10: return (level == 0) ? 1200 : (level == 1) ? 1700 : (level == 2) ? 2050 : 2340;
        case CHIP_A11: return (level == 0) ? 1200 : (level == 1) ? 1800 : (level == 2) ? 2100 : 2440;
        case CHIP_A12: return (level == 0) ? 1400 : (level == 1) ? 1900 : (level == 2) ? 2200 : 2540;
        case CHIP_A13: return (level == 0) ? 1500 : (level == 1) ? 2050 : (level == 2) ? 2400 : 2700;
        case CHIP_A14: return (level == 0) ? 1600 : (level == 1) ? 2200 : (level == 2) ? 2650 : 3050;
        case CHIP_A15:
        case CHIP_A15_PRO: return (level == 0) ? 1800 : (level == 1) ? 2400 : (level == 2) ? 2850 : 3300;
        case CHIP_A16: return (level == 0) ? 1900 : (level == 1) ? 2500 : (level == 2) ? 3000 : 3500;
        case CHIP_A17_PRO: return (level == 0) ? 2000 : (level == 1) ? 2700 : (level == 2) ? 3300 : 3850;
        case CHIP_A18:
        case CHIP_A18_PRO: return (level == 0) ? 2000 : (level == 1) ? 2700 : (level == 2) ? 3100 : 3500;
        case CHIP_A19: return (level == 0) ? 2050 : (level == 1) ? 2750 : (level == 2) ? 3150 : 3650;
        case CHIP_A19_PRO: return (level == 0) ? 2050 : (level == 1) ? 2800 : (level == 2) ? 3200 : 3700;
        case CHIP_A20: return (level == 0) ? 2100 : (level == 1) ? 2800 : (level == 2) ? 3200 : 3700;
        case CHIP_A20_PRO: return (level == 0) ? 2100 : (level == 1) ? 2800 : (level == 2) ? 3300 : 3750;
        default: return 0;
    }
}

static uint32_t get_gpu_freq_from_level(ChipModel chip, int level) {
    if (level < 0 || level > 3) level = 3;
    switch (chip) {
        case CHIP_A7:  return (level == 0) ? 100 : (level == 1) ? 150 : (level == 2) ? 200 : 250;
        case CHIP_A8:  return (level == 0) ? 200 : (level == 1) ? 300 : (level == 2) ? 375 : 450;
        case CHIP_A9:  return (level == 0) ? 300 : (level == 1) ? 450 : (level == 2) ? 525 : 600;
        case CHIP_A10: return (level == 0) ? 500 : (level == 1) ? 750 : (level == 2) ? 900 : 1050;
        case CHIP_A11: return (level == 0) ? 500 : (level == 1) ? 800 : (level == 2) ? 975 : 1150;
        case CHIP_A12: return (level == 0) ? 600 : (level == 1) ? 900 : (level == 2) ? 1075 : 1250;
        case CHIP_A13: return (level == 0) ? 700 : (level == 1) ? 1000 : (level == 2) ? 1175 : 1350;
        case CHIP_A14: return (level == 0) ? 1000 : (level == 1) ? 1350 : (level == 2) ? 1525 : 1700;
        case CHIP_A15:
        case CHIP_A15_PRO: return (level == 0) ? 1200 : (level == 1) ? 1500 : (level == 2) ? 1650 : 1800;
        case CHIP_A16: return (level == 0) ? 1600 : (level == 1) ? 2000 : (level == 2) ? 2250 : 2500;
        case CHIP_A17_PRO: return (level == 0) ? 1700 : (level == 1) ? 2100 : (level == 2) ? 2350 : 2600;
        case CHIP_A18:
        case CHIP_A18_PRO: return (level == 0) ? 1800 : (level == 1) ? 2250 : (level == 2) ? 2575 : 2900;
        case CHIP_A19: return (level == 0) ? 1850 : (level == 1) ? 2300 : (level == 2) ? 2625 : 2950;
        case CHIP_A19_PRO: return (level == 0) ? 1850 : (level == 1) ? 2350 : (level == 2) ? 2675 : 3000;
        case CHIP_A20: return (level == 0) ? 1900 : (level == 1) ? 2300 : (level == 2) ? 2650 : 3000;
        case CHIP_A20_PRO: return (level == 0) ? 1900 : (level == 1) ? 2400 : (level == 2) ? 2750 : 3100;
        default: return 0;
    }
}

// ===== ÉP KERNEL — CPU =====
static int lock_cpu_frequency_aggressive(void) {
    ChipModel chip = detect_chip();

    uint32_t freq = settings.cpuFreqLevel > 0 ?
        get_cpu_freq_from_level(chip, settings.cpuFreqLevel) :
        get_cpu_max_freq(chip);

    if (freq == 0) {
        fprintf(stderr, "[CLTM] CPU lock: chip unknown\n");
        return -1;
    }

    if (kernel_exploit_init() < 0) {
        fprintf(stderr, "[CLTM] CPU lock: không có kernel R/W\n");
        return -1;
    }

    int rc = kernel_set_cpu_freq(freq);
    if (rc == 0)
        fprintf(stderr, "[CLTM] ✓ CPU locked: %u MHz (chip %d, level %d)\n",
                freq, chip, settings.cpuFreqLevel);
    else
        fprintf(stderr, "[CLTM] ✗ CPU lock failed: %u MHz\n", freq);
    return rc;
}

// ===== ÉP KERNEL — GPU =====
static int lock_gpu_frequency_aggressive(void) {
    ChipModel chip = detect_chip();

    uint32_t freq = settings.gpuFreqLevel > 0 ?
        get_gpu_freq_from_level(chip, settings.gpuFreqLevel) :
        get_gpu_max_freq(chip);

    if (freq == 0) {
        fprintf(stderr, "[CLTM] GPU lock: chip unknown\n");
        return -1;
    }

    if (kernel_exploit_init() < 0) {
        fprintf(stderr, "[CLTM] GPU lock: không có kernel R/W\n");
        return -1;
    }

    int rc = kernel_set_gpu_freq(freq);
    if (rc == 0)
        fprintf(stderr, "[CLTM] ✓ GPU locked: %u MHz (chip %d, level %d)\n",
                freq, chip, settings.gpuFreqLevel);
    else
        fprintf(stderr, "[CLTM] ✗ GPU lock failed: %u MHz\n", freq);
    return rc;
}

// ===== ÉP KERNEL — Thermal throttle =====
static int disable_cpu_throttling_complete(void) {
    if (kernel_exploit_init() < 0) return -1;
    int rc = kernel_disable_thermal_throttle();
    if (rc == 0) fprintf(stderr, "[CLTM] ✓ CPU throttle disabled via kernel\n");
    return rc;
}

static int disable_gpu_throttling_complete(void) {
    if (kernel_exploit_init() < 0) return -1;
    int rc = kernel_disable_thermal_throttle();
    if (rc == 0) fprintf(stderr, "[CLTM] ✓ GPU throttle disabled via kernel\n");
    return rc;
}

static int enable_cpu_performance_boost(void) {
    if (kernel_exploit_init() < 0) return -1;
    int rc = kernel_set_thermal_thresholds(100, 110, 120);
    fprintf(stderr, "[CLTM] CPU perf boost: %s\n", rc == 0 ? "kernel OK" : "failed");
    return rc;
}

static int enable_gpu_performance_boost(void) {
    if (kernel_exploit_init() < 0) return -1;
    int rc = kernel_set_thermal_thresholds(100, 110, 120);
    fprintf(stderr, "[CLTM] GPU perf boost: %s\n", rc == 0 ? "kernel OK" : "failed");
    return rc;
}

// ===== HOOK THERMAL METHODS =====
static void hook_all_thermal_complete(Class cls) {
    if (!cls) return;
    if (!settings.cltmBlockAllCalls) return;

    const char *critical_methods[] = {
        "setCLTMEnabled:", "setCLTMMonitoringEnabled:", "getCLTMState",
        "isCLTMEnabled", "CLTMState", "setCLTMState:", "initializeCLTM",
        "disableCLTM", "enableCLTM", "setCLTMMode:", "getCLTMMode",
        "startMonitoring", "stopMonitoring", "setThermalLevel:", "getThermalLevel",
        "thermalLevel", "updateThermalState", "getCurrentTemperature",
        "setTemperatureThreshold:", "setBatteryHealth:", "getBatteryHealth",
        "setPowerManagementEnabled:", "getPowerManagementEnabled",
        "setThrottlingEnabled:", "getThrottlingEnabled",
        "postThermalNotification:", "notifyThermalChange",
        NULL
    };

    int hooked = 0;

    for (int i = 0; critical_methods[i]; i++) {
        SEL sel = sel_getUid(critical_methods[i]);
        Method m = class_getInstanceMethod(cls, sel);
        if (!m) continue;
        const char *te = method_getTypeEncoding(m);
        if (!te) continue;
        char rt = te[0];
        int nArgs = 0;
        for (const char *p = critical_methods[i]; *p; p++) if (*p == ':') nArgs++;
        IMP hook = NULL;
        if (nArgs == 0) {
            if (rt == 'B' || rt == 'c') hook = (IMP)hook_thermal_always_false;
            else if (rt == '@') hook = (IMP)hook_thermal_always_nil;
            else if (rt == 'q' || rt == 'l' || rt == 'i') hook = (IMP)hook_thermal_always_zero;
        } else if (nArgs == 1 && rt == 'v') {
            hook = (IMP)hook_thermal_setter_ignore;
        }
        if (hook) {
            MSHookMessageEx_ptr(cls, sel, hook, NULL);
            fprintf(stderr, "[CLTM] hooked %s (%c, args=%d)\n", critical_methods[i], rt, nArgs);
            hooked++;
        }
    }

    unsigned int methodCount = 0;
    Method *methods = class_copyMethodList(cls, &methodCount);
    if (!methods) return;

    for (unsigned int i = 0; i < methodCount; i++) {
        SEL selector = method_getName(methods[i]);
        const char *methodName = sel_getName(selector);
        const char *typeEncoding = method_getTypeEncoding(methods[i]);
        if (!methodName || !typeEncoding) continue;

        if ((strstr(methodName, "cltm") || strstr(methodName, "CLTM") ||
             strstr(methodName, "Thermal") || strstr(methodName, "thermal") ||
             strstr(methodName, "throttle") || strstr(methodName, "Throttle")) &&
            !strstr(methodName, "init") && !strstr(methodName, "dealloc")) {

            char rt = typeEncoding[0];
            int nArgs = 0;
            for (const char *p = methodName; *p; p++) if (*p == ':') nArgs++;
            IMP hook = NULL;
            if (nArgs == 0) {
                if (rt == 'B' || rt == 'c') hook = (IMP)hook_thermal_always_false;
                else if (rt == '@') hook = (IMP)hook_thermal_always_nil;
                else if (rt == 'q' || rt == 'l' || rt == 'i') hook = (IMP)hook_thermal_always_zero;
            } else if (nArgs == 1 && rt == 'v') {
                hook = (IMP)hook_thermal_setter_ignore;
            }
            if (hook) {
                MSHookMessageEx_ptr(cls, selector, hook, NULL);
                hooked++;
            }
        }
    }
    free(methods);

    fprintf(stderr, "[CLTM] total methods hooked in %s: %d\n", class_getName(cls), hooked);
}

static void apply_settings_runtime(void) {
    LOG_MSG("Applying settings at runtime (kernel force)");

    int needKernel =
        settings.cpuPinToMax || settings.cpuMaxFreqAlways || settings.perfConstantBoost ||
        settings.gpuPinToMax || settings.gpuMaxFreqAlways ||
        settings.kernelDisableAllThrottling || settings.thermalCompletelyDisable ||
        settings.cltmNukeFromOrbit || settings.cltmKernelLevel >= 4 ||
        settings.thermalBlockKernel;

    if (needKernel && kernel_exploit_init() < 0) {
        fprintf(stderr, "[CLTM] ✗ Kernel init failed — bỏ qua\n");
        return;
    }

    if (settings.cltmKernelLevel >= 4) apply_all_kernel_thermal_patches();
    if (settings.cltmNukeFromOrbit)   nuclear_thermal_complete_disable();
    if (settings.cltmKernelLevel >= 6) { apply_layers_7_8(); patch_core_clustering_layer11(); }

    if (settings.displayUnlockLevel >= 5) apply_extreme_display_unlock();
    else if (settings.displayUnlockLevel >= 1) {
        if (settings.displayHz)     unlock_display_frequency();
        if (settings.gpuFramerate)  unlock_gpu_framerate();
        if (settings.panelPowerMax) unlock_panel_power();
        if (settings.codecsUnlock)  unlock_display_codecs();
    }

    if (settings.cpuPinToMax || settings.cpuMaxFreqAlways || settings.perfConstantBoost) {
        lock_cpu_frequency_aggressive();
        disable_cpu_throttling_complete();
        enable_cpu_performance_boost();
        LOG_MSG("CPU locked via kernel");
    }
    if (settings.gpuPinToMax || settings.gpuMaxFreqAlways) {
        lock_gpu_frequency_aggressive();
        disable_gpu_throttling_complete();
        enable_gpu_performance_boost();
        LOG_MSG("GPU locked via kernel");
    }

    LOG_MSG("Runtime settings applied (all via kernel)");
}

// ===== NOTIFICATION CALLBACK (full) =====
static void notification_callback(CFNotificationCenterRef center, void *observer,
                                  CFStringRef name, const void *object,
                                  CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    LOG_MSG("=== Reload notification received ===");
    load_settings_extreme();
    apply_settings_runtime();
}
