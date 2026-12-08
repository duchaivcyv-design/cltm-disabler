#import "PLRootListController.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <spawn.h>
#import <unistd.h>
#import <dispatch/dispatch.h>
#import <sys/sysctl.h>

extern char **environ;

static char kCLTMDangerWarnedKey;

@interface PSSpecifier : NSObject
+ (id)preferenceSpecifierNamed:(NSString *)title
                        target:(id)target
                           set:(SEL)set
                           get:(SEL)get
                        detail:(Class)detail
                          cell:(NSInteger)cell
                          edit:(Class)edit;
+ (id)groupSpecifierWithName:(NSString *)title;
- (void)setProperty:(id)value forKey:(NSString *)key;
- (id)propertyForKey:(NSString *)key;
- (void)setName:(NSString *)name;
@end

static NSBundle *CLTMControllerBundle(id target) {
    NSBundle *b = [NSBundle bundleForClass:[target class]];
    if (!b) {
        b = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    }
    return b;
}

static NSString *CLTMLocalized(NSString *key) {
    NSBundle *b = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    return [b localizedStringForKey:key value:key table:@"Root"];
}

// Detect chip model for frequency labels
static NSString* get_chip_name(void) {
    char model[256] = {0};
    size_t len = sizeof(model);
    sysctlbyname("hw.machine", model, &len, NULL, 0);
    NSString *machineModel = [NSString stringWithUTF8String:model];
    
    // Map to chip name (A7+ only; A5/A5X/A6 not supported)
    if ([machineModel hasPrefix:@"iPhone6"]) return @"A8/A8X";
    if ([machineModel hasPrefix:@"iPhone7"]) return @"A9/A9X";
    if ([machineModel hasPrefix:@"iPhone8"]) return @"A11";
    if ([machineModel hasPrefix:@"iPhone9"]) return @"A11";
    if ([machineModel hasPrefix:@"iPhone10,1"] || [machineModel hasPrefix:@"iPhone10,2"]) return @"A11";
    if ([machineModel hasPrefix:@"iPhone10"]) return @"A11";
    if ([machineModel hasPrefix:@"iPhone11,2"]) return @"A12";
    if ([machineModel hasPrefix:@"iPhone11,4"]) return @"A12";
    if ([machineModel hasPrefix:@"iPhone11,6"]) return @"A12";
    if ([machineModel hasPrefix:@"iPhone11,8"]) return @"A13";
    if ([machineModel hasPrefix:@"iPhone12,1"]) return @"A14";
    if ([machineModel hasPrefix:@"iPhone12,3"]) return @"A14";
    if ([machineModel hasPrefix:@"iPhone12,5"]) return @"A14";
    if ([machineModel hasPrefix:@"iPhone13,1"]) return @"A15";
    if ([machineModel hasPrefix:@"iPhone13,2"]) return @"A15";
    if ([machineModel hasPrefix:@"iPhone13,3"]) return @"A15 Pro";
    if ([machineModel hasPrefix:@"iPhone13,4"]) return @"A15 Pro";
    if ([machineModel hasPrefix:@"iPhone14,2"]) return @"A15 Pro";
    if ([machineModel hasPrefix:@"iPhone14,3"]) return @"A15 Pro";
    if ([machineModel hasPrefix:@"iPhone14,4"]) return @"A15";
    if ([machineModel hasPrefix:@"iPhone14,5"]) return @"A15";
    if ([machineModel hasPrefix:@"iPhone14,7"]) return @"A16";
    if ([machineModel hasPrefix:@"iPhone14,8"]) return @"A16";
    if ([machineModel hasPrefix:@"iPhone15,1"]) return @"A17 Pro";
    if ([machineModel hasPrefix:@"iPhone15,2"]) return @"A17 Pro";
    if ([machineModel hasPrefix:@"iPhone15,3"]) return @"A17 Pro";
    if ([machineModel hasPrefix:@"iPhone15,4"]) return @"A17 Pro";
    if ([machineModel hasPrefix:@"iPhone16,1"]) return @"A18";
    if ([machineModel hasPrefix:@"iPhone16,2"]) return @"A18";
    if ([machineModel hasPrefix:@"iPhone16,3"]) return @"A18 Pro";
    if ([machineModel hasPrefix:@"iPhone16,4"]) return @"A18 Pro";
    if ([machineModel hasPrefix:@"iPhone17,1"]) return @"A19";
    if ([machineModel hasPrefix:@"iPhone17,2"]) return @"A19";
    if ([machineModel hasPrefix:@"iPhone17,3"]) return @"A19 Pro";
    if ([machineModel hasPrefix:@"iPhone17,4"]) return @"A19 Pro";
    if ([machineModel hasPrefix:@"iPhone18,1"]) return @"A20";
    if ([machineModel hasPrefix:@"iPhone18,2"]) return @"A20";
    if ([machineModel hasPrefix:@"iPhone18,3"]) return @"A20 Pro";
    if ([machineModel hasPrefix:@"iPhone18,4"]) return @"A20 Pro";
    return @"Unknown";
}

