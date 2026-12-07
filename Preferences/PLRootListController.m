#import "PLRootListController.h"
#import <objc/runtime.h>
#import <spawn.h>
#import <unistd.h>
#import <dispatch/dispatch.h>

extern char **environ;

static char kCLTMDangerWarnedKey;

static NSBundle *CLTMBundle(void) {
    return [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
}

// Localized alert text from Root.strings, following the device language.
static NSString *CLTMLocalized(NSString *key) {
    return [CLTMBundle() localizedStringForKey:key value:key table:@"Root"];
}

// User's language choice from the Language picker: 0 = follow device (default), 1 = Tiếng Việt, 2 = English.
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

@implementation CLTMDisablerBaseController

- (NSString *)cltmPlistName {
    return @"Root";
}

// PSListController's table reads its own _specifiers ivar. Store there, accessed through
// the runtime so no ivar layout is declared in our fake interface.
- (NSArray *)specifiers {
    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    if (!iv) {
        NSLog(@"[CLTMDisabler] _specifiers ivar not found on PSListController");
        return [super specifiers]; // Fallback an toàn
    }

    NSArray *current = object_getIvar(self, iv);
    
    // FIX QUAN TRỌNG: Kiểm tra cả trường hợp mảng rỗng (mảng rỗng được coi là true trong Obj-C)
    if (current == nil || current.count == 0) {
        NSString *name = [self cltmPlistName];
        NSArray *loaded = [self loadSpecifiersFromPlistName:name target:self];
        
        if (!loaded) {
            // Shows on screen which page file failed, instead of a silent blank page.
            NSLog(@"[CLTMDisabler] Failed to load %@.plist", name);
            self.title = [NSString stringWithFormat:@"Missing %@.plist", name];
            loaded = [NSArray array];
        } else {
            [self cltm_applyLanguageToSpecifiers:loaded];
        }
        
        // Lưu mảng đã load vào ivar của PSListController
        object_setIvar(self, iv, loaded); 
        current = loaded;
    }
    return current;
}

// Replaces labels, footers and option titles when the user picked Tiếng Việt or English.
// "Follow device" leaves PSListController's own localization alone.
// Each specifier maps 1:1 to an item in this page's plist, in order.
- (void)cltm_applyLanguageToSpecifiers:(NSArray *)specs {
    NSInteger choice = CLTMLanguageChoice();
    if (choice == 0 || [specs count] == 0) {
        return;
    }

    NSString *plistPath = [CLTMBundle() pathForResource:[self cltmPlistName] ofType:@"plist"];
    if (!plistPath) return;
    
    NSArray *rawItems = [[NSDictionary dictionaryWithContentsOfFile:plistPath] objectForKey:@"items"];
    if ([rawItems count] != [specs count]) {
        NSLog(@"[CLTMDisabler] item/specifier count mismatch on %@ (%lu vs %lu)",
              [self cltmPlistName], (unsigned long)[rawItems count], (unsigned long)[specs count]);
        return;
    }

    // Vietnamese table; English needs no table because the plist keys are already English.
    NSDictionary *vi = nil;
    if (choice == 1) {
        NSString *stringsPath = [CLTMBundle() pathForResource:[self cltmPlistName]
                                                       ofType:@"strings"
                                                  inDirectory:@"vi.lproj"];
        vi = [NSDictionary dictionaryWithContentsOfFile:stringsPath];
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
            // system() is unavailable on iOS SDKs, so spawn launchctl directly.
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

    // Guard so presenting and dismissing the alert cannot re-trigger it for this instance.
    if (objc_getAssociatedObject(self, &kCLTMDangerWarnedKey)) {
        return;
    }
    objc_setAssociatedObject(self, &kCLTMDangerWarnedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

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
