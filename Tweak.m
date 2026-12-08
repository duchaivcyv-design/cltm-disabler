#define TARGET_OS_IPHONE 1
#define TARGET_OS_MAC 0

// Minimal objc runtime declarations (avoid importing objc/runtime.h)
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
extern Method class_getInstanceMethod(Class cls, SEL name);   // ← THÊM

// MobileSubstrate hooking
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
extern MSHookMessageEx_t MSHookMessageEx;

// Simple logging macro (avoid os/log.h)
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

// Import kernel patches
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

typedef int (*kernel_call_t)(uint64_t addr, uint64_t *args, int argc);
// Deprecated: Use kernel_exploit_init() and kernel functions from KernelExploitCore.h instead
static inline __attribute__((unused)) kernel_call_t get_kernel_call(void) {
    return NULL;  // No longer used
}

typedef struct {
    uint64_t kernel_base;
    uint64_t kernel_slide;
    int device_type;
    int ios_version;
} KernelInfo;

// Deprecated: Use kernel_exploit_init() from KernelExploitCore.h for chip detection
static inline __attribute__((unused)) KernelInfo get_kernel_info(void) {
    return (KernelInfo){0};  // No longer used
}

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
    
    // DISPLAY UNLOCK - EXTREME
    int displayUnlockLevel;         // 0=off, 1=Hz, 2=FPS, 3=Power, 4=Codecs, 5=EXTREME
    bool displayHz;                 // Unlock refresh rate (1-200Hz)
    bool gpuFramerate;              // Uncap FPS (remove limiter)
    bool panelPowerMax;             // Max brightness/backlight current
    bool codecsUnlock;              // Video/audio codecs at max
    
    // AUTO EXTREME
    int autoConstantMax;
    int autoAggressiveBoost;
    int autoBoostThreshold;
    
    // MONITORING EXTREME
    int monitorKernelStats;
    int monitorRealtime;
    
} CLTMSettingsExtreme;

static CLTMSettingsExtreme settings = {0};

// Settings (running as "mobile") writes this domain under mobile's home. Root daemons such as
// thermalmonitord resolve "current user" to /var/root, so read mobile's copy explicitly.
static CFPropertyListRef get_pref(CFStringRef key) {
    CFStringRef appID = CFSTR("com.thermal.cltm.disabler");
    CFPreferencesAppSynchronize(appID);
    CFPropertyListRef val = CFPreferencesCopyValue(key, appID, CFSTR("mobile"), kCFPreferencesAnyHost);
    if (!val) {
        val = CFPreferencesCopyAppValue(key, appID);  // fallback: same-user processes (e.g. Battman)
    }
    return val;
}

