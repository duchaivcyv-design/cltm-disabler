// Preference pane controller for CLTM Disabler.
// PSListController lives in Apple's private Preferences.framework, which exists only
// inside the Settings process. We declare just enough to subclass it and resolve the
// superclass at runtime (see -undefined dynamic_lookup in luros/build.sh).
// Build is manual retain/release (MRC): do NOT add -fobjc-arc to the compile flags.
#import <UIKit/UIKit.h>

@interface PSListController : UIViewController
- (NSArray *)specifiers;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end

@interface CLTMDisablerRootListController : PSListController {
    NSArray *_cltmSpecifiers;
}
@end
