#import <objc/runtime.h>
#import <os/log.h>
#import <dlfcn.h>
#import <Foundation/Foundation.h>
#import <notify.h>

static os_log_t logger;

// MobileSubstrate hook - will be loaded dynamically
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

// Original method storage
static BOOL (*Original_enabled)(id self, SEL cmd) = NULL;
static BOOL (*Original_cltmEnabled)(id self, SEL cmd) = NULL;
static void (*Original_setCLTMEnabled)(id self, SEL cmd, BOOL enabled) = NULL;

// Hook: Return NO (disabled) for any method checking CLTM status
static BOOL Hooked_returnNO(id self, SEL cmd) {
    os_log(logger, "CLTM: %s called, returning NO", sel_getName(cmd));
    return NO;
}

// Hook: Suppress any attempts to enable CLTM
static void Hooked_suppressEnable(id self, SEL cmd, BOOL enabled) {
    os_log(logger, "CLTM: %s called with %d, forcing NO", sel_getName(cmd), enabled);
    // Don't call original - force disabled
    return;
}

// Find and hook all CLTM-related methods in a class
static void hookAllCLTMMethodsInClass(Class cls) {
    if (!cls) return;
    
    const char *className = class_getName(cls);
    os_log(logger, "Hooking class: %s", className);
    
    // Target method names that indicate CLTM functionality
    const char *targetMethods[] = {
        "enabled",
        "cltmEnabled",
        "CLTMEnabled",
        "isCLTMEnabled",
        "setCLTMEnabled:",
        "cltmMonitoringEnabled",
        "CLTMMonitoringEnabled",
        "isCLTMMonitoringEnabled",
        "setCLTMMonitoringEnabled:",
        "CLTMInitialized",
        "cltmInitialized",
        "getCLTMState",
        "CLTMState",
        "cltmState",
        "thermalManagementEnabled",
        "setThermalManagementEnabled:"
    };
    
    for (int i = 0; i < sizeof(targetMethods)/sizeof(targetMethods[0]); i++) {
        SEL sel = sel_registerName(targetMethods[i]);
        Method method = class_getInstanceMethod(cls, sel);
        
        if (method) {
            const char *typeEncoding = method_getTypeEncoding(method);
            os_log(logger, "Found method: %s (%s)", targetMethods[i], typeEncoding);
            
            // Check if it's a getter (returns BOOL) or setter (takes BOOL)
            if (typeEncoding && strlen(typeEncoding) > 1) {
                char returnType = typeEncoding[0];
                
                if (returnType == 'c' || returnType == 'B') { // char or bool getter
                    MSHookMessageEx_ptr(cls, sel, (IMP)Hooked_returnNO, NULL);
                    os_log(logger, "Hooked getter: %s to return NO", targetMethods[i]);
                } else if (returnType == 'v') { // void setter
                    MSHookMessageEx_ptr(cls, sel, (IMP)Hooked_suppressEnable, NULL);
                    os_log(logger, "Hooked setter: %s to suppress", targetMethods[i]);
                }
            }
        }
    }
}

// Try to find classes by common naming patterns
static void findAndHookClasses(void) {
    const char *classNames[] = {
        "ThermalManager",
        "CLTMManager",
        "TMMThermalMonitor",
        "ThermalMonitorManager",
        "ThermalManagerDaemon",
        "CltmManager",
        "CltmMonitor",
        "ThermalMonitorDaemon",
        "TMMManager",
        "ThermalManagement",
        "ThermalManagementController"
    };
    
    for (int i = 0; i < sizeof(classNames)/sizeof(classNames[0]); i++) {
        Class cls = objc_getClass(classNames[i]);
        if (cls) {
            os_log(logger, "Found class: %s", classNames[i]);
            hookAllCLTMMethodsInClass(cls);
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
        os_log(logger, "ERROR: Failed to load MobileSubstrate framework");
        return;
    }
    
    MSHookMessageEx_ptr = (MSHookMessageEx_t)dlsym(substrate, "MSHookMessageEx");
    if (!MSHookMessageEx_ptr) {
        os_log(logger, "ERROR: Failed to load MSHookMessageEx");
        dlclose(substrate);
        return;
    }
    
    os_log(logger, "Successfully loaded MSHookMessageEx");
    
    // Try to find and hook all CLTM-related classes
    findAndHookClasses();
    
    os_log(logger, "CLTM Disabler initialization complete");
}
