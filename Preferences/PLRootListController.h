// Preference pane controllers for CLTM Disabler.
// PSListController is Apple's private Preferences.framework class. It exists only inside
// the Settings process, so we declare just enough and resolve the superclass at runtime
// (-undefined dynamic_lookup in the build scripts).
// Build is manual retain/release (MRC): do NOT add -fobjc-arc to the compile flags.
// Do NOT declare instance variables in these subclasses: the fake superclass below has
// no ivars, so a declared ivar would overlap the real superclass memory.
#import <UIKit/UIKit.h>

@interface PSListController : UIViewController
- (NSArray *)specifiers;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end

// Base: loads the plist named by -cltmPlistName into PSListController's own _specifiers.
@interface CLTMDisablerBaseController : PSListController
- (NSString *)cltmPlistName;
@end

// Root page: reboot button + links to the three category pages + credits.
@interface CLTMDisablerRootListController : CLTMDisablerBaseController
- (void)confirmUserspaceReboot;
@end

@interface CLTMDisablerNormalController : CLTMDisablerBaseController
@end

@interface CLTMDisablerWarningController : CLTMDisablerBaseController
@end

// Dangerous page: shows a confirmation alert each time it opens.
@interface CLTMDisablerDangerController : CLTMDisablerBaseController
@end
