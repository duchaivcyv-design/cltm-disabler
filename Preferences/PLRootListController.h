// Preference pane controller for CLTM Disabler.
// PSListController lives in Apple's private Preferences.framework, which exists only
// inside the Settings process. We declare just enough to subclass it and resolve the
// superclass at runtime (see -undefined dynamic_lookup in luros/build.sh).
#import <UIKit/UIKit.h>

@interface PSListController : UIViewController
- (NSArray *)specifiers;
@end

@interface CLTMDisablerRootListController : PSListController
@end
