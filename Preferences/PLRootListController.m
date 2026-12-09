#import "PLRootListController.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import <spawn.h>
#import <unistd.h>
#import <dispatch/dispatch.h>
#import <sys/sysctl.h>
#import <string.h>
#import <IOKit/IOKitLib.h>
#import "../KernelPatches/FrequencyLabels.h"

extern char **environ;

static char kCLTMDangerWarnedKey;
static char kCLTMScanStartedKey;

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
    if (!b) b = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    return b;
}

static NSString *CLTMLanguagePrefix(void);

static NSString *CLTMLocalized(NSString *key) {
    NSBundle *b = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    NSString *lang = CLTMLanguagePrefix();
    NSString *langPath = [b pathForResource:lang ofType:@"lproj"];
    if (!langPath) {
        NSString *candidate = [b.bundlePath stringByAppendingPathComponent:
                               [NSString stringWithFormat:@"%@.lproj", lang]];
        if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) langPath = candidate;
    }
    if (!langPath && [lang isEqualToString:@"en"])
        langPath = [b pathForResource:@"en_SG" ofType:@"lproj"];
    if (langPath) {
        NSBundle *languageBundle = [NSBundle bundleWithPath:langPath];
        NSString *stringsPath = [languageBundle pathForResource:@"Root" ofType:@"strings"];
        NSDictionary *strings = stringsPath ? [NSDictionary dictionaryWithContentsOfFile:stringsPath] : nil;
        NSString *translated = [strings objectForKey:key];
        if ([translated isKindOfClass:[NSString class]]) return translated;
    }
    return [b localizedStringForKey:key value:key table:@"Root"];
}

// ─────────────────────────────────────────────────────────────
// LANGUAGE
// ─────────────────────────────────────────────────────────────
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

static NSString *CLTMLanguagePrefix(void) {
    NSInteger choice = CLTMLanguageChoice();
    switch (choice) {
        case 1: return @"vi";
        case 2: return @"en_SG";
        case 3: return @"zh-Hans";
        case 4: return @"zh-Hant";
        case 5: return @"ms";
        case 0:
        default: break;
    }
    NSArray<NSString *> *prefs = [NSLocale preferredLanguages];
    NSString *first = prefs.firstObject ?: @"en";
    if ([first hasPrefix:@"vi"]) return @"vi";
    if ([first hasPrefix:@"zh-Hant"] || [first hasPrefix:@"zh-TW"] || [first hasPrefix:@"zh-HK"]) return @"zh-Hant";
    if ([first hasPrefix:@"zh"]) return @"zh-Hans";
    if ([first hasPrefix:@"en-SG"] || [first hasPrefix:@"en_SG"]) return @"en_SG";
    return @"en";
}

static NSString *CLTMLevelWord(int idx, NSString *lang) {
    if ([lang hasPrefix:@"vi"]) {
        return @[@"Thấp", @"Trung bình", @"Cao", @"Tối đa"][idx];
    } else if ([lang hasPrefix:@"zh-Hans"] || [lang hasPrefix:@"zh-Hant"]) {
        return @[@"低", @"中", @"高", @"最高"][idx];
    }
    return @[@"Low", @"Medium", @"High", @"Max"][idx];
}

// ─────────────────────────────────────────────────────────────
// CHIP NAME
// ─────────────────────────────────────────────────────────────
static NSString *CLTMDeviceModel(void) {
    char model[256] = {0};
    size_t len = sizeof(model);
    if (sysctlbyname("hw.machine", model, &len, NULL, 0) != 0) return @"Unknown";
    return [NSString stringWithUTF8String:model];
}

static NSString *CLTMChipName(void) {
    switch (detect_chip()) {
        case CHIP_A7: return @"Apple A7"; case CHIP_A8: return @"Apple A8";
        case CHIP_A9: return @"Apple A9"; case CHIP_A10: return @"Apple A10 Fusion";
        case CHIP_A11: return @"Apple A11 Bionic"; case CHIP_A12: return @"Apple A12 Bionic";
        case CHIP_A13: return @"Apple A13 Bionic"; case CHIP_A14: return @"Apple A14 Bionic";
        case CHIP_A15: return @"Apple A15 Bionic"; case CHIP_A15_PRO: return @"Apple A15 Bionic (Pro GPU)";
        case CHIP_A16: return @"Apple A16 Bionic"; case CHIP_A17_PRO: return @"Apple A17 Pro";
        case CHIP_A18: return @"Apple A18"; case CHIP_A18_PRO: return @"Apple A18 Pro";
        case CHIP_A19: return @"Apple A19"; case CHIP_A19_PRO: return @"Apple A19 Pro";
        case CHIP_A20: return @"Apple A20"; case CHIP_A20_PRO: return @"Apple A20 Pro";
        default: return @"Unknown chip";
    }
}

