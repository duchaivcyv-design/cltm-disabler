#import "PLRootListController.h"

@implementation CLTMDisablerRootListController

// Load Root.plist from this bundle explicitly. PSListController does not reliably do
// this on its own, which is why the pane was empty. Cached so switch cells keep
// the same specifier objects between calls.
- (NSArray *)specifiers {
    if (!_cltmSpecifiers) {
        _cltmSpecifiers = [[self loadSpecifiersFromPlistName:@"Root" target:self] retain];
        NSLog(@"[CLTMDisabler] loaded %lu specifiers from Root.plist",
              (unsigned long)[_cltmSpecifiers count]);
    }
    return _cltmSpecifiers;
}

- (void)dealloc {
    [_cltmSpecifiers release];
    [super dealloc];
}

@end
