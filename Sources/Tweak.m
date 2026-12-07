#import <objc/runtime.h>
#import <os/log.h>
#import <dlfcn.h>
#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>

static os_log_t logger;
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

// =============== DIRECT STRING REPLACEMENT APPROACH ===============
// Hook the actual property getter/setter that returns CLTM state string

static NSString* original_cltmStateString = NULL;

// All getters that return CLTM state return "Disabled" or empty
static NSString* hook_cltmStateString_return_disabled(id self, SEL cmd) {
    os_log(logger, "CLTM: Intercepted cltmStateString -> returning 'Disabled'");
    return @"Disabled";
}

static NSString* hook_thermal_state_return_disabled(id self, SEL cmd) {
    return @"Disabled";
}

static id hook_return_nil(id self, SEL cmd) {
    return nil;
}

static BOOL hook_return_NO(id self, SEL cmd) {
    return NO;
}

// Hook init/constructor to prevent CLTM from initializing
static void hook_init_noop(id self, SEL cmd) {
    os_log(logger, "CLTM: Blocked initialization");
    return;
}

// =============== COMPREHENSIVE HOOKING ===============
static void hook_all_methods_in_class(Class cls, const char *className) {
    if (!cls) return;
    
    unsigned int methodCount = 0;
    Method *methods = class_copyMethodList(cls, &methodCount);
    
    if (!methods) return;
    
    int hooked = 0;
    
    for (unsigned int i = 0; i < methodCount; i++) {
        SEL selector = method_getName(methods[i]);
        const char *methodName = sel_getName(selector);
        const char *typeEncoding = method_getTypeEncoding(methods[i]);
        
        if (!typeEncoding || !methodName) continue;
        
        BOOL should_hook = NO;
        
        // Priority 1: Exact matches for CLTM state properties
        if (strcmp(methodName, "cltmStateString") == 0 ||
            strcmp(methodName, "CLTMStateString") == 0 ||
            strcmp(methodName, "cltmState") == 0 ||
            strcmp(methodName, "CLTMState") == 0) {
            
            char retType = typeEncoding[0];
            if (retType == '@') {
                MSHookMessageEx_ptr(cls, selector, (IMP)hook_cltmStateString_return_disabled, NULL);
                os_log(logger, "HOOKED[%s]: %s -> 'Disabled'", className, methodName);
                hooked++;
                continue;
            }
        }
        
        // Priority 2: String state getters
        if ((strcmp(methodName, "thermalStateString") == 0 ||
             strcmp(methodName, "stateString") == 0) &&
            typeEncoding[0] == '@') {
            
            MSHookMessageEx_ptr(cls, selector, (IMP)hook_thermal_state_return_disabled, NULL);
            os_log(logger, "HOOKED[%s]: %s -> 'Disabled'", className, methodName);
            hooked++;
            continue;
        }
        
        // Priority 3: Boolean state getters
        if ((strstr(methodName, "cltm") && strstr(methodName, "enabled")) ||
            (strstr(methodName, "CLTM") && strstr(methodName, "Enabled")) ||
            strcmp(methodName, "thermalManagementEnabled") == 0) {
            
            if (typeEncoding[0] == 'B' || typeEncoding[0] == 'c') {
                MSHookMessageEx_ptr(cls, selector, (IMP)hook_return_NO, NULL);
                os_log(logger, "HOOKED[%s]: %s -> NO", className, methodName);
                hooked++;
                continue;
            }
        }
        
        // Priority 4: Init/setup methods - block them
        if (strcmp(methodName, "initializeCLTM") == 0 ||
            strcmp(methodName, "initWithCLTMMonitoring:") == 0 ||
            strcmp(methodName, "setCLTMMonitoringEnabled:") == 0) {
            
            if (typeEncoding[0] == 'v') {
                MSHookMessageEx_ptr(cls, selector, (IMP)hook_init_noop, NULL);
                os_log(logger, "HOOKED[%s]: %s -> (noop)", className, methodName);
                hooked++;
                continue;
            }
        }
    }
    
    free(methods);
    
    if (hooked > 0) {
        os_log(logger, "Class %s: hooked %d methods", className, hooked);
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
    
    os_log(logger, "Successfully loaded MSHookMessageEx");
    
    // =============== PRIORITY: Hook known CLTM classes first ===============
    const char *priority_classes[] = {
        "BatteryHealth",
        "BatteryHealthController", 
        "ThermalManager",
        "CLTMManager",
        "CltmMonitor",
        "BattmanViewController",
        "BattmanApp"
    };
    
    for (int i = 0; i < sizeof(priority_classes)/sizeof(priority_classes[0]); i++) {
        Class cls = objc_getClass(priority_classes[i]);
        if (cls) {
            os_log(logger, "PRIORITY: Found class %s", priority_classes[i]);
            hook_all_methods_in_class(cls, priority_classes[i]);
        }
    }
    
    // =============== SECONDARY: Scan ALL classes ===============
    int numClasses = objc_getClassList(NULL, 0);
    if (numClasses > 0) {
        Class *allClasses = malloc(sizeof(Class) * numClasses);
        if (allClasses) {
            int actualCount = objc_getClassList(allClasses, numClasses);
            
            os_log(logger, "Scanning %d classes for CLTM-related methods", actualCount);
            
            int found_classes = 0;
            for (int i = 0; i < actualCount; i++) {
                Class cls = allClasses[i];
                const char *className = class_getName(cls);
                
                if (strstr(className, "CLTM") || strstr(className, "Thermal") ||
                    strstr(className, "Battery") || strstr(className, "Temperature") ||
                    strstr(className, "Thermal") || strstr(className, "Heat")) {
                    
                    os_log(logger, "SECONDARY: Found class %s", className);
                    hook_all_methods_in_class(cls, className);
                    found_classes++;
                }
            }
            
            os_log(logger, "Found and processed %d thermal-related classes", found_classes);
            free(allClasses);
        }
    }
    
    os_log(logger, "CLTM Disabler initialization complete");
}