static NSString *CLTMFrequencySummary(BOOL gpu) {
    char *low = NULL, *medium = NULL, *high = NULL, *maximum = NULL;
    if (gpu) get_gpu_freq_labels(&low, &medium, &high, &maximum);
    else get_cpu_freq_labels(&low, &medium, &high, &maximum);
    return [NSString stringWithFormat:@"%s  |  %s  |  %s  |  %s",
            low ?: "N/A", medium ?: "N/A", high ?: "N/A", maximum ?: "N/A"];
}

// ─────────────────────────────────────────────────────────────
// IOREGISTRY — đọc voltage-states thật từ PMGR
// ─────────────────────────────────────────────────────────────
static uint64_t CLTMNormalizeFreq(uint64_t raw) {
    if (raw == 0) return 0;
    if (raw >= 100000000ULL) return raw;                     // Hz
    if (raw >= 100000ULL)    return (uint64_t)raw * 1000ULL; // kHz
    return (uint64_t)raw * 1000000ULL;                        // MHz
}

static NSArray<NSNumber *> *CLTMReadVoltageStates(io_registry_entry_t entry,
                                                  CFStringRef key) {
    CFPropertyListRef property = IORegistryEntryCreateCFProperty(
        entry, key, kCFAllocatorDefault, 0);
    if (!property) return nil;

    NSMutableArray<NSNumber *> *freqs = [NSMutableArray array];
    if (CFGetTypeID(property) == CFDataGetTypeID()) {
        CFDataRef data = (CFDataRef)property;
        const uint8_t *bytes = CFDataGetBytePtr(data);
        CFIndex len = CFDataGetLength(data);
        // PMGR voltage-state entries are 8-byte tuples: frequency + voltage.
        if (bytes && len >= 8 && (len % 8) == 0) {
            NSUInteger count = (NSUInteger)(len / 8);
            for (NSUInteger i = 0; i < count; i++) {
                uint32_t rawFreq = 0;
                memcpy(&rawFreq, bytes + (i * 8), sizeof(rawFreq));
                uint64_t hz = CLTMNormalizeFreq(rawFreq);
                if (hz >= 100000000ULL && hz <= 5500000000ULL)
                    [freqs addObject:@(hz)];
            }
        }
    } else if (CFGetTypeID(property) == CFArrayGetTypeID()) {
        // Some registry providers expose the frequency list as numeric values.
        CFArrayRef values = (CFArrayRef)property;
        CFIndex count = CFArrayGetCount(values);
        for (CFIndex i = 0; i < count; i++) {
            CFTypeRef value = CFArrayGetValueAtIndex(values, i);
            if (!value || CFGetTypeID(value) != CFNumberGetTypeID()) continue;
            int64_t rawFreq = 0;
            if (!CFNumberGetValue((CFNumberRef)value, kCFNumberSInt64Type, &rawFreq) || rawFreq <= 0) continue;
            uint64_t hz = CLTMNormalizeFreq((uint64_t)rawFreq);
            if (hz >= 100000000ULL && hz <= 5500000000ULL)
                [freqs addObject:@(hz)];
        }
    }
    CFRelease(property);
    if (freqs.count == 0) return nil;

    NSArray *sorted = [freqs sortedArrayUsingSelector:@selector(compare:)];
    NSMutableArray *unique = [NSMutableArray array];
    for (NSNumber *n in sorted) {
        if (unique.count == 0 || ![unique.lastObject isEqualToNumber:n])
            [unique addObject:n];
    }
    return unique;
}

static io_registry_entry_t CLTMGetPMGREntry(void) {
    io_iterator_t iter = 0;
    CFMutableDictionaryRef match = IOServiceMatching("AppleARMIODevice");
    if (!match) return MACH_PORT_NULL;
    // Dùng 0 (MACH_PORT_NULL) thay cho kIOMainPortDefault để tương thích iOS 12-14
    if (IOServiceGetMatchingServices(0, match, &iter) != KERN_SUCCESS)
        return MACH_PORT_NULL;

    io_registry_entry_t found = MACH_PORT_NULL;
    io_registry_entry_t entry;
    while ((entry = IOIteratorNext(iter))) {
        io_name_t name;
        IORegistryEntryGetName(entry, name);
        if (strstr(name, "pmgr") != NULL) { found = entry; break; }
        IOObjectRelease(entry);
    }
    IOObjectRelease(iter);
    return found;
}