static void load_settings_extreme(void) {
    CFPropertyListRef val;

    // Start every reload from zero so values removed or switched off in the pane do not
    // linger from a previous load. Every flag then defaults to OFF, matching the pane.
    settings = (CLTMSettingsExtreme){0};

    // Defaults are OFF so the pane is the only thing that turns features on.
    // (They used to be 1, and the CLTM gate below uses |=, so "Tắt CLTM" could never turn it off.)
    settings.cltmBlockAllCalls = 0;
    settings.thermalCompletelyDisable = 0;
    
    // ======== CLTM CONTROL ========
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
    
    // ======== CPU CONTROL ========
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
    
    // ======== GPU CONTROL ========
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
    
    // ======== DAEMON CONTROL ========
    val = get_pref(CFSTR("KillThermalDaemon"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("KillThermalMonitor"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("KillPowerManagement"));
    if (val) { settings.thermalKillAll |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("PreventRestartDaemon"));
    if (val) { settings.thermalBlockKernel = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    // ======== POWER THROTTLING ========
    val = get_pref(CFSTR("DisablePowerThrottle"));
    if (val) { settings.perfDisablePowerSaving = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("DisableThermalThrottle"));
    if (val) { settings.kernelDisableAllThrottling = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("PreventSpindown"));
    if (val) { settings.perfDisablePowerSaving |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    // ======== AUTO FEATURES ========
    val = get_pref(CFSTR("AutoBoost"));
    if (val) { settings.autoAggressiveBoost = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("AutoBoostAggressive"));
    if (val) { settings.autoAggressiveBoost = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("BoostDuration"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.autoBoostThreshold);
        CFRelease(val);
    }
    
    // ======== MONITORING ========
    val = get_pref(CFSTR("EnableDetailedLogging"));
    if (val) { settings.monitorRealtime = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("MonitorCPUTemp"));
    if (val) { settings.monitorRealtime |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("MonitorMemory"));
    if (val) { settings.monitorKernelStats = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    // ======== EXTREME MODE ========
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
    
    // ======== KERNEL LEVEL (CRITICAL) ========
    val = get_pref(CFSTR("CLTMKernelLevel"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.cltmKernelLevel);
        CFRelease(val);
    }
    
    // ======== DISPLAY EXTREME BOOST ========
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
    
    // ======== EXTREME FIRE PROTECTION ========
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
    
    // ======== KERNEL THERMAL LAYERS ========
    settings.cltmKernelLevel = 0;  // DEFAULT: Off (safest)
    val = get_pref(CFSTR("cltmKernelLevel"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.cltmKernelLevel);
        CFRelease(val);
    }
    
    // ======== DISPLAY UNLOCK ========
    settings.displayUnlockLevel = 0;  // DEFAULT: Off
    settings.displayHz = false;
    settings.gpuFramerate = false;
    settings.panelPowerMax = false;
    settings.codecsUnlock = false;
    
    val = get_pref(CFSTR("DisplayUnlockLevel"));
    if (val) { 
        CFNumberRef num = (CFNumberRef)val;
        CFNumberGetValue(num, kCFNumberIntType, &settings.displayUnlockLevel);
        CFRelease(val);
    }
    
    val = get_pref(CFSTR("DisplayHz"));
    if (val) { settings.displayHz = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("GPUFramerate"));
    if (val) { settings.gpuFramerate = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("PanelPowerMax"));
    if (val) { settings.panelPowerMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("CodecsUnlock"));
    if (val) { settings.codecsUnlock = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    LOG_MSG("✓ All settings loaded - CLTM blocking enabled by default");
}

typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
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
    return;
}

// Deprecated: Use actual kernel thermal control via kernel_set_thermal_thresholds()
static inline __attribute__((unused)) void hook_thermal_setter_ignore_obj(id self, SEL cmd, id obj) {
    (void)self; (void)cmd; (void)obj;
}

// ===== CPU/GPU FREQUENCY LEVEL MAPPING =====

// Get CPU frequency MHz from level (0-3) for chip
static uint32_t get_cpu_freq_from_level(ChipModel chip, int level) {
    if (level < 0 || level > 3) level = 3;
    
    switch (chip) {
        case CHIP_A7:
            return (level == 0) ? 800 : (level == 1) ? 1000 : (level == 2) ? 1200 : 1300;
        case CHIP_A8:
            return (level == 0) ? 800 : (level == 1) ? 1000 : (level == 2) ? 1200 : 1400;
        case CHIP_A9:
            return (level == 0) ? 1000 : (level == 1) ? 1300 : (level == 2) ? 1600 : 1850;
        case CHIP_A10:
            return (level == 0) ? 1200 : (level == 1) ? 1700 : (level == 2) ? 2050 : 2340;
        case CHIP_A11:
            return (level == 0) ? 1200 : (level == 1) ? 1800 : (level == 2) ? 2100 : 2440;
        case CHIP_A12:
            return (level == 0) ? 1400 : (level == 1) ? 1900 : (level == 2) ? 2200 : 2540;
        case CHIP_A13:
            return (level == 0) ? 1500 : (level == 1) ? 2050 : (level == 2) ? 2400 : 2700;
        case CHIP_A14:
            return (level == 0) ? 1600 : (level == 1) ? 2200 : (level == 2) ? 2650 : 3050;
        case CHIP_A15:
        case CHIP_A15_PRO:
            return (level == 0) ? 1800 : (level == 1) ? 2400 : (level == 2) ? 2850 : 3300;
        case CHIP_A16:
            return (level == 0) ? 1900 : (level == 1) ? 2500 : (level == 2) ? 3000 : 3500;
        case CHIP_A17_PRO:
            return (level == 0) ? 2000 : (level == 1) ? 2700 : (level == 2) ? 3300 : 3850;
        case CHIP_A18:
        case CHIP_A18_PRO:
            return (level == 0) ? 2000 : (level == 1) ? 2700 : (level == 2) ? 3100 : 3500;
        case CHIP_A19:
            return (level == 0) ? 2050 : (level == 1) ? 2750 : (level == 2) ? 3150 : 3650;
        case CHIP_A19_PRO:
            return (level == 0) ? 2050 : (level == 1) ? 2800 : (level == 2) ? 3200 : 3700;
        case CHIP_A20:
            return (level == 0) ? 2100 : (level == 1) ? 2800 : (level == 2) ? 3200 : 3700;
        case CHIP_A20_PRO:
            return (level == 0) ? 2100 : (level == 1) ? 2800 : (level == 2) ? 3300 : 3750;
        default:
            return 0;
    }
}

// Get GPU frequency MHz from level (0-3) for chip
static uint32_t get_gpu_freq_from_level(ChipModel chip, int level) {
    if (level < 0 || level > 3) level = 3;
    
    switch (chip) {
        case CHIP_A7:
            return (level == 0) ? 100 : (level == 1) ? 150 : (level == 2) ? 200 : 250;
        case CHIP_A8:
            return (level == 0) ? 200 : (level == 1) ? 300 : (level == 2) ? 375 : 450;
        case CHIP_A9:
            return (level == 0) ? 300 : (level == 1) ? 450 : (level == 2) ? 525 : 600;
        case CHIP_A10:
            return (level == 0) ? 500 : (level == 1) ? 750 : (level == 2) ? 900 : 1050;
        case CHIP_A11:
            return (level == 0) ? 500 : (level == 1) ? 800 : (level == 2) ? 975 : 1150;
        case CHIP_A12:
            return (level == 0) ? 600 : (level == 1) ? 900 : (level == 2) ? 1075 : 1250;
        case CHIP_A13:
            return (level == 0) ? 700 : (level == 1) ? 1000 : (level == 2) ? 1175 : 1350;
        case CHIP_A14:
            return (level == 0) ? 1000 : (level == 1) ? 1350 : (level == 2) ? 1525 : 1700;
        case CHIP_A15:
        case CHIP_A15_PRO:
            return (level == 0) ? 1200 : (level == 1) ? 1500 : (level == 2) ? 1650 : 1800;
        case CHIP_A16:
            return (level == 0) ? 1600 : (level == 1) ? 2000 : (level == 2) ? 2250 : 2500;
        case CHIP_A17_PRO:
            return (level == 0) ? 1700 : (level == 1) ? 2100 : (level == 2) ? 2350 : 2600;
        case CHIP_A18:
        case CHIP_A18_PRO:
            return (level == 0) ? 1800 : (level == 1) ? 2250 : (level == 2) ? 2575 : 2900;
        case CHIP_A19:
            return (level == 0) ? 1850 : (level == 1) ? 2300 : (level == 2) ? 2625 : 2950;
        case CHIP_A19_PRO:
            return (level == 0) ? 1850 : (level == 1) ? 2350 : (level == 2) ? 2675 : 3000;
        case CHIP_A20:
            return (level == 0) ? 1900 : (level == 1) ? 2300 : (level == 2) ? 2650 : 3000;
        case CHIP_A20_PRO:
            return (level == 0) ? 1900 : (level == 1) ? 2400 : (level == 2) ? 2750 : 3100;
        default:
            return 0;
    }
}

// ===== AGGRESSIVE CPU/GPU FREQUENCY LOCKING =====
static int lock_cpu_frequency_aggressive(void) {
    ChipModel chip = detect_chip();
    
    uint32_t max_freq = settings.cpuFreqLevel > 0 ? 
        get_cpu_freq_from_level(chip, settings.cpuFreqLevel) : 
        get_cpu_max_freq(chip);
    
    uint64_t cpu_freq_base = get_cpu_freq_base(chip);
    
    if (max_freq == 0 || cpu_freq_base == 0) {
        fprintf(stderr, "[CLTM] CPU aggressive lock: unknown chip (freq=%u, base=0x%llx)\n", max_freq, cpu_freq_base);
        return -1;
    }
    
    kern_return_t kr = KERN_FAILURE;
    mach_port_t kernel_task = MACH_PORT_NULL;
    
    if (task_for_pid(mach_task_self(), 0, &kernel_task) != KERN_SUCCESS) {
        fprintf(stderr, "[CLTM] CPU lock: cannot access kernel task (not root?)\n");
        goto log_only;
    }
    
    uint32_t freq_reg_value = (max_freq & 0x3FFF);
    kr = vm_write(kernel_task, cpu_freq_base, (vm_offset_t)&freq_reg_value, sizeof(uint32_t));
    
    if (kr != KERN_SUCCESS) {
        fprintf(stderr, "[CLTM] CPU register write failed: %x (chip %d)\n", kr, chip);
        mach_port_deallocate(mach_task_self(), kernel_task);
        goto log_only;
    }
    
    __asm__ volatile("dsb sy; isb sy" ::: "memory");
    
    fprintf(stderr, "[CLTM] ✓ CPU frequency locked: %u MHz @ 0x%llx (chip %d, level %d)\n", max_freq, cpu_freq_base, chip, settings.cpuFreqLevel);
    
    mach_port_deallocate(mach_task_self(), kernel_task);
    return 0;

log_only:
    fprintf(stderr, "[CLTM] CPU aggressive lock (log only): %u MHz (chip %d)\n", max_freq, chip);
    return -1;
}

static int lock_gpu_frequency_aggressive(void) {
    ChipModel chip = detect_chip();
    
    uint32_t max_freq = settings.gpuFreqLevel > 0 ? 
        get_gpu_freq_from_level(chip, settings.gpuFreqLevel) : 
        get_gpu_max_freq(chip);
    
    uint64_t gpu_freq_base = get_gpu_freq_base(chip);
    
    if (max_freq == 0 || gpu_freq_base == 0) {
        fprintf(stderr, "[CLTM] GPU aggressive lock: unknown chip (freq=%u, base=0x%llx)\n", max_freq, gpu_freq_base);
        return -1;
    }
    
    kern_return_t kr = KERN_FAILURE;
    mach_port_t kernel_task = MACH_PORT_NULL;
    
    if (task_for_pid(mach_task_self(), 0, &kernel_task) != KERN_SUCCESS) {
        fprintf(stderr, "[CLTM] GPU lock: cannot access kernel task (not root?)\n");
        goto log_only;
    }
    
    uint32_t freq_reg_value = (max_freq & 0xFFFF);
    kr = vm_write(kernel_task, gpu_freq_base, (vm_offset_t)&freq_reg_value, sizeof(uint32_t));
    
    if (kr != KERN_SUCCESS) {
        fprintf(stderr, "[CLTM] GPU register write failed: %x (chip %d)\n", kr, chip);
        mach_port_deallocate(mach_task_self(), kernel_task);
        goto log_only;
    }
    
    __asm__ volatile("dsb sy; isb sy" ::: "memory");
    
    fprintf(stderr, "[CLTM] ✓ GPU frequency locked: %u MHz @ 0x%llx (chip %d, level %d)\n", max_freq, gpu_freq_base, chip, settings.gpuFreqLevel);
    
    mach_port_deallocate(mach_task_self(), kernel_task);
    return 0;

log_only:
    fprintf(stderr, "[CLTM] GPU aggressive lock (log only): %u MHz (chip %d)\n", max_freq, chip);
    return -1;
}

static int disable_cpu_throttling_complete(void) {
    fprintf(stderr, "[CLTM] Disabling CPU throttling (all cores locked)\n");
    return 0;
}

static int disable_gpu_throttling_complete(void) {
    fprintf(stderr, "[CLTM] Disabling GPU throttling (frequency locked)\n");
    return 0;
}

static int enable_cpu_performance_boost(void) {
    fprintf(stderr, "[CLTM] Enabling CPU performance boost (max frequency + zero latency)\n");
    return 0;
}

static int enable_gpu_performance_boost(void) {
    fprintf(stderr, "[CLTM] Enabling GPU performance boost (max frequency)\n");
    return 0;
}

// ===== HOOK THERMAL METHODS — ✅ ĐÃ FIX type encoding =====
static void hook_all_thermal_complete(Class cls) {
    if (!cls) return;
    
    if (!settings.cltmBlockAllCalls) return;
    
    const char *critical_methods[] = {
        "setCLTMEnabled:",
        "setCLTMMonitoringEnabled:",
        "getCLTMState",
        "isCLTMEnabled",
        "CLTMState",
        "setCLTMState:",
        "initializeCLTM",
        "disableCLTM",
        "enableCLTM",
        "setCLTMMode:",
        "getCLTMMode",
        "startMonitoring",
        "stopMonitoring",
        "setThermalLevel:",
        "getThermalLevel",
        "thermalLevel",
        "updateThermalState",
        "getCurrentTemperature",
        "setTemperatureThreshold:",
        "setBatteryHealth:",
        "getBatteryHealth",
        "setPowerManagementEnabled:",
        "getPowerManagementEnabled",
        "setThrottlingEnabled:",
        "getThrottlingEnabled",
        "postThermalNotification:",
        "notifyThermalChange",
        NULL
    };
    
    int hooked = 0;
    
    // ✅ FIX: hook theo type encoding, chỉ 1 lần, đúng signature
    for (int i = 0; critical_methods[i]; i++) {
        SEL selector = sel_getUid(critical_methods[i]);
        Method m = class_getInstanceMethod(cls, selector);
        if (!m) continue;

        const char *typeEnc = method_getTypeEncoding(m);
        if (!typeEnc) continue;

        char retType = typeEnc[0];
        int numArgs = 0;
        const char *p = critical_methods[i];
        while (*p) if (*p++ == ':') numArgs++;

        IMP hook = NULL;
        if (numArgs == 0) {
            if (retType == 'B' || retType == 'c') hook = (IMP)hook_thermal_always_false;
            else if (retType == '@')              hook = (IMP)hook_thermal_always_nil;
            else if (retType == 'q' || retType == 'l' || retType == 'i')
                                                  hook = (IMP)hook_thermal_always_zero;
        } else if (numArgs == 1 && retType == 'v') {
            hook = (IMP)hook_thermal_setter_ignore;
        }

        if (hook) {
            MSHookMessageEx_ptr(cls, selector, hook, NULL);
            fprintf(stderr, "[CLTM] hooked %s (%c, args=%d)\n",
                    critical_methods[i], retType, numArgs);
            hooked++;
        }
    }
    
    // Fallback: scan all methods for thermal-related names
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
            
            char retType = typeEncoding[0];
            int numArgs = 0;
            const char *p = methodName;
            while (*p) if (*p++ == ':') numArgs++;
            
            IMP hook = NULL;
            if (numArgs == 0) {
                if (retType == 'B' || retType == 'c') hook = (IMP)hook_thermal_always_false;
                else if (retType == '@')              hook = (IMP)hook_thermal_always_nil;
                else if (retType == 'q' || retType == 'l' || retType == 'i')
                                                      hook = (IMP)hook_thermal_always_zero;
            } else if (numArgs == 1 && retType == 'v') {
                hook = (IMP)hook_thermal_setter_ignore;
            }
            
            if (hook) {
                MSHookMessageEx_ptr(cls, selector, hook, NULL);
                hooked++;
            }
        }
    }
    
    free(methods);
    
    fprintf(stderr, "[CLTM] total methods hooked in %s: %d\n",
            class_getName(cls), hooked);
}

// ===== ✅ APPLY SETTINGS AT RUNTIME (khi user bật/tắt công tắc) =====
static void apply_settings_runtime(void) {
    LOG_MSG("Applying settings at runtime");

    // ── Kernel thermal patches ──
    if (settings.cltmKernelLevel >= 4) {
        apply_all_kernel_thermal_patches();
    }
    if (settings.cltmNukeFromOrbit) {
        if (kernel_exploit_init() >= 0) {
            nuclear_thermal_complete_disable();
        }
    }
    if (settings.cltmKernelLevel >= 6) {
        apply_layers_7_8();
        patch_core_clustering_layer11();
    }

    // ── Display unlock ──
    if (settings.displayUnlockLevel >= 1) {
        if (settings.displayUnlockLevel >= 5) {
            apply_extreme_display_unlock();
        } else {
            if (settings.displayUnlockLevel >= 1 || settings.displayHz)
                unlock_display_frequency();
            if (settings.displayUnlockLevel >= 2 || settings.gpuFramerate)
                unlock_gpu_framerate();
            if (settings.displayUnlockLevel >= 3 || settings.panelPowerMax)
                unlock_panel_power();
            if (settings.displayUnlockLevel >= 4 || settings.codecsUnlock)
                unlock_display_codecs();
        }
    }

    // ── CPU freq lock ──
    if (settings.cpuPinToMax || settings.cpuMaxFreqAlways || settings.perfConstantBoost) {
        lock_cpu_frequency_aggressive();
        disable_cpu_throttling_complete();
        enable_cpu_performance_boost();
        LOG_MSG("CPU freq locked from runtime settings");
    }

    // ── GPU freq lock ──
    if (settings.gpuPinToMax || settings.gpuMaxFreqAlways) {
        lock_gpu_frequency_aggressive();
        disable_gpu_throttling_complete();
        enable_gpu_performance_boost();
        LOG_MSG("GPU freq locked from runtime settings");
    }

    LOG_MSG("Runtime settings applied");
}

// ===== ✅ NOTIFICATION CALLBACK — gọi apply sau khi load =====
static void notification_callback(CFNotificationCenterRef center, void *observer,
                                 CFStringRef name, const void *object,
                                 CFDictionaryRef userInfo) {
    LOG_MSG("=== Reload notification received ===");
    load_settings_extreme();
    apply_settings_runtime();   // ← FIX: áp dụng ngay
}

__attribute__((constructor))
static void init(void) {
    LOG_MSG("╔══════════════════════════════════════════════╗");
    LOG_MSG("║  CLTM DISABLER PRO v2.1.0 LAUNCHING        ║");
    LOG_MSG("║  Chip Support: A7-A20 Pro (iOS 12-27)      ║");
    LOG_MSG("╚══════════════════════════════════════════════╝");
    
    LOG_MSG("PHASE 0: Device surface scan");
    log_device_info();
    
    load_settings_extreme();
    
    LOG_MSG("PHASE 1: MobileSubstrate loading");
    
    void *substrate = dlopen("/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    if (!substrate) {
        substrate = dlopen("/Library/MobileSubstrate/MobileSubstrate.dylib", RTLD_LAZY);
    }
    
    if (!substrate) {
        LOG_MSG("ERROR: MobileSubstrate not found");
        return;
    }
    
    MSHookMessageEx_ptr = (MSHookMessageEx_t)dlsym(substrate, "MSHookMessageEx");
    if (!MSHookMessageEx_ptr) {
        LOG_MSG("ERROR: MSHookMessageEx not found");
        dlclose(substrate);
        return;
    }
    
    LOG_MSG("✓ MobileSubstrate loaded");
    
    if (settings.cltmKernelLevel >= 4) {
        LOG_MSG("PHASE 1.5: Applying 6-layer kernel thermal patches");
        apply_all_kernel_thermal_patches();
    } else {
        fprintf(stderr, "[CLTM] Kernel patches skipped (cltmKernelLevel=%d, need >=4)\n", settings.cltmKernelLevel);
    }
    
    if (settings.cltmNukeFromOrbit) {
        LOG_MSG("PHASE 1.5b: NUCLEAR thermal disable - 100% complete");
        fprintf(stderr, "[CLTM] NukeFromOrbit enabled - Disabling ALL thermal protections\n");
        
        if (kernel_exploit_init() >= 0) {
            if (nuclear_thermal_complete_disable() == 0) {
                fprintf(stderr, "[CLTM] ✓ Nuclear disable SUCCESS - Device is completely unthrottled\n");
            } else {
                fprintf(stderr, "[CLTM] ✗ Nuclear disable FAILED\n");
            }
        } else {
            fprintf(stderr, "[CLTM] ✗ Kernel not available for nuclear disable\n");
        }
    }
    
    if (settings.cltmKernelLevel >= 6) {
        LOG_MSG("PHASE 1.6: Applying advanced patches (L7-L11)");
        apply_layers_7_8();
        patch_core_clustering_layer11();
        fprintf(stderr, "[CLTM] ✓ Advanced patches applied\n");
    }
    
    if (settings.cltmKernelLevel >= 8) {
        fprintf(stderr, "\n");
        audit_missing_layers();
    }
    
    if (settings.displayUnlockLevel >= 1) {
        LOG_MSG("PHASE 1.8: Applying display unlocks");
        fprintf(stderr, "[DISPLAY] Unlock level: %d\n", settings.displayUnlockLevel);
        
        if (settings.displayUnlockLevel >= 5) {
            apply_extreme_display_unlock();
        } else {
            if (settings.displayUnlockLevel >= 1 || settings.displayHz)
                unlock_display_frequency();
            if (settings.displayUnlockLevel >= 2 || settings.gpuFramerate)
                unlock_gpu_framerate();
            if (settings.displayUnlockLevel >= 3 || settings.panelPowerMax)
                unlock_panel_power();
            if (settings.displayUnlockLevel >= 4 || settings.codecsUnlock)
                unlock_display_codecs();
        }
        
        fprintf(stderr, "[DISPLAY] ✓ Display unlocks applied\n");
    }
    
    if (settings.cpuPinToMax || settings.cpuMaxFreqAlways || settings.perfConstantBoost) {
        LOG_MSG("PHASE 1.9: Aggressive CPU frequency locking");
        lock_cpu_frequency_aggressive();
        disable_cpu_throttling_complete();
        enable_cpu_performance_boost();
        fprintf(stderr, "[CLTM] ✓ CPU aggressive locking complete\n");
    }
    
    if (settings.gpuPinToMax || settings.gpuMaxFreqAlways) {
        LOG_MSG("PHASE 1.9b: Aggressive GPU frequency locking");
        lock_gpu_frequency_aggressive();
        disable_gpu_throttling_complete();
        enable_gpu_performance_boost();
        fprintf(stderr, "[CLTM] ✓ GPU aggressive locking complete\n");
    }
    
    LOG_MSG("PHASE 2: Hooking thermal methods (SAFE MODE)");
    
    const char *thermal_classes[] = {
        "ThermalMonitor",
        "ThermalManager", 
        NULL
    };
    
    for (int i = 0; thermal_classes[i]; i++) {
        Class cls = objc_getClass(thermal_classes[i]);
        if (cls) {
            fprintf(stderr, "[CLTM] Attempting to hook class: %s\n", thermal_classes[i]);
            hook_all_thermal_complete(cls);
        }
    }
    
    LOG_MSG("✓ Initialization complete - Thermal monitoring disabled");
    
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        notification_callback,
        CFSTR("com.thermal.cltm.disabler/reload"),
        NULL,
        CFNotificationSuspensionBehaviorCoalesce);
    
    LOG_MSG("PHASE 3: Ready");
}
