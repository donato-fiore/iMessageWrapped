#import "Core/IMWMessageEffect.h"
#import "IMWWelcomeViewController.h"
#import "IMWStoryViewController.h"
#import "Core/IMWPullDownDismissController.h"
#import "../Database/IMWDatabaseSnapshot.h"
#import "../Localization/IMWLocalization.h"

@interface IMWWelcomeViewController () <IMWPullDownDismissControllerDelegate>
@end

@implementation IMWWelcomeViewController {
    UIView *_introContainer;
    IMWMessageEffect *_sparkles;
    UILabel *_kickerLabel;
    UIButton *_yearButton;
    UIView *_rule;
    UILabel *_titleLabel;
    UILabel *_subtitleLabel;
    UIButton *_dismissButton;
    UIButton *_startButton;
    IMWPullDownDismissController *_introDismissController;
    IMWStoryViewController *_story;
    NSArray<NSNumber *> *_availableYears;
    NSLayoutConstraint *_heroLeadingConstraint;
    NSLayoutConstraint *_heroTrailingConstraint;
    BOOL _hasAnimated;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    _introContainer = [[UIView alloc] initWithFrame:self.view.bounds];
    _introContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _introContainer.backgroundColor = [UIColor systemBackgroundColor];
    [self.view addSubview:_introContainer];

    _availableYears = [self _selectableYears];

    IMWDatabaseSnapshot *snapshot = self.snapshot;
    // If the current year isn't selectable (e.g. early January), fall back to the newest available year.
    if (_availableYears.count > 0 && (!snapshot || ![_availableYears containsObject:@(snapshot.year)])) {
        IMWDatabaseSnapshot *fallback = [IMWDatabaseSnapshot snapshotForYear:_availableYears.firstObject.integerValue error:NULL];
        if (fallback) snapshot = fallback;
    }
    self.snapshot = snapshot;

    _kickerLabel = [UILabel new];
    _kickerLabel.text = @"iMessage Wrapped";
    _kickerLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _kickerLabel.textColor = [UIColor secondaryLabelColor];
    _kickerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:_kickerLabel];

    _yearButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _yearButton.translatesAutoresizingMaskIntoConstraints = NO;
    _yearButton.tintColor = [UIColor systemBlueColor];
    _yearButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentTrailing;
    _yearButton.accessibilityLabel = IMWLocalizedString(@"welcome.yearButton.accessibilityLabel", @"Accessibility label for the year button");
    _yearButton.accessibilityHint = IMWLocalizedString(@"welcome.yearButton.accessibilityHint", @"Accessibility hint for the year button");
    [self _updateYearButton];
    [_introContainer addSubview:_yearButton];

    _rule = [UIView new];
    _rule.backgroundColor = [UIColor separatorColor];
    _rule.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:_rule];

    _titleLabel = [UILabel new];
    _titleLabel.attributedText = [self _titleForSnapshot:snapshot];
    _titleLabel.numberOfLines = 0;
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    _subtitleLabel = [UILabel new];
    _subtitleLabel.text = [self _subtitleForSnapshot:snapshot];
    _subtitleLabel.font = [UIFont systemFontOfSize:17];
    _subtitleLabel.textColor = [UIColor secondaryLabelColor];
    _subtitleLabel.numberOfLines = 0;
    _subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *hero = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, _subtitleLabel]];
    hero.axis = UILayoutConstraintAxisVertical;
    hero.alignment = UIStackViewAlignmentFill;
    hero.spacing = 20;
    hero.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:hero];

    _startButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _startButton.translatesAutoresizingMaskIntoConstraints = NO;
    _startButton.backgroundColor = [UIColor labelColor];
    _startButton.tintColor = [UIColor systemBackgroundColor];
    _startButton.layer.cornerRadius = 28;
    _startButton.layer.cornerCurve = kCACornerCurveContinuous;
    _startButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [_startButton setTitle:IMWLocalizedString(@"welcome.startButton.title", @"Title of the Start button") forState:UIControlStateNormal];
    [_startButton addTarget:self action:@selector(_startButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_startButton addTarget:self action:@selector(_buttonTouchDown:) forControlEvents:UIControlEventTouchDown];
    [_startButton addTarget:self action:@selector(_buttonTouchUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    _startButton.enabled = snapshot != nil;
    [_introContainer addSubview:_startButton];

    _dismissButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _dismissButton.translatesAutoresizingMaskIntoConstraints = NO;
    _dismissButton.tintColor = [UIColor secondaryLabelColor];
    _dismissButton.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [_dismissButton setTitle:IMWLocalizedString(@"welcome.dismissButton.title", @"Title of the Dismiss button") forState:UIControlStateNormal];
    [_dismissButton addTarget:self action:@selector(_dismissButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_dismissButton addTarget:self action:@selector(_buttonTouchDown:) forControlEvents:UIControlEventTouchDown];
    [_dismissButton addTarget:self action:@selector(_buttonTouchUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [_introContainer addSubview:_dismissButton];

    UILayoutGuide *safe = _introContainer.safeAreaLayoutGuide;
    _heroLeadingConstraint = [hero.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32];
    _heroTrailingConstraint = [hero.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32];
    [NSLayoutConstraint activateConstraints:@[
        [_kickerLabel.topAnchor constraintEqualToAnchor:safe.topAnchor constant:24],
        [_kickerLabel.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_kickerLabel.trailingAnchor constraintLessThanOrEqualToAnchor:_yearButton.leadingAnchor constant:-12],

        [_yearButton.centerYAnchor constraintEqualToAnchor:_kickerLabel.centerYAnchor],
        [_yearButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_yearButton.widthAnchor constraintGreaterThanOrEqualToConstant:44],
        [_yearButton.heightAnchor constraintGreaterThanOrEqualToConstant:44],

        [_rule.topAnchor constraintEqualToAnchor:_kickerLabel.bottomAnchor constant:16],
        [_rule.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_rule.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_rule.heightAnchor constraintEqualToConstant:1 / UIScreen.mainScreen.scale],

        [hero.centerYAnchor constraintEqualToAnchor:_introContainer.centerYAnchor constant:-20],
        _heroLeadingConstraint,
        _heroTrailingConstraint,
        [hero.topAnchor constraintGreaterThanOrEqualToAnchor:_rule.bottomAnchor constant:32],
        [hero.bottomAnchor constraintLessThanOrEqualToAnchor:_startButton.topAnchor constant:-24],

        [_startButton.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_startButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_startButton.bottomAnchor constraintEqualToAnchor:_dismissButton.topAnchor constant:-12],
        [_startButton.heightAnchor constraintEqualToConstant:56],

        [_dismissButton.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_dismissButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_dismissButton.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-16],
        [_dismissButton.heightAnchor constraintEqualToConstant:44]
    ]];

    [self _prepareEntranceAnimation];

    _introDismissController = [[IMWPullDownDismissController alloc] initWithView:self.view sheet:_introContainer];
    _introDismissController.delegate = self;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];

    BOOL landscape = CGRectGetWidth(self.view.bounds) > CGRectGetHeight(self.view.bounds);
    CGFloat inset = landscape ? 64 : 32;
    _heroLeadingConstraint.constant = inset;
    _heroTrailingConstraint.constant = -inset;
}

- (void)_prepareEntranceAnimation {
    for (UIView *view in @[_kickerLabel, _yearButton, _rule]) {
        view.alpha = 0;
    }
    for (UIView *view in @[_titleLabel, _subtitleLabel, _startButton, _dismissButton]) {
        view.alpha = 0;
        view.transform = CGAffineTransformMakeTranslation(0, 14);
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (_hasAnimated) return;
    _hasAnimated = YES;

    [UIView animateWithDuration:0.5 delay:0.15 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_kickerLabel.alpha = 1;
        self->_yearButton.alpha = 1;
        self->_rule.alpha = 1;
    } completion:nil];

    NSArray<UIView *> *hero = @[_titleLabel, _subtitleLabel, _startButton, _dismissButton];
    [hero enumerateObjectsUsingBlock:^(UIView *view, NSUInteger index, BOOL *stop) {
        [UIView animateWithDuration:0.68 delay:0.15 + index * 0.05 options:UIViewAnimationOptionCurveEaseOut animations:^{
            view.alpha = 1;
            view.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!_story && !_sparkles) {
        _sparkles = [IMWMessageEffect playSparklesBehindContentInView:_introContainer];
    }
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_sparkles stop];
    _sparkles = nil;
}

- (void)_buttonTouchDown:(UIButton *)sender {
    [UIView animateWithDuration:0.15 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        sender.transform = CGAffineTransformMakeScale(0.98, 0.98);
    } completion:nil];
}

- (void)_buttonTouchUp:(UIButton *)sender {
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        sender.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (NSArray<NSNumber *> *)_selectableYears {
    NSError *error = nil;
    NSArray<NSNumber *> *years = [IMWDatabaseSnapshot availableYearsWithError:&error];
    if (error) NSLog(@"[iMessageWrapped] Failed to load available years: %@", error);
    if (years.count == 0 && self.snapshot) years = @[@(self.snapshot.year)];
    if (years.count == 0) return @[];
    // During the first week of January, leave out the still-in-progress current year.
    if (![IMWDatabaseSnapshot isWithinFirstWeekOfJanuary]) return years;

    NSInteger currentYear = [IMWDatabaseSnapshot currentYear];
    NSMutableArray<NSNumber *> *selectable = [NSMutableArray arrayWithCapacity:years.count];
    for (NSNumber *year in years) {
        if (year.integerValue != currentYear) [selectable addObject:year];
    }
    return [selectable copy];
}

- (NSAttributedString *)_titleForSnapshot:(IMWDatabaseSnapshot *)snapshot {
    NSString *title = (snapshot && !snapshot.isInProgress)
        ? IMWLocalizedFormat(@"welcome.title.year", IMWYearString(snapshot.year))
        : IMWLocalizedString(@"welcome.title.currentYear", @"Title for the current year");
    return [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:52 weight:UIFontWeightBold],
        NSForegroundColorAttributeName: [UIColor labelColor]
    }];
}

- (NSString *)_subtitleForSnapshot:(IMWDatabaseSnapshot *)snapshot {
    if (!snapshot) return IMWLocalizedString(@"welcome.subtitle.noData", @"Shown when there is no message data");
    return snapshot.isInProgress
        ? IMWLocalizedString(@"welcome.subtitle.inProgress", @"Subtitle for the current year")
        : IMWLocalizedString(@"welcome.subtitle.completed", @"Subtitle for a past year");
}

- (UIMenu *)_yearMenu {
    if (_availableYears.count == 0) return nil;

    NSInteger selectedYear = self.snapshot.year;
    NSMutableArray<UIAction *> *actions = [NSMutableArray arrayWithCapacity:_availableYears.count];
    __weak typeof(self) weakSelf = self;
    for (NSNumber *yearNumber in _availableYears) {
        NSInteger year = yearNumber.integerValue;
        UIAction *action = [UIAction actionWithTitle:IMWYearString(year) image:nil identifier:nil handler:^(UIAction *selectedAction) {
            [weakSelf _selectYear:year];
        }];
        action.state = year == selectedYear ? UIMenuElementStateOn : UIMenuElementStateOff;
        [actions addObject:action];
    }
    return [UIMenu menuWithTitle:@"" children:actions];
}

- (NSAttributedString *)_yearButtonTitleForYear:(NSInteger)year {
    UIFont *font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    BOOL rightToLeft = [UIView userInterfaceLayoutDirectionForSemanticContentAttribute:self.view.semanticContentAttribute] == UIUserInterfaceLayoutDirectionRightToLeft;
    paragraph.baseWritingDirection = rightToLeft ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
    NSDictionary<NSAttributedStringKey, id> *attributes = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: [UIColor systemBlueColor],
        NSParagraphStyleAttributeName: paragraph
    };
    NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:IMWYearString(year) attributes:attributes];
    if (_availableYears.count == 0) return title;

    UIImage *chevron = [UIImage systemImageNamed:@"chevron.up.chevron.down" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:8 weight:UIImageSymbolWeightSemibold]];
    if (!chevron) return title;
    chevron = [chevron imageWithTintColor:[UIColor systemBlueColor] renderingMode:UIImageRenderingModeAlwaysOriginal];
    NSTextAttachment *attachment = [[NSTextAttachment alloc] init];
    attachment.image = chevron;
    attachment.bounds = CGRectMake(0, (font.capHeight - chevron.size.height) / 2, chevron.size.width, chevron.size.height);
    [title appendAttributedString:[[NSAttributedString alloc] initWithString:@" " attributes:attributes]];
    [title appendAttributedString:[NSAttributedString attributedStringWithAttachment:attachment]];
    return title;
}

- (void)_updateYearButton {
    IMWDatabaseSnapshot *snapshot = self.snapshot;
    NSString *title = snapshot ? IMWYearString(snapshot.year) : @"";
    [_yearButton setAttributedTitle:snapshot ? [self _yearButtonTitleForYear:snapshot.year] : nil forState:UIControlStateNormal];
    _yearButton.accessibilityValue = title.length ? title : nil;
    _yearButton.menu = [self _yearMenu];
    _yearButton.showsMenuAsPrimaryAction = _availableYears.count > 0;
}

- (void)_selectYear:(NSInteger)year {
    if (self.snapshot.year == year) return;

    NSError *error = nil;
    IMWDatabaseSnapshot *snapshot = [IMWDatabaseSnapshot snapshotForYear:year error:&error];
    if (!snapshot) {
        NSLog(@"[iMessageWrapped] Failed to load snapshot for %ld: %@", (long)year, error);
        return;
    }

    self.snapshot = snapshot;
    _titleLabel.attributedText = [self _titleForSnapshot:snapshot];
    _subtitleLabel.text = [self _subtitleForSnapshot:snapshot];
    _startButton.enabled = YES;
    [self _updateYearButton];
}

#pragma mark - Pull-down dismissal

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return [UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad ? UIInterfaceOrientationMaskAll : UIInterfaceOrientationMaskPortrait;
}

- (void)pullDownDismissControllerDidDismiss {
    [self dismissViewControllerAnimated:NO completion:nil];
}

- (void)_dismissButtonTapped:(UIButton *)sender {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)_startButtonTapped:(UIButton *)sender {
    IMWDatabaseSnapshot *snapshot = self.snapshot;
    if (_story || _introDismissController.isInteracting || !snapshot) return;

    UISelectionFeedbackGenerator *feedbackGenerator = [UISelectionFeedbackGenerator new];
    [feedbackGenerator selectionChanged];
    _introDismissController.enabled = NO;
    _introContainer.userInteractionEnabled = NO;

    IMWStoryViewController *story = [[IMWStoryViewController alloc] init];
    story.snapshot = snapshot;
    _story = story;

    __weak typeof(self) weakSelf = self;
    story.dismissHandler = ^(BOOL animated) {
        // The story is a child of this screen. Dismissing the welcome removes
        // both and lands directly on the conversation list.
        [weakSelf dismissViewControllerAnimated:animated completion:nil];
    };

    UIView *storyView = story.view;
    storyView.frame = self.view.bounds;
    storyView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    storyView.alpha = 0;
    storyView.userInteractionEnabled = NO;
    [self addChildViewController:story];
    [self.view addSubview:storyView];
    [story didMoveToParentViewController:self];
    [story beginPresentation];

    // Cross-fade the intro into the story while the container is still opaque,
    // then drop the intro and make the container transparent. From then on the
    // live Messages UI is directly behind the wrapped.
    [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        storyView.alpha = 1;
        self->_introContainer.alpha = 0;
    } completion:^(BOOL finished) {
        [self->_sparkles stop];
        self->_sparkles = nil;
        self->_introContainer.hidden = YES;
        self.view.backgroundColor = [UIColor clearColor];
        storyView.userInteractionEnabled = YES;
    }];
}

@end
