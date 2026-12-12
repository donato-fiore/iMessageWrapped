#import "Tweak.h"
#import "Views/IMWWelcomeViewController.h"

%hook CKConversationListCollectionViewController
%property (nonatomic, strong) UIBarButtonItem *imw_wrappedButtonItem;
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
        self.imw_wrappedButtonItem.accessibilityLabel = @"iMessage Wrapped";
    }

    NSMutableArray<UIBarButtonItem *> *rightBarButtons = [[navigationItem rightBarButtonItems] mutableCopy];
    if (!rightBarButtons) rightBarButtons = [NSMutableArray new];

    if (![rightBarButtons containsObject:[self imw_wrappedButtonItem]]) {
        [rightBarButtons addObject:[self imw_wrappedButtonItem]];
        navigationItem.rightBarButtonItems = rightBarButtons;
    }
}

%new
- (void)_imw_showWrappedViewController {
    if (!self.imw_databaseSnapshot) return;

    IMWWelcomeViewController *welcome = [[IMWWelcomeViewController alloc] init];
    welcome.snapshot = self.imw_databaseSnapshot;
    // Keep the conversation list alive underneath so closing the wrapped can
    // reveal the real Messages UI instead of another modal.
    welcome.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [self presentViewController:welcome animated:YES completion:nil];
}

%new
- (void)_imw_databaseSnapshotForCurrentYear {
    NSError *error = nil;
    NSInteger year = [IMWDatabaseSnapshot currentYear];

    IMWDatabaseSnapshot *snapshot = [IMWDatabaseSnapshot snapshotForYear:year error:&error];
    if (error) {
        NSLog(@"[iMessageWrapped] Error creating database snapshot: %@", error);
        return;
    }
    self.imw_databaseSnapshot = snapshot;
}

%end
