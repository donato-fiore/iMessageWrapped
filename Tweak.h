#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Database/IMWMessageDatabase.h"
#import "Database/IMWDatabaseSnapshot.h"
#import "Views/IMWWelcomeViewController.h"

@interface CKConversationListCollectionViewController : UICollectionViewController
@end

#pragma mark - iMessageWrapped

@interface CKConversationListCollectionViewController (iMessageWrapped)
@property (nonatomic, strong) UIBarButtonItem *imw_wrappedButtonItem;
@property (nonatomic, strong) IMWWelcomeViewController *imw_wrappedViewController;
@property (nonatomic, strong) IMWDatabaseSnapshot *imw_databaseSnapshot;
- (void)_imw_databaseSnapshotForCurrentYear;
@end