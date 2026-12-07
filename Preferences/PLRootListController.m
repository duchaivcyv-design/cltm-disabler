#import "PLRootListController.h"
#import <objc/runtime.h>
#import <spawn.h>
#import <unistd.h>
#import <dispatch/dispatch.h>

extern char **environ;

static char kCLTMDangerWarnedKey;

// Localized string from Root.strings (vi.lproj or base English), follows the device language.
static NSString *CLTMLocalized(NSString *key) {
    NSBundle *bundle = [NSBundle bundleForClass:[CLTMDisablerBaseController class]];
    return [bundle localizedStringForKey:key value:key table:@"Root"];
}

@implementation CLTMDisablerBaseController

- (NSString *)cltmPlistName {
    return @"Root";
}

// PSListController's table reads its own _specifiers ivar, not the getter. Store there,
// accessed through the runtime so no ivar layout is declared in our fake interface.
- (NSArray *)specifiers {
    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    if (!iv) {
        NSLog(@"[CLTMDisabler] _specifiers ivar not found on PSListController");
        return nil;
    }

    NSArray *current = object_getIvar(self, iv);
    if (!current) {
        NSArray *loaded = [self loadSpecifiersFromPlistName:[self cltmPlistName] target:self];
        object_setIvar(self, iv, [loaded retain]);
        current = object_getIvar(self, iv);
    }
    return current;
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
        // Userspace reboot restarts launchd services; Settings will close itself.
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

    // Guard so presenting/dismissing the alert cannot re-trigger it for this instance.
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
