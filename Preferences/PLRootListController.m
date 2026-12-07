#import "PLRootListController.h"

// Do NOT override -specifiers. PSListController's default implementation loads
// Root.plist from this bundle. Returning an empty array here is what made the
// pane show nothing before.
@implementation CLTMDisablerRootListController
@end