// Get CPU frequency labels for current chip
static NSArray* get_cpu_freq_titles(void) {
    NSString *chip = get_chip_name();
    
    if ([chip hasPrefix:@"A8"]) {
        return @[@"Low (800 MHz)", @"Medium (1000 MHz)", @"High (1200 MHz)", @"Max (1400 MHz)"];
    } else if ([chip hasPrefix:@"A9"]) {
        return @[@"Low (1000 MHz)", @"Medium (1300 MHz)", @"High (1600 MHz)", @"Max (1850 MHz)"];
    } else if ([chip hasPrefix:@"A11"]) {
        return @[@"Low (1200 MHz)", @"Medium (1800 MHz)", @"High (2100 MHz)", @"Max (2440 MHz)"];
    } else if ([chip isEqualToString:@"A12"]) {
        return @[@"Low (1400 MHz)", @"Medium (1900 MHz)", @"High (2200 MHz)", @"Max (2540 MHz)"];
    } else if ([chip isEqualToString:@"A13"]) {
        return @[@"Low (1500 MHz)", @"Medium (2050 MHz)", @"High (2400 MHz)", @"Max (2700 MHz)"];
    } else if ([chip isEqualToString:@"A14"]) {
        return @[@"Low (1600 MHz)", @"Medium (2200 MHz)", @"High (2650 MHz)", @"Max (3050 MHz)"];
    } else if ([chip hasPrefix:@"A15"]) {
        return @[@"Low (1800 MHz)", @"Medium (2400 MHz)", @"High (2850 MHz)", @"Max (3300 MHz)"];
    } else if ([chip isEqualToString:@"A16"]) {
        return @[@"Low (1900 MHz)", @"Medium (2500 MHz)", @"High (3000 MHz)", @"Max (3500 MHz)"];
    } else if ([chip hasPrefix:@"A17"]) {
        return @[@"Low (2000 MHz)", @"Medium (2700 MHz)", @"High (3300 MHz)", @"Max (3850 MHz)"];
    } else if ([chip hasPrefix:@"A18"]) {
        return @[@"Low (2000 MHz)", @"Medium (2700 MHz)", @"High (3100 MHz)", @"Max (3500 MHz)"];
    } else if ([chip isEqualToString:@"A19"]) {
        return @[@"Low (2050 MHz)", @"Medium (2750 MHz)", @"High (3150 MHz)", @"Max (3650 MHz)"];
    } else if ([chip hasPrefix:@"A19 Pro"]) {
        return @[@"Low (2050 MHz)", @"Medium (2800 MHz)", @"High (3200 MHz)", @"Max (3700 MHz)"];
    } else if ([chip isEqualToString:@"A20"]) {
        return @[@"Low (2100 MHz)", @"Medium (2800 MHz)", @"High (3200 MHz)", @"Max (3700 MHz)"];
    } else if ([chip hasPrefix:@"A20 Pro"]) {
        return @[@"Low (2100 MHz)", @"Medium (2800 MHz)", @"High (3300 MHz)", @"Max (3750 MHz)"];
    }
    
    return @[@"Low", @"Medium", @"High", @"Max"];
}