static NSArray<NSNumber *> *CLTMReadPMGRKey(io_registry_entry_t pmgr, int idx) {
    NSString *withSram = [NSString stringWithFormat:@"voltage-states%d-sram", idx];
    NSArray *f = CLTMReadVoltageStates(pmgr, (__bridge CFStringRef)withSram);
    if (f.count > 1) return f;
    NSString *plain = [NSString stringWithFormat:@"voltage-states%d", idx];
    f = CLTMReadVoltageStates(pmgr, (__bridge CFStringRef)plain);
    return f.count > 1 ? f : nil;
}

static NSArray<NSDictionary *> *CLTMReadAllClusters(io_registry_entry_t pmgr) {
    NSMutableArray<NSDictionary *> *all = [NSMutableArray array];
    for (int i = 0; i <= 15; i++) {
        NSArray<NSNumber *> *freqs = CLTMReadPMGRKey(pmgr, i);
        if (freqs.count > 1) {
            [all addObject:@{@"index": @(i), @"frequencies": freqs}];
            NSLog(@"[CLTM] PMGR voltage-states%d: %@", i, freqs);
        }
    }
    return all;
}

static uint64_t CLTMMaxFrequency(NSArray<NSNumber *> *frequencies) {
    return [(NSNumber *)frequencies.lastObject unsignedLongLongValue];
}

static NSArray<NSNumber *> *CLTMReadCacheFile(NSString *name) {
    NSArray *dirs = @[
        @"/var/mobile/Library/Preferences",
        @"/var/jb/var/mobile/Library/Preferences",
        @"/var/jb/Library/Preferences",
    ];
    for (NSString *dir in dirs) {
        NSString *p = [dir stringByAppendingPathComponent:
                       [NSString stringWithFormat:@"com.thermal.cltm.disabler.dvfs.%@.plist", name]];
        NSArray *arr = [NSArray arrayWithContentsOfFile:p];
        if (arr && arr.count > 0) {
            NSMutableArray *nums = [NSMutableArray array];
            for (id v in arr) {
                if ([v isKindOfClass:[NSNumber class]]) [nums addObject:v];
            }
            if (nums.count > 0)
                return [nums sortedArrayUsingSelector:@selector(compare:)];
        }
    }
    return nil;
}

static NSArray<NSNumber *> *CLTMGetCPUFrequencies(void) {
    io_registry_entry_t pmgr = CLTMGetPMGREntry();
    if (pmgr != MACH_PORT_NULL) {
        NSArray<NSDictionary *> *clusters = CLTMReadAllClusters(pmgr);
        IOObjectRelease(pmgr);

        // Keep the existing GPU cluster priority (9, then 8..5), but do not
        // assume the final discovered property is always the GPU cluster.
        NSInteger gpuIndex = -1;
        for (NSInteger candidate = 9; candidate >= 5; candidate--) {
            for (NSDictionary *cluster in clusters) {
                if ([[cluster objectForKey:@"index"] integerValue] != candidate) continue;
                NSArray *freqs = [cluster objectForKey:@"frequencies"];
                uint64_t maxHz = CLTMMaxFrequency(freqs);
                if (maxHz >= 100000000ULL && maxHz <= 4000000000ULL) {
                    gpuIndex = candidate;
                    break;
                }
            }
            if (gpuIndex >= 0) break;
        }

        NSArray<NSNumber *> *best = nil;
        uint64_t bestMax = 0;
        for (NSDictionary *cluster in clusters) {
            NSInteger index = [[cluster objectForKey:@"index"] integerValue];
            if (index == gpuIndex) continue;
            NSArray<NSNumber *> *freqs = [cluster objectForKey:@"frequencies"];
            uint64_t maxHz = CLTMMaxFrequency(freqs);
            if (maxHz >= 300000000ULL && maxHz <= 5500000000ULL && maxHz > bestMax) {
                bestMax = maxHz;
                best = freqs;
            }
        }
        if (best.count > 1) {
            NSLog(@"[CLTM] Selected CPU DVFS: %@ (max %.0f MHz)", best, bestMax / 1e6);
            return best;
        }
        NSLog(@"[CLTM] CPU DVFS scan: no valid PMGR cluster found");
    }

    NSArray *cached = CLTMReadCacheFile(@"cpu");
    if (cached.count > 1) return cached;
    return nil;
}

