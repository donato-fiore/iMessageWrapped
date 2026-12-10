#import "Tweak.h"
#import "Database/IMWMessageDatabase.h"
#import "Database/IMWDatabaseSnapshot.h"
#import "Views/IMWWelcomeViewController.h"

%hook CKConversationListCollectionViewController
%property (nonatomic, strong) UIBarButtonItem *imw_wrappedButtonItem;
%property (nonatomic, strong) IMWWelcomeViewController *imw_wrappedViewController;
%property (nonatomic, strong) IMWDatabaseSnapshot *imw_databaseSnapshot;

- (void)viewDidLoad {
    %orig;

    [self _imw_databaseSnapshotForCurrentYear];
}

- (void)_configureNavbarButtonsForNavigationItem:(UINavigationItem *)navigationItem {
    %orig;

    if (![self imw_wrappedButtonItem]) {
        self.imw_wrappedButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"calendar.badge.clock"]
                                                                      style:UIBarButtonItemStylePlain
                                                                     target:self
                                                                     action:@selector(_imw_showWrappedViewController)];
    }

    NSMutableArray *rightBarButtons = [[navigationItem rightBarButtonItems] mutableCopy];
    if (!rightBarButtons) rightBarButtons = [NSMutableArray new];

    if (![rightBarButtons containsObject:[self imw_wrappedButtonItem]]) {
        [rightBarButtons addObject:[self imw_wrappedButtonItem]];
        navigationItem.rightBarButtonItems = rightBarButtons;
    }
}

%new
- (void)_imw_showWrappedViewController {
    UIBarButtonItem *button = self.imw_wrappedButtonItem;
    button.enabled = NO;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSError *error = nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            button.enabled = YES;
            if (!self.imw_databaseSnapshot) {
                NSLog(@"[iMessageWrapped] Snapshot failed: %@", error);
                return;
            }

            IMWWelcomeViewController *welcome = [[IMWWelcomeViewController alloc] init];
            welcome.snapshot = self.imw_databaseSnapshot;
            [self presentViewController:welcome animated:YES completion:nil];
        });
    });
}

%new
- (void)_imw_databaseSnapshotForCurrentYear {
    NSError *error = nil;
    NSInteger year = [IMWDatabaseSnapshot effectiveCurrentYear];
    // NSInteger year = 2025;
    NSLog(@"[iMessageWrapped] Creating database snapshot for year: %ld", (long)year);

    IMWDatabaseSnapshot *snapshot = [IMWDatabaseSnapshot snapshotForYear:year error:&error];
    if (error) {
        NSLog(@"[iMessageWrapped] Error creating database snapshot: %@", error);
        return;
    }
    self.imw_databaseSnapshot = snapshot;
}

%end