// Get GPU frequency labels for current chip
static NSArray* get_gpu_freq_titles(void) {
    NSString *chip = get_chip_name();
    
    if ([chip hasPrefix:@"A8"]) {
        return @[@"Low (200 MHz)", @"Medium (300 MHz)", @"High (375 MHz)", @"Max (450 MHz)"];
    } else if ([chip hasPrefix:@"A9"]) {
        return @[@"Low (300 MHz)", @"Medium (450 MHz)", @"High (525 MHz)", @"Max (600 MHz)"];
    } else if ([chip hasPrefix:@"A11"]) {
        return @[@"Low (500 MHz)", @"Medium (800 MHz)", @"High (975 MHz)", @"Max (1150 MHz)"];
    } else if ([chip isEqualToString:@"A12"]) {
        return @[@"Low (600 MHz)", @"Medium (900 MHz)", @"High (1075 MHz)", @"Max (1250 MHz)"];
    } else if ([chip isEqualToString:@"A13"]) {
        return @[@"Low (700 MHz)", @"Medium (1000 MHz)", @"High (1175 MHz)", @"Max (1350 MHz)"];
    } else if ([chip isEqualToString:@"A14"]) {
        return @[@"Low (1000 MHz)", @"Medium (1350 MHz)", @"High (1525 MHz)", @"Max (1700 MHz)"];
    } else if ([chip hasPrefix:@"A15"]) {
        return @[@"Low (1200 MHz)", @"Medium (1500 MHz)", @"High (1650 MHz)", @"Max (1800 MHz)"];
    } else if ([chip isEqualToString:@"A16"]) {
        return @[@"Low (1600 MHz)", @"Medium (2000 MHz)", @"High (2250 MHz)", @"Max (2500 MHz)"];
    } else if ([chip hasPrefix:@"A17"]) {
        return @[@"Low (1700 MHz)", @"Medium (2100 MHz)", @"High (2350 MHz)", @"Max (2600 MHz)"];
    } else if ([chip hasPrefix:@"A18"]) {
        return @[@"Low (1800 MHz)", @"Medium (2250 MHz)", @"High (2575 MHz)", @"Max (2900 MHz)"];
    } else if ([chip isEqualToString:@"A19"]) {
        return @[@"Low (1850 MHz)", @"Medium (2300 MHz)", @"High (2625 MHz)", @"Max (2950 MHz)"];
    } else if ([chip hasPrefix:@"A19 Pro"]) {
        return @[@"Low (1850 MHz)", @"Medium (2350 MHz)", @"High (2675 MHz)", @"Max (3000 MHz)"];
    } else if ([chip isEqualToString:@"A20"]) {
        return @[@"Low (1900 MHz)", @"Medium (2300 MHz)", @"High (2650 MHz)", @"Max (3000 MHz)"];
    } else if ([chip hasPrefix:@"A20 Pro"]) {
        return @[@"Low (1900 MHz)", @"Medium (2400 MHz)", @"High (2750 MHz)", @"Max (3100 MHz)"];
    }
    
    return @[@"Low", @"Medium", @"High", @"Max"];
}

static NSInteger CLTMLanguageChoice(void) {
    CFStringRef appID = CFSTR("com.thermal.cltm.disabler");
    CFPreferencesAppSynchronize(appID);
    CFPropertyListRef value = CFPreferencesCopyAppValue(CFSTR("CLTMLanguage"), appID);
    NSInteger choice = 0;
    if (value) {
        if (CFGetTypeID(value) == CFNumberGetTypeID()) {
            int n = 0;
            CFNumberGetValue((CFNumberRef)value, kCFNumberIntType, &n);
            choice = n;
        }
        CFRelease(value);
    }
    return choice;
}

static NSInteger CLTMCellTypeFromString(NSString *cellStr) {
    if ([cellStr isEqualToString:@"PSGroupCell"]) return 0;
    if ([cellStr isEqualToString:@"PSSwitchCell"]) return 6;
    if ([cellStr isEqualToString:@"PSSliderCell"]) return 5;
    if ([cellStr isEqualToString:@"PSLinkListCell"]) return 2;
    if ([cellStr isEqualToString:@"PSLinkCell"]) return 1;
    if ([cellStr isEqualToString:@"PSButtonCell"]) return 13;
    return 1;
}

@implementation CLTMDisablerBaseController

- (NSString *)cltmPlistName {
    return @"Root";
}