static NSArray<NSNumber *> *CLTMGetGPUFrequencies(void) {
    io_registry_entry_t pmgr = CLTMGetPMGREntry();
    if (pmgr != MACH_PORT_NULL) {
        NSArray<NSDictionary *> *clusters = CLTMReadAllClusters(pmgr);
        IOObjectRelease(pmgr);

        // Preserve the repository's existing PMGR GPU-index search order.
        for (NSInteger candidate = 9; candidate >= 5; candidate--) {
            for (NSDictionary *cluster in clusters) {
                if ([[cluster objectForKey:@"index"] integerValue] != candidate) continue;
                NSArray<NSNumber *> *freqs = [cluster objectForKey:@"frequencies"];
                uint64_t maxHz = CLTMMaxFrequency(freqs);
                if (freqs.count > 1 && maxHz >= 100000000ULL && maxHz <= 4000000000ULL) {
                    NSLog(@"[CLTM] Selected GPU DVFS index %ld: %@", (long)candidate, freqs);
                    return freqs;
                }
            }
        }
        NSLog(@"[CLTM] GPU DVFS scan: no valid PMGR GPU cluster found");
    }

    NSArray *cached = CLTMReadCacheFile(@"gpu");
    if (cached.count > 1) return cached;
    return nil;
}

static NSArray<NSString *> *CLTMTitlesFromFreqs(NSArray<NSNumber *> *freqs,
                                                NSString *lang) {
    if (!freqs || freqs.count == 0) {
        NSString *suffix = [lang hasPrefix:@"vi"] ? @" (chưa quét được)" :
                           (([lang hasPrefix:@"zh-Hans"] || [lang hasPrefix:@"zh-Hant"]) ? @"（未检测到）" : @" (not detected)");
        NSMutableArray *arr = [NSMutableArray array];
        for (int i = 0; i < 4; i++)
            [arr addObject:[CLTMLevelWord(i, lang) stringByAppendingString:suffix]];
        return arr;
    }

    NSUInteger n = freqs.count;
    NSUInteger idx[4];
    if (n >= 4) {
        idx[0] = 0;
        idx[1] = n / 3;
        idx[2] = (2 * n) / 3;
        idx[3] = n - 1;
    } else {
        for (NSUInteger i = 0; i < 4; i++)
            idx[i] = i < n ? i : n - 1;
    }

    NSMutableArray *titles = [NSMutableArray arrayWithCapacity:4];
    for (int i = 0; i < 4; i++) {
        // FIX: cast tường minh sang NSNumber
        double mhz = [(NSNumber *)freqs[idx[i]] doubleValue] / 1e6;
        NSString *word = CLTMLevelWord(i, lang);
        [titles addObject:[NSString stringWithFormat:@"%@ (%.0f MHz)", word, mhz]];
    }
    return titles;
}

// Build Preferences titles from the per-chip MHz tables already defined in
// KernelPatches/FrequencyLabels.h. Do not replace these values with PMGR data.
static NSArray *CLTMTitlesFromBuiltinLabels(BOOL gpu) {
    char *low = NULL, *medium = NULL, *high = NULL, *maximum = NULL;
    if (gpu) {
        get_gpu_freq_labels(&low, &medium, &high, &maximum);
    } else {
        get_cpu_freq_labels(&low, &medium, &high, &maximum);
    }

    const char *rawLabels[4] = { low, medium, high, maximum };
    NSMutableArray *titles = [NSMutableArray arrayWithCapacity:4];
    NSString *lang = CLTMLanguagePrefix();

    for (int i = 0; i < 4; i++) {
        const char *raw = rawLabels[i] ? rawLabels[i] : "";
        const char *paren = strchr(raw, '(');
        unsigned int mhz = 0;
        BOOL hasMHz = (paren && sscanf(paren, "(%u MHz)", &mhz) == 1 && mhz > 0);
        if (hasMHz) {
            [titles addObject:[NSString stringWithFormat:@"%@ (%u MHz)", CLTMLevelWord(i, lang), mhz]];
        } else {
            NSString *suffix = [lang hasPrefix:@"vi"] ? @" (không nhận diện chip)" :
                (([lang hasPrefix:@"zh-Hans"] || [lang hasPrefix:@"zh-Hant"]) ? @"（芯片未识别）" : @" (chip not recognized)");
            [titles addObject:[[CLTMLevelWord(i, lang) stringByAppendingString:suffix] copy]];
        }
    }

    NSLog(@"[CLTM] %@ built-in MHz table for %@: %@",
          gpu ? @"GPU" : @"CPU", CLTMDeviceModel(), titles);
    return titles;
}

