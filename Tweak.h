#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Database/IMWDatabaseSnapshot.h"

@interface CKConversationListCollectionViewController : UICollectionViewController
@end

#pragma mark - iMessageWrapped

@interface CKConversationListCollectionViewController (iMessageWrapped)
@property (nonatomic, strong) UIBarButtonItem *imw_wrappedButtonItem;
@property (nonatomic, strong) IMWDatabaseSnapshot *imw_databaseSnapshot;
- (void)_imw_databaseSnapshotForCurrentYear;
- (void)_imw_presentWrappedAlertIfNeeded;
- (void)_imw_showWrappedViewController;
- (UINavigationItem *)navigationItem;
@end
