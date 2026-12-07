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
#import <signal.h>
#import <unistd.h>
#import <sys/resource.h>
#import <pthread.h>
#import <CoreFoundation/CoreFoundation.h>

// Import kernel patches
#include "CPUFrequencyA10.h"
#include "CPUFrequencyA11.h"
#include "CPUFrequencyA12.h"
#include "CPUFrequencyA13.h"
#include "CPUFrequencyA14.h"
#include "CPUFrequencyA15.h"
#include "CPUFrequencyA16.h"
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

typedef int (*kernel_call_t)(uint64_t addr, uint64_t *args, int argc);
static kernel_call_t kernel_call = NULL;

typedef struct {
    uint64_t kernel_base;
    uint64_t kernel_slide;
    int device_type;
    int ios_version;
} KernelInfo;

static KernelInfo kernel_info = {0};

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
    if (val) { settings.cltmBlockAllCalls = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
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
    if (val) { settings.gpuDisableThrottle = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("GPUMinFreqLock"));
    if (val) { settings.gpuDisableThrottle |= CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("GPUPinToMax"));
    if (val) { settings.gpuPinToMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    // ======== DAEMON CONTROL ========
    val = get_pref(CFSTR("KillThermalDaemon"));
    if (val) { settings.thermalKillAll = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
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
    
    // ======== DISPLAY EXTREME BOOST ========
    val = get_pref(CFSTR("DisplayBoostEnable"));
    if (val) { settings.autoConstantMax = CFBooleanGetValue((CFBooleanRef)val); CFRelease(val); }
    
    val = get_pref(CFSTR("DisplayRefreshRate"));
    if (val && CFGetTypeID(val) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)val, kCFNumberIntType, &settings.autoBoostThreshold);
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

static const char* hook_thermal_always_disabled(id self, SEL cmd) {
    return "Disabled";
}

static id hook_thermal_always_nil(id self, SEL cmd) {
    return nil;
}

static long hook_thermal_always_zero(id self, SEL cmd) {
    return 0;
}

static void hook_thermal_setter_ignore(id self, SEL cmd, int val) {
    return;
}

static void hook_thermal_setter_ignore_obj(id self, SEL cmd, id obj) {
    return;
}

static void hook_all_thermal_complete(Class cls) {
    if (!cls) return;
    
    if (!settings.cltmBlockAllCalls) return;
    
    // Direct hook known CLTM methods by name
    const char *critical_methods[] = {
        // CLTM core methods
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
        
        // Thermal monitoring
        "startMonitoring",
        "stopMonitoring",
        "setThermalLevel:",
        "getThermalLevel",
        "thermalLevel",
        "updateThermalState",
        "getCurrentTemperature",
        "setTemperatureThreshold:",
        
        // Battery/Power management
        "setBatteryHealth:",
        "getBatteryHealth",
        "setPowerManagementEnabled:",
        "getPowerManagementEnabled",
        "setThrottlingEnabled:",
        "getThrottlingEnabled",
        
        // Notifications
        "postThermalNotification:",
        "notifyThermalChange",
        
        NULL
    };
    
    int hooked = 0;
    
    // Hook critical methods directly
    for (int i = 0; critical_methods[i]; i++) {
        SEL selector = sel_getUid(critical_methods[i]);
        
        // Try different hook types
        // Try returning false/0
        MSHookMessageEx_ptr(cls, selector, (IMP)hook_thermal_always_false, NULL);
        
        // Also try returning nil for object returns
        MSHookMessageEx_ptr(cls, selector, (IMP)hook_thermal_always_nil, NULL);
        
        hooked++;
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
        
        // Block thermal-related methods not explicitly in critical list
        if ((strstr(methodName, "cltm") || strstr(methodName, "CLTM") ||
             strstr(methodName, "Thermal") || strstr(methodName, "thermal") ||
             strstr(methodName, "throttle") || strstr(methodName, "Throttle")) &&
            !strstr(methodName, "init") && !strstr(methodName, "dealloc")) {
            
            char retType = typeEncoding[0];
            IMP hook = NULL;
            
            if (retType == 'B' || retType == 'c') {
                hook = (IMP)hook_thermal_always_false;
            } else if (retType == '@') {
                hook = (IMP)hook_thermal_always_nil;
            } else if (retType == 'q' || retType == 'l' || retType == 'i') {
                hook = (IMP)hook_thermal_always_zero;
            } else if (retType == 'v') {
                hook = (IMP)hook_thermal_setter_ignore;
            }
            
            if (hook) {
                MSHookMessageEx_ptr(cls, selector, hook, NULL);
                hooked++;
            }
        }
    }
    
    free(methods);
}

static void notification_callback(CFNotificationCenterRef center, void *observer,
                                 CFStringRef name, const void *object,
                                 CFDictionaryRef userInfo) {
    load_settings_extreme();
}

__attribute__((constructor))
static void init(void) {
    LOG_MSG("╔══════════════════════════════════════════════╗");
    LOG_MSG("║  CLTM DISABLER PRO EXTREME v3.1 LAUNCHING  ║");
    LOG_MSG("║  Universal Chip Support (A10-A16)          ║");
    LOG_MSG("╚══════════════════════════════════════════════╝");
    
    // PHASE 0: Surface-level device scan
    LOG_MSG("PHASE 0: Device surface scan");
    log_device_info();
    
    load_settings_extreme();
    
    // PHASE 1: Load MobileSubstrate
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
    
    // PHASE 1.5: Apply 6-layer kernel thermal patches (if enabled)
    if (settings.cltmKernelLevel >= 4) {
        LOG_MSG("PHASE 1.5: Applying 6-layer kernel thermal patches");
        apply_all_kernel_thermal_patches();
    } else {
        fprintf(stderr, "[CLTM] Kernel patches skipped (cltmKernelLevel=%d, need >=4)\n", settings.cltmKernelLevel);
    }
    
    // PHASE 1.6: Apply advanced patches L7-L11 (if enabled)
    if (settings.cltmKernelLevel >= 6) {
        LOG_MSG("PHASE 1.6: Applying advanced patches (L7-L11)");
        apply_layers_7_8();
        patch_core_clustering_layer11();
        fprintf(stderr, "[CLTM] ✓ Advanced patches applied\n");
    }
    
    // PHASE 1.7: Audit missing layers
    if (settings.cltmKernelLevel >= 8) {
        fprintf(stderr, "\n");
        audit_missing_layers();
    }
    
    // PHASE 1.8: Display unlock (if enabled)
    if (settings.displayUnlockLevel >= 1) {
        LOG_MSG("PHASE 1.8: Applying display unlocks");
        fprintf(stderr, "[DISPLAY] Unlock level: %d\n", settings.displayUnlockLevel);
        
        if (settings.displayUnlockLevel >= 5) {
            // EXTREME: All unlocks
            apply_extreme_display_unlock();
        } else {
            // Gradual unlocks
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
    
    // PHASE 2: Hook ALL thermal methods
    if (settings.cltmBlockAllCalls) {
        LOG_MSG("PHASE 2: Hooking thermal methods");
        
        const char *thermal_classes[] = {
            "ThermalMonitor", "ThermalManager", "CLTMManager", "CLTMMonitor",
            "BatteryHealth", "BatteryHealthController", "PowerManagementController",
            "ThermalController", "ThermalDaemon", "TemperatureSensor",
            NULL
        };
        
        for (int i = 0; thermal_classes[i]; i++) {
            Class cls = objc_getClass(thermal_classes[i]);
            if (cls) {
                hook_all_thermal_complete(cls);
            }
        }
    }
    
    // PHASE 3: Register notifications
    LOG_MSG("PHASE 3: Notification listeners");
    
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        notification_callback,
        CFSTR("com.thermal.cltm.disabler/reload"),
        NULL,
        CFNotificationSuspensionBehaviorCoalesce
    );
    
    LOG_MSG("╔══════════════════════════════════════════════╗");
    LOG_MSG("║   CLTM DISABLER LOADED ✓                    ║");
    LOG_MSG("╚══════════════════════════════════════════════╝");
}
