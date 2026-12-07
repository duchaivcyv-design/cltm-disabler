#import "PLRootListController.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <spawn.h>
#import <unistd.h>
#import <dispatch/dispatch.h>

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
        }

        if (iv) {
            object_setIvar(self, iv, loaded);
        }
        current = loaded;
    }
    return current;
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