static NSArray *get_cpu_freq_titles(void) {
    return CLTMTitlesFromBuiltinLabels(NO);
}

static NSArray *get_gpu_freq_titles(void) {
    return CLTMTitlesFromBuiltinLabels(YES);
}

static NSInteger CLTMCellTypeFromString(NSString *cellStr) {
    if ([cellStr isEqualToString:@"PSGroupCell"])  return 0;
    if ([cellStr isEqualToString:@"PSSwitchCell"]) return 6;
    if ([cellStr isEqualToString:@"PSSliderCell"]) return 5;
    if ([cellStr isEqualToString:@"PSLinkListCell"]) return 2;
    if ([cellStr isEqualToString:@"PSLinkCell"])   return 1;
    if ([cellStr isEqualToString:@"PSButtonCell"]) return 13;
    return 1;
}

@interface PSListController (CLTMPrivate)
- (void)reloadSpecifier:(PSSpecifier *)spec animated:(BOOL)animated;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end

// ─────────────────────────────────────────────────────────────
@implementation CLTMDisablerBaseController

- (NSString *)cltmPlistName { return @"Root"; }

- (NSArray *)cltm_fallbackSpecifiersFromPlist:(NSString *)name {
    NSBundle *bundle = CLTMControllerBundle(self);
    NSString *path = [bundle pathForResource:name ofType:@"plist"];
    if (!path) {
        NSArray *roots = @[@"/var/jb/Library/PreferenceBundles",
                           @"/Library/PreferenceBundles"];
        for (NSString *root in roots) {
            NSString *candidate = [root stringByAppendingPathComponent:
                                   [NSString stringWithFormat:@"CLTMDisablerPrefs.bundle/%@.plist", name]];
            if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) {
                path = candidate; break;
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
        NSString *cellStr = [item objectForKey:@"cell"] ?: @"";
        NSString *label   = [item objectForKey:@"label"] ?: @"";
        NSInteger cellType = CLTMCellTypeFromString(cellStr);

        PSSpecifier *spec = nil;
        if (cellType == 0) {
            spec = [PSSpecifier groupSpecifierWithName:label];
            id footer = [item objectForKey:@"footerText"];
            if (footer) [spec setProperty:footer forKey:@"footerText"];
        } else {
            Class detailClass = Nil;
            NSString *detailName = [item objectForKey:@"detail"];
            if (detailName) detailClass = NSClassFromString(detailName);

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
            if ([item objectForKey:@"defaults"] && ![spec propertyForKey:@"defaults"])
                [spec setProperty:[item objectForKey:@"defaults"] forKey:@"defaults"];
            if ([item objectForKey:@"key"] && ![spec propertyForKey:@"key"])
                [spec setProperty:[item objectForKey:@"key"] forKey:@"key"];
            if ([item objectForKey:@"default"] && ![spec propertyForKey:@"default"])
                [spec setProperty:[item objectForKey:@"default"] forKey:@"default"];
            if ([item objectForKey:@"postNotification"] && ![spec propertyForKey:@"PostNotification"])
                [spec setProperty:[item objectForKey:@"postNotification"] forKey:@"PostNotification"];
        }
        if (spec) [result addObject:spec];
    }
    return [result count] > 0 ? result : nil;
}

- (NSArray *)specifiers {
    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    NSArray *current = iv ? object_getIvar(self, iv) : nil;
    if (current && [current count]) return current;

    NSString *name = [self cltmPlistName];
    NSArray *loaded = [self loadSpecifiersFromPlistName:name target:self];
    if (!loaded || ![loaded count]) loaded = [self cltm_fallbackSpecifiersFromPlist:name];
    if (!loaded || ![loaded count]) {
        self.title = [NSString stringWithFormat:@"Empty/Missing %@", name];
        loaded = @[];
    } else {
        [self cltm_applyLanguageToSpecifiers:loaded];
        [self cltm_updateFrequencyLabels:loaded];
    }
    if (iv) object_setIvar(self, iv, loaded);
    return loaded;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];

    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    NSArray *specs = iv ? object_getIvar(self, iv) : nil;
    if (!specs) specs = [self specifiers];
    if (![specs count]) return;

    [self cltm_updateFrequencyLabels:specs];
    [self cltm_applyLanguageToSpecifiers:specs];

    for (PSSpecifier *spec in specs) {
        NSString *key = [spec propertyForKey:@"key"];
        if ([key isEqualToString:@"CPUFrequency"] || [key isEqualToString:@"GPUFrequency"]) {
            [self reloadSpecifier:spec animated:NO];
        }
    }
}

