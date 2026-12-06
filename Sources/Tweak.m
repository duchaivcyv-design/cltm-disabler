#import <objc/runtime.h>
#import <os/log.h>
#import <dlfcn.h>
#import <Foundation/Foundation.h>

static os_log_t logger;

// Hook vào ThermalMonitor daemon để disable CLTM
static void (*Original_setCLTMMonitoringEnabled)(id self, SEL cmd, BOOL enabled) = NULL;
static void (*Original_initializeCLTM)(id self, SEL cmd) = NULL;
static BOOL (*Original_getCLTMState)(id self, SEL cmd) = NULL;

// Typedef for MSHookMessageEx function pointer
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

static void Hooked_setCLTMMonitoringEnabled(id self, SEL cmd, BOOL enabled) {
    os_log(logger, "CLTM: setCLTMMonitoringEnabled called with %d, forcing disabled", enabled);
    // Force disable
    if (Original_setCLTMMonitoringEnabled) {
        Original_setCLTMMonitoringEnabled(self, cmd, NO);
    }
}

static void Hooked_initializeCLTM(id self, SEL cmd) {
    os_log(logger, "CLTM: initializeCLTM called, skipping initialization");
    // Don't call original to prevent CLTM from initializing
    return;
}

static BOOL Hooked_getCLTMState(id self, SEL cmd) {
    os_log(logger, "CLTM: getCLTMState called, returning NO");
    return NO;
}

__attribute__((constructor))
static void init(void) {
    logger = os_log_create("com.thermal.cltm.disabler", "Tweak");
    os_log(logger, "CLTM Disabler tweak loaded - LurosLoaded %s", LUROS_BUILD_ID);
    
    // Load MSHookMessageEx dynamically from MobileSubstrate
    // First try loading from commonly used paths
    void *substrate = dlopen("/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    if (!substrate) {
        substrate = dlopen("/Library/MobileSubstrate/MobileSubstrate.dylib", RTLD_LAZY);
    }
    if (!substrate) {
        substrate = dlopen("@loader_path/../../Frameworks/CydiaSubstrate.framework/CydiaSubstrate", RTLD_LAZY);
    }
    
    if (substrate) {
        MSHookMessageEx_ptr = (MSHookMessageEx_t)dlsym(substrate, "MSHookMessageEx");
        if (!MSHookMessageEx_ptr) {
            os_log(logger, "Failed to load MSHookMessageEx");
            dlclose(substrate);
            return;
        }
    } else {
        os_log(logger, "Failed to load MobileSubstrate framework");
        return;
    }
    
    // Try hooking ThermalMonitor main classes using objc_getClass
    Class ThermalManager = objc_getClass("ThermalManager");
    Class TMMThermalMonitor = objc_getClass("TMMThermalMonitor");
    Class CLTMManager = objc_getClass("CLTMManager");
    
    // Hook ThermalManager methods
    if (ThermalManager) {
        // Try multiple method names for CLTM control
        SEL selectors[] = {
            @selector(setCLTMMonitoringEnabled:),
            @selector(setCLTMEnabled:),
            @selector(enableCLTMMonitoring:),
            @selector(setCLTMStateEnabled:),
            @selector(setThermalManagementEnabled:)
        };
        
        for (int i = 0; i < sizeof(selectors)/sizeof(selectors[0]); i++) {
            Method method = class_getInstanceMethod(ThermalManager, selectors[i]);
            if (method) {
                os_log(logger, "Hooking %s", sel_getName(selectors[i]));
                MSHookMessageEx_ptr(ThermalManager, selectors[i], 
                                   (IMP)Hooked_setCLTMMonitoringEnabled, 
                                   (IMP *)&Original_setCLTMMonitoringEnabled);
            }
        }
    }
    
    // Hook CLTMManager if it exists
    if (CLTMManager) {
        os_log(logger, "Found CLTMManager, hooking init");
        MSHookMessageEx_ptr(CLTMManager, @selector(init), 
                           (IMP)Hooked_initializeCLTM, 
                           (IMP *)&Original_initializeCLTM);
        
        Method getMethod = class_getInstanceMethod(CLTMManager, @selector(enabled));
        if (getMethod) {
            MSHookMessageEx_ptr(CLTMManager, @selector(enabled), 
                               (IMP)Hooked_getCLTMState, 
                               (IMP *)&Original_getCLTMState);
        }
    }
    
    // Hook TMMThermalMonitor
    if (TMMThermalMonitor) {
        os_log(logger, "Found TMMThermalMonitor, attempting hooks");
        
        SEL tmSelectors[] = {
            @selector(setCLTMEnabled:),
            @selector(enableCLTM:),
            @selector(disableCLTM)
        };
        
        for (int i = 0; i < sizeof(tmSelectors)/sizeof(tmSelectors[0]); i++) {
            Method method = class_getInstanceMethod(TMMThermalMonitor, tmSelectors[i]);
            if (method) {
                os_log(logger, "Hooking TMMThermalMonitor %s", sel_getName(tmSelectors[i]));
                MSHookMessageEx_ptr(TMMThermalMonitor, tmSelectors[i], 
                                   (IMP)Hooked_setCLTMMonitoringEnabled, 
                                   (IMP *)&Original_setCLTMMonitoringEnabled);
            }
        }
    }
    
    os_log(logger, "CLTM Disabler initialization complete");
}