- (NSArray *)cltm_fallbackSpecifiersFromPlist:(NSString *)name {
    NSBundle *bundle = CLTMControllerBundle(self);
    NSString *path = [bundle pathForResource:name ofType:@"plist"];
    if (!path) {
        NSArray *roots = [NSArray arrayWithObjects:
                          @"/var/jb/Library/PreferenceBundles",
                          @"/Library/PreferenceBundles", nil];
        for (NSString *root in roots) {
            NSString *candidate = [root stringByAppendingPathComponent:
                                   [NSString stringWithFormat:@"%@.bundle/%@.plist", name, name]];
            if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) {
                path = candidate;
                break;
            }
        }
    }
    if (!path) return nil;

    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:path];
    NSArray *rawItems = [dict objectForKey:@"items"];
    if (![rawItems isKindOfClass:[NSArray class]] || [rawItems count] == 0) return nil;

    NSMutableArray *result = [NSMutableArray arrayWithCapacity:[rawItems count]];
    SEL getterSEL = NSSelectorFromString(@"readPreferenceValue:");
    SEL setterSEL = NSSelectorFromString(@"setPreferenceValue:specifier:");

    for (NSDictionary *item in rawItems) {
        if (![item isKindOfClass:[NSDictionary class]]) continue;
        NSString *cellStr = [item objectForKey:@"cell"];
        if (!cellStr) cellStr = @"";
        NSString *label = [item objectForKey:@"label"];
        if (!label) label = @"";
        NSInteger cellType = CLTMCellTypeFromString(cellStr);

        PSSpecifier *spec = nil;
        if (cellType == 0) {
            spec = [PSSpecifier groupSpecifierWithName:label];
            id footer = [item objectForKey:@"footerText"];
            if (footer) {
                [spec setProperty:footer forKey:@"footerText"];
            }
        } else {
            Class detailClass = Nil;
            NSString *detailName = [item objectForKey:@"detail"];
            if (detailName) {
                detailClass = NSClassFromString(detailName);
            }
            spec = [PSSpecifier preferenceSpecifierNamed:label
                                                target:self
                                                   set:setterSEL
                                                   get:getterSEL
                                                detail:detailClass
                                                  cell:cellType
                                                  edit:Nil];
            for (NSString *k in item) {
                if ([k isEqualToString:@"cell"] || [k isEqualToString:@"label"]) continue;
                [spec setProperty:[item objectForKey:k] forKey:k];
            }
            if ([item objectForKey:@"defaults"] && ![spec propertyForKey:@"defaults"]) {
                [spec setProperty:[item objectForKey:@"defaults"] forKey:@"defaults"];
            }
            if ([item objectForKey:@"key"] && ![spec propertyForKey:@"key"]) {
                [spec setProperty:[item objectForKey:@"key"] forKey:@"key"];
            }
            if ([item objectForKey:@"default"] && ![spec propertyForKey:@"default"]) {
                [spec setProperty:[item objectForKey:@"default"] forKey:@"default"];
            }
            if ([item objectForKey:@"postNotification"] && ![spec propertyForKey:@"PostNotification"]) {
                [spec setProperty:[item objectForKey:@"postNotification"] forKey:@"PostNotification"];
            }
        }

        if (spec) {
            [result addObject:spec];
        }
    }
    return [result count] > 0 ? result : nil;
}

- (NSArray *)specifiers {
    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    NSArray *current = iv ? object_getIvar(self, iv) : nil;

    if (current == nil || [current count] == 0) {
        NSString *name = [self cltmPlistName];
        NSArray *loaded = [self loadSpecifiersFromPlistName:name target:self];

        if (!loaded || [loaded count] == 0) {
            loaded = [self cltm_fallbackSpecifiersFromPlist:name];
        }

        if (!loaded || [loaded count] == 0) {
            self.title = [NSString stringWithFormat:@"Empty/Missing %@", name];
            loaded = [NSArray array];
        } else {
            [self cltm_applyLanguageToSpecifiers:loaded];
            [self cltm_updateFrequencyLabels:loaded];  // Update frequency titles
        }

        if (iv) {
            object_setIvar(self, iv, loaded);
        }
        current = loaded;
    }
    return current;
}

- (void)cltm_updateFrequencyLabels:(NSArray *)specs {
    // Find CPU and GPU frequency specifiers and update their titles
    for (id spec in specs) {
        if (![spec respondsToSelector:@selector(propertyForKey:)]) continue;
        
        NSString *key = [spec propertyForKey:@"key"];
        if (!key) continue;
        
        if ([key isEqualToString:@"CPUFrequency"]) {
            NSArray *titles = get_cpu_freq_titles();
            [spec setProperty:titles forKey:@"validTitles"];
        } else if ([key isEqualToString:@"GPUFrequency"]) {
            NSArray *titles = get_gpu_freq_titles();
            [spec setProperty:titles forKey:@"validTitles"];
        }
    }
}