- (void)cltm_updateFrequencyLabels:(NSArray *)specs {
    for (PSSpecifier *spec in specs) {
        NSString *key = [spec propertyForKey:@"key"];
        if (!key) continue;
        if ([key isEqualToString:@"CPUFrequency"]) {
            [spec setProperty:get_cpu_freq_titles() forKey:@"validTitles"];
        } else if ([key isEqualToString:@"GPUFrequency"]) {
            [spec setProperty:get_gpu_freq_titles() forKey:@"validTitles"];
        }
    }
}

- (void)cltm_applyLanguageToSpecifiers:(NSArray *)specs {
    if ([specs count] == 0) return;

    NSBundle *bundle = CLTMControllerBundle(self);
    NSString *plistPath = [bundle pathForResource:[self cltmPlistName] ofType:@"plist"];
    if (!plistPath) return;

    NSArray *rawItems = [[NSDictionary dictionaryWithContentsOfFile:plistPath] objectForKey:@"items"];
    if (![rawItems isKindOfClass:[NSArray class]] || [rawItems count] == 0) return;

    NSString *lang = CLTMLanguagePrefix();
    NSString *langPath = [bundle pathForResource:lang ofType:@"lproj"];
    if (!langPath) {
        NSString *candidate = [bundle.bundlePath stringByAppendingPathComponent:
                               [NSString stringWithFormat:@"%@.lproj", lang]];
        if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) langPath = candidate;
    }
    if (!langPath && [lang isEqualToString:@"en"])
        langPath = [bundle pathForResource:@"en_SG" ofType:@"lproj"];
    if (!langPath && [lang isEqualToString:@"ms"])
        langPath = [bundle pathForResource:@"en_SG" ofType:@"lproj"];
    if (!langPath && [lang isEqualToString:@"zh-Hant"])
        langPath = [bundle pathForResource:@"zh-Hans" ofType:@"lproj"];
    if (!langPath) return;
    NSBundle *langBundle = [NSBundle bundleWithPath:langPath];
    if (!langBundle) return;

    // Root.strings contains shared labels and alerts; each subpage has its
    // own table (Normal.strings, Warning.strings, Danger.strings).
    NSMutableDictionary *strings = [NSMutableDictionary dictionary];
    NSString *rootStringsPath = [langBundle pathForResource:@"Root" ofType:@"strings"];
    NSDictionary *rootStrings = rootStringsPath ?
        [NSDictionary dictionaryWithContentsOfFile:rootStringsPath] : nil;
    if ([rootStrings isKindOfClass:[NSDictionary class]]) [strings addEntriesFromDictionary:rootStrings];

    NSString *pageStringsPath = [langBundle pathForResource:[self cltmPlistName] ofType:@"strings"];
    NSDictionary *pageStrings = pageStringsPath ?
        [NSDictionary dictionaryWithContentsOfFile:pageStringsPath] : nil;
    if ([pageStrings isKindOfClass:[NSDictionary class]]) [strings addEntriesFromDictionary:pageStrings];
    if (strings.count == 0) return;

    NSUInteger itemCount = MIN([specs count], [rawItems count]);
    for (NSUInteger i = 0; i < itemCount; i++) {
        PSSpecifier *spec = (PSSpecifier *)[specs objectAtIndex:i];
        NSDictionary *item = [rawItems objectAtIndex:i];

        NSString *key = [item objectForKey:@"key"];
        BOOL isFreq = [key isEqualToString:@"CPUFrequency"] ||
                      [key isEqualToString:@"GPUFrequency"];

        NSString *label = [item objectForKey:@"label"];
        if (label) {
            NSString *t = [strings objectForKey:label];
            [spec setName:(t ?: label)];
        }

        NSString *footer = [item objectForKey:@"footerText"];
        if (footer) {
            NSString *t = [strings objectForKey:footer];
            [spec setProperty:(t ?: footer) forKey:@"footerText"];
        }

        if (!isFreq) {
            NSArray *titles = [item objectForKey:@"validTitles"];
            if (titles) {
                NSMutableArray *loc = [NSMutableArray arrayWithCapacity:[titles count]];
                for (NSString *t in titles) {
                    NSString *tr = [strings objectForKey:t];
                    [loc addObject:(tr ?: t)];
                }
                [spec setProperty:loc forKey:@"validTitles"];
            }
        }
    }
}

