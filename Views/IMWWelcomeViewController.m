#import "IMWWelcomeViewController.h"
#import "IMWStoryViewController.h"
#import "IMWPullDownDismissController.h"
#import "../Database/IMWDatabaseSnapshot.h"

@interface IMWWelcomeViewController () <IMWPullDownDismissControllerDelegate>
@end

@implementation IMWWelcomeViewController {
    UIView *_introContainer;
    UILabel *_kickerLabel;
    UILabel *_yearLabel;
    UIView *_rule;
    UILabel *_titleLabel;
    UILabel *_subtitleLabel;
    UIButton *_startButton;
    IMWPullDownDismissController *_introDismissController;
    IMWStoryViewController *_story;
    BOOL _hasAnimated;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    _introContainer = [[UIView alloc] initWithFrame:self.view.bounds];
    _introContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _introContainer.backgroundColor = UIColor.systemBackgroundColor;
    [self.view addSubview:_introContainer];

    IMWDatabaseSnapshot *snapshot = self.snapshot;

    _kickerLabel = [UILabel new];
    _kickerLabel.text = @"iMessage Wrapped";
    _kickerLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _kickerLabel.textColor = UIColor.secondaryLabelColor;
    _kickerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:_kickerLabel];

    _yearLabel = [UILabel new];
    _yearLabel.text = snapshot ? [NSString stringWithFormat:@"%ld", (long)snapshot.year] : @"";
    _yearLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _yearLabel.textColor = UIColor.systemBlueColor;
    _yearLabel.textAlignment = NSTextAlignmentRight;
    _yearLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:_yearLabel];

    _rule = [UIView new];
    _rule.backgroundColor = UIColor.separatorColor;
    _rule.translatesAutoresizingMaskIntoConstraints = NO;
    [_introContainer addSubview:_rule];

    _titleLabel = [UILabel new];
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.lineHeightMultiple = 0.9;
    _titleLabel.attributedText = [[NSAttributedString alloc] initWithString:@"Your year,\nwrapped." attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:56 weight:UIFontWeightBlack],
        NSForegroundColorAttributeName: UIColor.labelColor,
        NSParagraphStyleAttributeName: paragraph
    }];
    _titleLabel.numberOfLines = 0;
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    NSString *subtitle = snapshot.isInProgress ? @"A look back at your year so far." : @"A look back at your messages, emoji, and people.";
    _subtitleLabel = [UILabel new];
    _subtitleLabel.text = snapshot ? subtitle : @"No message data available.";
    _subtitleLabel.font = [UIFont systemFontOfSize:17];
    _subtitleLabel.textColor = UIColor.secondaryLabelColor;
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
    _startButton.backgroundColor = UIColor.labelColor;
    _startButton.tintColor = UIColor.systemBackgroundColor;
    _startButton.layer.cornerRadius = 28;
    _startButton.layer.cornerCurve = kCACornerCurveContinuous;
    _startButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [_startButton setTitle:@"Start" forState:UIControlStateNormal];
    [_startButton addTarget:self action:@selector(_startButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_startButton addTarget:self action:@selector(_buttonTouchDown:) forControlEvents:UIControlEventTouchDown];
    [_startButton addTarget:self action:@selector(_buttonTouchUp:)
           forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    _startButton.enabled = snapshot != nil;
    [_introContainer addSubview:_startButton];

    UILayoutGuide *safe = _introContainer.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_kickerLabel.topAnchor constraintEqualToAnchor:safe.topAnchor constant:24],
        [_kickerLabel.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_kickerLabel.trailingAnchor constraintLessThanOrEqualToAnchor:_yearLabel.leadingAnchor constant:-12],

        [_yearLabel.centerYAnchor constraintEqualToAnchor:_kickerLabel.centerYAnchor],
        [_yearLabel.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],

        [_rule.topAnchor constraintEqualToAnchor:_kickerLabel.bottomAnchor constant:16],
        [_rule.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_rule.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_rule.heightAnchor constraintEqualToConstant:1 / UIScreen.mainScreen.scale],

        [hero.centerYAnchor constraintEqualToAnchor:_introContainer.centerYAnchor constant:-20],
        [hero.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [hero.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [hero.topAnchor constraintGreaterThanOrEqualToAnchor:_rule.bottomAnchor constant:32],
        [hero.bottomAnchor constraintLessThanOrEqualToAnchor:_startButton.topAnchor constant:-24],

        [_startButton.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:32],
        [_startButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-32],
        [_startButton.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-16],
        [_startButton.heightAnchor constraintEqualToConstant:56]
    ]];

    [self _prepareEntranceAnimation];

    _introDismissController = [[IMWPullDownDismissController alloc] initWithView:self.view sheet:_introContainer];
    _introDismissController.delegate = self;
}

- (void)_prepareEntranceAnimation {
    for (UIView *view in @[_kickerLabel, _yearLabel, _rule]) {
        view.alpha = 0;
    }
    for (UIView *view in @[_titleLabel, _subtitleLabel, _startButton]) {
        view.alpha = 0;
        view.transform = CGAffineTransformMakeTranslation(0, 14);
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (_hasAnimated) return;
    _hasAnimated = YES;

    [UIView animateWithDuration:0.5
                          delay:0.15
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self->_kickerLabel.alpha = 1;
        self->_yearLabel.alpha = 1;
        self->_rule.alpha = 1;
    } completion:nil];

    NSArray<UIView *> *hero = @[_titleLabel, _subtitleLabel, _startButton];
    [hero enumerateObjectsUsingBlock:^(UIView *view, NSUInteger index, BOOL *stop) {
        [UIView animateWithDuration:0.68
                              delay:0.15 + index * 0.05
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            view.alpha = 1;
            view.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

- (void)_buttonTouchDown:(UIButton *)sender {
    [UIView animateWithDuration:0.15
                          delay:0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        sender.transform = CGAffineTransformMakeScale(0.98, 0.98);
    } completion:nil];
}

- (void)_buttonTouchUp:(UIButton *)sender {
    [UIView animateWithDuration:0.2
                          delay:0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        sender.transform = CGAffineTransformIdentity;
    } completion:nil];
}

#pragma mark - Pull-down dismissal

- (void)pullDownDismissControllerDidDismiss {
    [self dismissViewControllerAnimated:NO completion:nil];
}

- (void)_startButtonTapped:(UIButton *)sender {
    IMWDatabaseSnapshot *snapshot = self.snapshot;
    if (_story || _introDismissController.isInteracting || !snapshot) return;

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
    [UIView animateWithDuration:0.35
                          delay:0
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        storyView.alpha = 1;
        self->_introContainer.alpha = 0;
    } completion:^(BOOL finished) {
        self->_introContainer.hidden = YES;
        self.view.backgroundColor = UIColor.clearColor;
        storyView.userInteractionEnabled = YES;
    }];
}

@end
