#import "Tweak.h"
#import "Localization/IMWLocalization.h"
#import "Views/IMWWelcomeViewController.h"

static NSString *const kIMessageWrappedAlertDismissedSeasonKey = @"imessage-wrapped-alert-dismissed-season";
static NSString *const kIMessageWrappedProductName = @"iMessage Wrapped";

%hook CKConversationListCollectionViewController
%property (nonatomic, strong) UIBarButtonItem *imw_wrappedButtonItem;
%property (nonatomic, strong) IMWDatabaseSnapshot *imw_databaseSnapshot;

- (void)viewDidLoad {
    %orig;

    [self _imw_databaseSnapshotForCurrentYear];
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;

    [self _imw_presentWrappedAlertIfNeeded];
}

- (void)_configureNavbarButtonsForNavigationItem:(UINavigationItem *)navigationItem {
    %orig;

    if (![self imw_wrappedButtonItem]) {
        self.imw_wrappedButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"calendar.badge.clock"] style:UIBarButtonItemStylePlain target:self action:@selector(_imw_showWrappedViewController)];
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
- (void)_imw_presentWrappedAlertIfNeeded {
    if (![IMWDatabaseSnapshot isWithinWrappedSeason]) return;

    NSInteger seasonYear = [IMWDatabaseSnapshot wrappedSeasonYear];
    if ([[NSUserDefaults standardUserDefaults] integerForKey:kIMessageWrappedAlertDismissedSeasonKey] == seasonYear) return;
    if (self.presentedViewController) return;

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:IMWLocalizedFormat(@"reminder.title", kIMessageWrappedProductName)
                                                                   message:IMWLocalizedString(@"reminder.message", @"Message of the alert reminding users their iMessage Wrapped is available")
                                                            preferredStyle:UIAlertControllerStyleAlert];

    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:IMWLocalizedString(@"reminder.dismissButton.title", @"Title of the alert's dismiss button") style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setInteger:seasonYear forKey:kIMessageWrappedAlertDismissedSeasonKey];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:IMWLocalizedFormat(@"reminder.viewButton.title", kIMessageWrappedProductName) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setInteger:seasonYear forKey:kIMessageWrappedAlertDismissedSeasonKey];

        id<UIViewControllerTransitionCoordinator> coordinator = weakSelf.presentedViewController.transitionCoordinator;
        if (coordinator) {
            [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
                [weakSelf _imw_showWrappedViewController];
            }];
        } else {
            [weakSelf _imw_showWrappedViewController];
        }
    }]];

    [self presentViewController:alert animated:YES completion:nil];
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
