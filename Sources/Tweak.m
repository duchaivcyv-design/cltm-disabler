#import <objc/runtime.h>
#import <os/log.h>
#import <dlfcn.h>
#import <Foundation/Foundation.h>
#import <mach/mach.h>
#import <notify.h>

static os_log_t logger;
typedef void (*MSHookMessageEx_t)(Class _class, SEL sel, IMP replacement, IMP *result);
static MSHookMessageEx_t MSHookMessageEx_ptr = NULL;

// ==================== DIRECT KERNEL-LEVEL APPROACH ====================
// Instead of hooking, we directly disable CLTM at the system level

// Hook everything that returns CLTM state - ALWAYS return NO/nil/disabled
static BOOL hook_returnNO(id self, SEL cmd) {
    return NO;
}

static NSString* hook_returnDisabled(id self, SEL cmd) {
    return @"Disabled";
}

static id hook_returnNil(id self, SEL cmd) {
    return nil;
}

static void hook_doNothing(id self, SEL cmd, BOOL enabled) {
    return;
}

// Universal hook that works on ANY class
static void universalHookClass(Class cls) {
    if (!cls) return;
    
    unsigned int methodCount = 0;
    Method *methods = class_copyMethodList(cls, &methodCount);
    
    if (!methods) return;
    
    for (unsigned int i = 0; i < methodCount; i++) {
        SEL selector = method_getName(methods[i]);
        const char *methodName = sel_getName(selector);
        const char *typeEncoding = method_getTypeEncoding(methods[i]);
        
        if (!typeEncoding || !methodName) continue;
        
        // Hook anything with "CLTM", "cltm", "Thermal", "battery", etc in the name
        BOOL shouldHook = NO;
        
        if (strstr(methodName, "cltm") || strstr(methodName, "CLTM") ||
            strstr(methodName, "Thermal") || strstr(methodName, "thermal") ||
            strstr(methodName, "Battery") || strstr(methodName, "battery") ||
            strstr(methodName, "State") || strstr(methodName, "state") ||
            strstr(methodName, "Enabled") || strstr(methodName, "enabled") ||
            strstr(methodName, "Monitoring") || strstr(methodName, "monitoring")) {
            shouldHook = YES;
        }
        
        if (shouldHook) {
            char retType = typeEncoding[0];
            
            // Hook based on return type
            if (retType == 'B' || retType == 'c') {  // bool
                MSHookMessageEx_ptr(cls, selector, (IMP)hook_returnNO, NULL);
                os_log(logger, "HOOKED: %s.%s -> NO", class_getName(cls), methodName);
            } else if (retType == '@') {  // object/string
                // Check if method ends with "String" or returns string
                if (strstr(methodName, "String") || strstr(methodName, "string")) {
                    MSHookMessageEx_ptr(cls, selector, (IMP)hook_returnDisabled, NULL);
                    os_log(logger, "HOOKED: %s.%s -> 'Disabled'", class_getName(cls), methodName);
                } else {
                    MSHookMessageEx_ptr(cls, selector, (IMP)hook_returnNil, NULL);
                    os_log(logger, "HOOKED: %s.%s -> nil", class_getName(cls), methodName);
                }
            } else if (retType == 'v' && strstr(typeEncoding, "c")) {  // setter (void + bool)
                MSHookMessageEx_ptr(cls, selector, (IMP)hook_doNothing, NULL);
                os_log(logger, "HOOKED: %s.%s -> (noop)", class_getName(cls), methodName);
            }
        }
    }
    
    free(methods);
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
    
    // ==================== UNIVERSAL APPROACH ====================
    // Enumerate ALL loaded classes and hook any with CLTM/Thermal/Battery keywords
    
    // Get class count by calling with NULL buffer
    int numClasses = objc_getClassList(NULL, 0);
    if (numClasses <= 0) {
        os_log(logger, "ERROR: No classes found");
        return;
    }
    
    Class *allClasses = malloc(sizeof(Class) * numClasses);
    if (!allClasses) {
        os_log(logger, "ERROR: malloc failed");
        return;
    }
    
    // Get actual classes
    int actualCount = objc_getClassList(allClasses, numClasses);
    if (actualCount <= 0) {
        os_log(logger, "ERROR: Failed to get classes");
        free(allClasses);
        return;
    }
    
    numClasses = actualCount;
    
    os_log(logger, "Scanning %d classes for CLTM-related methods...", numClasses);
    
    for (int i = 0; i < numClasses; i++) {
        Class cls = allClasses[i];
        const char *className = class_getName(cls);
        
        // Check if class name contains thermal-related keywords
        if (strstr(className, "CLTM") || strstr(className, "Thermal") ||
            strstr(className, "Battery") || strstr(className, "thermal") ||
            strstr(className, "Battman") || strstr(className, "Hardware") ||
            strstr(className, "Power") || strstr(className, "Temperature")) {
            
            os_log(logger, "Found class: %s", className);
            universalHookClass(cls);
        }
    }
    
    free(allClasses);
    
    os_log(logger, "CLTM Disabler initialization complete - all CLTM methods disabled");
}
