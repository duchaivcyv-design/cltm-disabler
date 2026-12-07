// Minimal implementation - no Foundation framework dependencies
#import "PLRootListController.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation CLTMDisablerRootListController

- (NSArray *)specifiers {
    // Load Root.plist directly using CoreFoundation (no Foundation needed)
    // This avoids TargetConditionals.h issues
    
    // For now, return empty array - PreferenceLoader will fall back to plist loading
    return @[];
}

@end