@end

// ─────────────────────────────────────────────────────────────
@interface CLTMDeviceInfoController : UIViewController
@end

@implementation CLTMDeviceInfoController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = CLTMLocalized(@"Device information");
    self.view.backgroundColor = [UIColor blackColor];
    UIScrollView *scroll = [[[UIScrollView alloc] initWithFrame:self.view.bounds] autorelease];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];
    UILabel *info = [[[UILabel alloc] initWithFrame:CGRectMake(20, 24, self.view.bounds.size.width - 40, 420)] autorelease];
    info.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    info.numberOfLines = 0;
    info.font = [UIFont fontWithName:@"Menlo" size:14] ?: [UIFont systemFontOfSize:14];
    info.textColor = [UIColor labelColor];
    NSBundle *bundle = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    NSString *version = [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"Unknown";
    NSString *text = [NSString stringWithFormat:
        @"DEVICE INFORMATION\n\nDevice: %@\nModel: %@\nChip: %@\niOS: %@\nTweak version: %@\n\nCPU presets (built-in):\n%@\n\nGPU presets (built-in):\n%@\n\nNote: MHz values are preset labels from this project's FrequencyLabels.h. They are not live clock measurements and do not prove that the hardware is currently running at those frequencies.",
        [[UIDevice currentDevice] name], CLTMDeviceModel(), CLTMChipName(),
        [[UIDevice currentDevice] systemVersion], version,
        CLTMFrequencySummary(NO), CLTMFrequencySummary(YES)];
    info.text = text;
    [info sizeToFit];
    CGRect f = info.frame; f.size.width = self.view.bounds.size.width - 40; info.frame = f;
    [scroll addSubview:info];
    scroll.contentSize = CGSizeMake(self.view.bounds.size.width, CGRectGetMaxY(info.frame) + 30);
}
@end

@implementation CLTMDisablerRootListController

// One-time surface scan for this device + iOS build. This selects and caches
// the matching profile; it deliberately does not write kernel registers.
- (void)cltm_scanDeviceOnceIfNeeded {
    NSString *model = CLTMDeviceModel();
    NSString *ios = [[UIDevice currentDevice] systemVersion] ?: @"Unknown";
    NSString *cacheKey = [NSString stringWithFormat:@"CLTMDeviceScan.v2.%@.%@", model, ios];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSDictionary *cached = [defaults dictionaryForKey:cacheKey];
    // A completed scan (successful or not) is performed only once for this
    // exact model + iOS version. A new OS build naturally gets a new cache key.
    if ([cached isKindOfClass:[NSDictionary class]] &&
        [cached objectForKey:@"scanDate"] != nil) return;

    // Avoid blocking Settings while collecting basic hardware identifiers.
    UIAlertController *scan = [UIAlertController alertControllerWithTitle:CLTMLocalized(@"Scanning device")
        message:CLTMLocalized(@"Checking device model, Apple chip and compatible profile…")
        preferredStyle:UIAlertControllerStyleAlert];
    UIActivityIndicatorView *spinner = [[[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge] autorelease];
    spinner.translatesAutoresizingMaskIntoConstraints = NO;
    [spinner startAnimating];
    [scan.view addSubview:spinner];
    [NSLayoutConstraint activateConstraints:@[
        [spinner.centerXAnchor constraintEqualToAnchor:scan.view.centerXAnchor],
        [spinner.bottomAnchor constraintEqualToAnchor:scan.view.bottomAnchor constant:-18]
    ]];
    [self presentViewController:scan animated:YES completion:nil];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        ChipModel chip = detect_chip();
        uint64_t cpuBase = get_cpu_freq_base(chip);
        uint64_t gpuBase = get_gpu_freq_base(chip);
        BOOL valid = (chip != CHIP_UNKNOWN && cpuBase != 0 && gpuBase != 0 &&
                      ![model isEqualToString:@"Unknown"]);
        NSDictionary *result = @{
            @"scanValid": @(valid),
            @"model": model ?: @"Unknown",
            @"chip": @((NSInteger)chip),
            @"ios": ios,
            @"cpuProfileAvailable": @(cpuBase != 0),
            @"gpuProfileAvailable": @(gpuBase != 0),
            @"scanDate": [NSDate date]
        };
        // Persist the result even when unsupported, so opening Settings does
        // not repeatedly rescan. No default offset is selected on failure.
        [defaults setObject:result forKey:cacheKey];
        [defaults synchronize];
        if (self.presentedViewController == scan) [scan dismissViewControllerAnimated:YES completion:^{
            NSString *message = valid ?
                [NSString stringWithFormat:CLTMLocalized(@"Device: %@\nChip: %@\niOS: %@\nCPU/GPU profile: matched\n\nThe matching profile is cached for this device and iOS version."), model, CLTMChipName(), ios] :
                CLTMLocalized(@"The device or offset profile could not be verified. No default profile was selected and no kernel offset was applied.");
            UIAlertController *done = [UIAlertController alertControllerWithTitle:(valid ? CLTMLocalized(@"Device recognized") : CLTMLocalized(@"Device scan failed"))
                message:message preferredStyle:UIAlertControllerStyleAlert];
            [done addAction:[UIAlertAction actionWithTitle:CLTMLocalized(@"OK") style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:done animated:YES completion:nil];
        }];
    });
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    NSNumber *started = objc_getAssociatedObject(self, &kCLTMScanStartedKey);
    if (![started boolValue]) {
        objc_setAssociatedObject(self, &kCLTMScanStartedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // Let Preferences finish presenting the root controller before showing
        // the scan dialog; otherwise UIKit may reject the presentation.
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.view.window && !self.presentedViewController)
                [self cltm_scanDeviceOnceIfNeeded];
        });
    }
}

