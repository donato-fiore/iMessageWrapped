#import <UIKit/UIKit.h>

@class IMWDatabaseSnapshot;

@interface IMWStoryViewController : UIViewController

@property (nonatomic, strong) IMWDatabaseSnapshot *snapshot;
// Passes YES when the dismissal itself should animate (close button),
// NO when the story has already animated away and must be removed immediately.
@property (nonatomic, copy) void (^dismissHandler)(BOOL animated);

// Starts the first page's reveal. Called automatically from -viewDidAppear,
// and also by the welcome screen when the story is added as a child.
- (void)beginPresentation;

@end