- (void)cltm_applyLanguageToSpecifiers:(NSArray *)specs {
    NSInteger choice = CLTMLanguageChoice();
    if (choice == 0 || [specs count] == 0) {
        return;
    }

    NSBundle *bundle = CLTMControllerBundle(self);
    NSString *plistPath = [bundle pathForResource:[self cltmPlistName] ofType:@"plist"];
    if (!plistPath) return;

    NSArray *rawItems = [[NSDictionary dictionaryWithContentsOfFile:plistPath] objectForKey:@"items"];
    if ([rawItems count] != [specs count]) {
        return;
    }

    NSDictionary *vi = nil;
    if (choice == 1) {
        NSString *stringsPath = [bundle pathForResource:[self cltmPlistName]
                                                 ofType:@"strings"
                                            inDirectory:@"vi.lproj"];
        if (stringsPath) {
            vi = [NSDictionary dictionaryWithContentsOfFile:stringsPath];
        }
    }

    for (NSUInteger i = 0; i < [specs count]; i++) {
        id spec = [specs objectAtIndex:i];
        NSDictionary *item = [rawItems objectAtIndex:i];

        NSString *label = [item objectForKey:@"label"];
        if (label && [spec respondsToSelector:@selector(setName:)]) {
            NSString *translated = [vi objectForKey:label];
            [spec setName:(translated ? translated : label)];
        }

        NSString *footer = [item objectForKey:@"footerText"];
        if (footer && [spec respondsToSelector:@selector(setProperty:forKey:)]) {
            NSString *translated = [vi objectForKey:footer];
            [spec setProperty:(translated ? translated : footer) forKey:@"footerText"];
        }

        NSArray *titles = [item objectForKey:@"validTitles"];
        if (titles && [spec respondsToSelector:@selector(setProperty:forKey:)]) {
            NSMutableArray *localized = [NSMutableArray arrayWithCapacity:[titles count]];
            for (NSString *t in titles) {
                NSString *translated = [vi objectForKey:t];
                [localized addObject:(translated ? translated : t)];
            }
            [spec setProperty:localized forKey:@"validTitles"];
        }
    }
}

@end

@implementation CLTMDisablerRootListController

- (void)confirmUserspaceReboot {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:CLTMLocalized(@"Reboot userspace?")
                                            message:CLTMLocalized(@"Turn off Wi-Fi and mobile data first to avoid revocation. Continue?")
                                     preferredStyle:UIAlertControllerStyleAlert];

    [alert addAction:[UIAlertAction actionWithTitle:CLTMLocalized(@"Cancel")
                                              style:UIAlertActionStyleCancel
                                            handler:nil]];

    [alert addAction:[UIAlertAction actionWithTitle:CLTMLocalized(@"Continue")
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            pid_t pid = 0;
            char *const argv[] = { "launchctl", "reboot", "userspace", NULL };
            posix_spawn(&pid, "/bin/launchctl", NULL, NULL, argv, environ);
        });
    }]];

    [self presentViewController:alert animated:YES completion:nil];
}

@end

@implementation CLTMDisablerNormalController

- (NSString *)cltmPlistName {
    return @"Normal";
}

@end

@implementation CLTMDisablerWarningController

- (NSString *)cltmPlistName {
    return @"Warning";
}

@end

@implementation CLTMDisablerDangerController

- (NSString *)cltmPlistName {
    return @"Danger";
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];

    if (objc_getAssociatedObject(self, &kCLTMDangerWarnedKey)) {
        return;
    }
    objc_setAssociatedObject(self, &kCLTMDangerWarnedKey, [NSNumber numberWithBool:YES], OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:CLTMLocalized(@"Dangerous settings")
                                            message:CLTMLocalized(@"These settings can overheat the device, damage hardware, or swell the battery. Continue only if you understand the risk.")
                                     preferredStyle:UIAlertControllerStyleAlert];

    [alert addAction:[UIAlertAction actionWithTitle:CLTMLocalized(@"Go back")
                                              style:UIAlertActionStyleCancel
                                            handler:^(UIAlertAction *action) {
        [self.navigationController popViewControllerAnimated:YES];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:CLTMLocalized(@"I understand, continue")
                                              style:UIAlertActionStyleDestructive
                                            handler:nil]];

    [self presentViewController:alert animated:YES completion:nil];
}

@end
