#import <objc/runtime.h>
#import <os/log.h>
#import <dlfcn.h>
#import <Foundation/Foundation.h>

static os_log_t logger;

typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

// Suppress CLTM-related getters
static BOOL Hooked_returnNO(id self, SEL cmd) {
    os_log(logger, "CLTM: %s -> NO", sel_getName(cmd));
    return NO;
}

// Suppress any boolean property that might indicate CLTM
static BOOL Hooked_returnFalse(id self, SEL cmd) {
    return NO;
}

// Suppress property returns for CLTM state values  
static id Hooked_returnNil(id self, SEL cmd) {
    os_log(logger, "CLTM: %s -> nil", sel_getName(cmd));
    return nil;
}

// Suppress string property getters for CLTM
static NSString* Hooked_returnEmpty(id self, SEL cmd) {
    os_log(logger, "CLTM: %s -> 'Disabled'", sel_getName(cmd));
    return @"Disabled";
}

static void hookPropertyInClass(Class cls, const char *propName) {
    if (!cls) return;
    
    SEL getter = sel_registerName(propName);
    Method method = class_getInstanceMethod(cls, getter);
    
    if (method) {
        const char *encoding = method_getTypeEncoding(method);
        if (encoding && strlen(encoding) > 0) {
            char retType = encoding[0];
            
            // Hook based on return type
            if (retType == 'c' || retType == 'B') { // bool
                MSHookMessageEx_ptr(cls, getter, (IMP)Hooked_returnNO, NULL);
                os_log(logger, "Hooked %s.%s (bool) -> NO", class_getName(cls), propName);
            } else if (retType == '@') { // id/object
                MSHookMessageEx_ptr(cls, getter, (IMP)Hooked_returnNil, NULL);
                os_log(logger, "Hooked %s.%s (id) -> nil", class_getName(cls), propName);
            } else if (retType == 'v') { // void
                // This is a setter, skip
            }
        }
    }
}

__attribute__((constructor))
static void init(void) {
    logger = os_log_create("com.thermal.cltm.disabler", "Tweak");
    os_log(logger, "CLTM Disabler tweak loaded - LurosLoaded %s", LUROS_BUILD_ID);
    
    // Load MSHookMessageEx dynamically
    void *substrate = dlopen("/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    if (!substrate) {
        substrate = dlopen("/Library/MobileSubstrate/MobileSubstrate.dylib", RTLD_LAZY);
    }
    if (!substrate) {
        substrate = dlopen("@loader_path/../../Frameworks/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    }
    if (!substrate) {
        substrate = dlopen("@rpath/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    }
    
    if (!substrate) {
        os_log(logger, "ERROR: Cannot load MobileSubstrate");
        return;
    }
    
    MSHookMessageEx_ptr = (MSHookMessageEx_t)dlsym(substrate, "MSHookMessageEx");
    if (!MSHookMessageEx_ptr) {
        os_log(logger, "ERROR: Cannot load MSHookMessageEx");
        dlclose(substrate);
        return;
    }
    
    // Find and hook Battery/Thermal-related UI classes
    // These are the actual display classes used by Battman and Settings
    const char *targetClasses[] = {
        "BatteryHealth",
        "BatteryHealthController",
        "BatteryUIViewController",
        "BatteryUIView",
        "ThermalUIViewController",
        "ThermalView",
        "ThermalManager",
        "CLTMManager",
        "CltmMonitor",
        "BattmanViewController",
        "HardwareTemperatureViewController",
        "SystemThermalMonitorState",
        "ThermalThrottling",
        "ThermalManager_hl",
        "CltmStateManager",
        "BatteryManagementController",
        "PowerManagementController"
    };
    
    for (int i = 0; i < sizeof(targetClasses)/sizeof(targetClasses[0]); i++) {
        Class cls = objc_getClass(targetClasses[i]);
        if (!cls) continue;
        
        os_log(logger, "Found class: %s", targetClasses[i]);
        
        // Try hooking common CLTM property patterns
        const char *propertyNames[] = {
            "cltmEnabled",
            "cltmState",
            "cltmStateString",
            "CLTMEnabled",
            "CLTMState",
            "CLTMStateString",
            "isCLTMEnabled",
            "cltmMonitoringEnabled",
            "CLTMMonitoringEnabled",
            "thermalManagementEnabled",
            "thermalState",
            "thermalStateString",
            "batteryHealth",
            "batteryHealthState",
            "thermalThrottling",
            "enabled",
            "state",
            "stateString",
            "displayString",
            "statusString"
        };
        
        for (int j = 0; j < sizeof(propertyNames)/sizeof(propertyNames[0]); j++) {
            hookPropertyInClass(cls, propertyNames[j]);
        }
    }
    
    os_log(logger, "CLTM Disabler initialization complete");
}