- (void)cltm_installBannerIfPossible {
    if (![self.view isKindOfClass:[UITableView class]]) return;
    UITableView *table = (UITableView *)self.view;
    if ([table.tableHeaderView viewWithTag:73021]) return;

    NSBundle *bundle = CLTMControllerBundle(self);
    NSString *path = [bundle pathForResource:@"CLTMBanner" ofType:@"png"];
    if (!path) path = [bundle pathForResource:@"CLTMBanner" ofType:@"png" inDirectory:@"Resources"];
    if (!path) {
        NSArray *candidates = @[
            @"/var/jb/Library/PreferenceBundles/CLTMDisablerPrefs.bundle/CLTMBanner.png",
            @"/Library/PreferenceBundles/CLTMDisablerPrefs.bundle/CLTMBanner.png"
        ];
        for (NSString *candidate in candidates) {
            if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) { path = candidate; break; }
        }
    }
    UIImage *banner = path ? [UIImage imageWithContentsOfFile:path] : nil;
    if (!banner) {
        NSLog(@"[CLTM] Banner resource missing. Bundle=%@", bundle.bundlePath);
        return;
    }

    CGFloat width = MAX(table.bounds.size.width, [UIScreen mainScreen].bounds.size.width);
    CGFloat height = width * (banner.size.height / banner.size.width);
    height = MIN(height, 150.0);
    UIView *header = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, width, height + 20)] autorelease];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.tag = 73021;
    button.frame = CGRectMake(16, 10, width - 32, height);
    button.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    button.clipsToBounds = YES;
    button.layer.cornerRadius = 12.0;
    button.accessibilityLabel = CLTMLocalized(@"Open device information");
    [button setBackgroundImage:banner forState:UIControlStateNormal];
    [button addTarget:self action:@selector(openCLTMDeviceInfo) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:button];
    table.tableHeaderView = header;
    NSLog(@"[CLTM] Settings banner installed from %@", path);
}

- (void)viewDidLoad {
    [super viewDidLoad];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self cltm_installBannerIfPossible];
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    });
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if ([self.view isKindOfClass:[UITableView class]]) {
        UITableView *table = (UITableView *)self.view;
        if (!table.tableHeaderView || ![table.tableHeaderView viewWithTag:73021])
            [self cltm_installBannerIfPossible];
    }
}

- (void)openCLTMDeviceInfo {
    CLTMDeviceInfoController *controller = [[[CLTMDeviceInfoController alloc] init] autorelease];
    [self.navigationController pushViewController:controller animated:YES];
}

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
- (NSString *)cltmPlistName { return @"Normal"; }
@end

@implementation CLTMDisablerWarningController
- (NSString *)cltmPlistName { return @"Warning"; }
@end

@implementation CLTMDisablerDangerController

- (NSString *)cltmPlistName { return @"Danger"; }

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];

    if (objc_getAssociatedObject(self, &kCLTMDangerWarnedKey)) return;
    objc_setAssociatedObject(self, &kCLTMDangerWarnedKey,
                             [NSNumber numberWithBool:YES],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);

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
