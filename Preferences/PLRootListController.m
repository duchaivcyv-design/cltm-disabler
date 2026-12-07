#import "PLRootListController.h"
#import <objc/runtime.h>

@implementation CLTMDisablerRootListController

// PSListController's table reads its own `_specifiers` ivar, not the -specifiers getter.
// Caching into a private ivar left `_specifiers` nil, so the table had 0 rows even though
// Root.plist loaded fine. Store into PSListController's own ivar instead, accessed via the
// runtime so no ivar layout is declared in our fake interface (a mismatched layout would
// corrupt memory).
- (NSArray *)specifiers {
    Ivar iv = class_getInstanceVariable([PSListController class], "_specifiers");
    if (!iv) {
        NSLog(@"[CLTMDisabler] _specifiers ivar not found on PSListController");
        return nil;
    }

    NSArray *current = object_getIvar(self, iv);
    if (!current) {
        NSArray *loaded = [self loadSpecifiersFromPlistName:@"Root" target:self];
        object_setIvar(self, iv, [loaded retain]);
        current = object_getIvar(self, iv);
    }
    return current;
}

@end
