#import "IMWContactStreakView.h"
#import "IMWContainerViewController.h"
#import "IMWMessageTotalsView.h"
#import "IMWTopContactsView.h"
#import "IMWTopEmojiView.h"
#import "IMWBarChartView.h"

@implementation IMWContainerViewController {
    UIProgressView *_progressView;
    NSArray<UIView *> *_pages;
    UIButton *_prevButton;
    UIButton *_nextButton;
    NSInteger _index;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    _progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    _progressView.translatesAutoresizingMaskIntoConstraints = NO;
    [[self view] addSubview:_progressView];

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeClose];
    [closeButton addTarget:self action:@selector(_close) forControlEvents:UIControlEventTouchUpInside];
    closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [[self view] addSubview:closeButton];

    _prevButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_prevButton setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    [_prevButton setTitle:@" Previous" forState:UIControlStateNormal];
    [_prevButton addTarget:self action:@selector(_prev) forControlEvents:UIControlEventTouchUpInside];
    _prevButton.translatesAutoresizingMaskIntoConstraints = NO;
    [[self view] addSubview:_prevButton];

    _nextButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_nextButton setImage:[UIImage systemImageNamed:@"chevron.right"] forState:UIControlStateNormal];
    [_nextButton setTitle:@"Next " forState:UIControlStateNormal];
    [_nextButton addTarget:self action:@selector(_next) forControlEvents:UIControlEventTouchUpInside];
    _nextButton.translatesAutoresizingMaskIntoConstraints = NO;
    _nextButton.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    [[self view] addSubview:_nextButton];

    UILayoutGuide *safe = [[self view] safeAreaLayoutGuide];
    [NSLayoutConstraint activateConstraints:@[
        [closeButton.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [closeButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],

        [_progressView.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [_progressView.trailingAnchor constraintEqualToAnchor:closeButton.leadingAnchor constant:-12],
        [_progressView.centerYAnchor constraintEqualToAnchor:closeButton.centerYAnchor],

        [_prevButton.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [_prevButton.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-16],

        [_nextButton.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [_nextButton.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-16]
    ]];

    UISwipeGestureRecognizer *swipeLeft = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(_next)];
    swipeLeft.direction = UISwipeGestureRecognizerDirectionLeft;
    [[self view] addGestureRecognizer:swipeLeft];

    UISwipeGestureRecognizer *swipeRight = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(_prev)];
    swipeRight.direction = UISwipeGestureRecognizerDirectionRight;
    [[self view] addGestureRecognizer:swipeRight];

    IMWTopContactsView *contactsPage = [[IMWTopContactsView alloc] initWithContacts:self.snapshot.topContacts];
    IMWTopEmojiView *emojiPage = [[IMWTopEmojiView alloc] initWithTotal:self.snapshot.totalEmojiSent favorites:self.snapshot.topEmoji];
    IMWContactStreakView *streakPage = [[IMWContactStreakView alloc] initWithStreak:self.snapshot.longestContactStreak];
    _pages = @[
        [[IMWMessageTotalsView alloc] initWithMessageStats:self.snapshot.messageStats],
        contactsPage,
        emojiPage,
        [self _monthlyActivityPage],
        streakPage
    ];
    for (UIView *page in _pages) {
        page.translatesAutoresizingMaskIntoConstraints = NO;
        [self.view addSubview:page];
        [NSLayoutConstraint activateConstraints:@[
            [page.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
            [page.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24]
        ]];
        if (page == contactsPage || page == emojiPage || page == streakPage) {
            [NSLayoutConstraint activateConstraints:@[
                [page.topAnchor constraintEqualToAnchor:closeButton.bottomAnchor constant:12],
                [page.bottomAnchor constraintEqualToAnchor:_prevButton.topAnchor constant:-12]
            ]];
        } else {
            [page.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor].active = YES;
        }
    }

    [self _updateAnimated:NO];
}

- (UIView *)_monthlyActivityPage {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    NSArray<NSString *> *monthNames = formatter.monthSymbols;

    // A year that is still in progress should not chart months that haven't happened yet.
    NSArray<NSValue *> *monthlyStats = self.snapshot.monthlyMessageStats;
    if (self.snapshot.isInProgress) {
        NSInteger elapsedMonths = [[NSCalendar currentCalendar] component:NSCalendarUnitMonth fromDate:[NSDate date]];
        monthlyStats = [monthlyStats subarrayWithRange:NSMakeRange(0, MIN(monthlyStats.count, (NSUInteger)elapsedMonths))];
    }

    NSMutableArray<NSNumber *> *values = [NSMutableArray array];
    NSMutableArray<NSString *> *descriptions = [NSMutableArray array];
    NSUInteger peak = 0;
    NSInteger highlightedIndex = -1;
    for (NSValue *value in monthlyStats) {
        IMWMessageStats month;
        [value getValue:&month size:sizeof(month)];
        NSUInteger index = values.count;
        [values addObject:@(month.total)];
        NSString *total = [NSNumberFormatter localizedStringFromNumber:@(month.total)
                                                            numberStyle:NSNumberFormatterDecimalStyle];
        [descriptions addObject:[NSString stringWithFormat:@"%@: %@", monthNames[index], total]];
        if (month.total > peak) {
            peak = month.total;
            highlightedIndex = (NSInteger)index;
        }
    }

    UILabel *title = [UILabel new];
    title.text = @"Monthly Messages";
    title.font = [UIFont boldSystemFontOfSize:26];
    title.textAlignment = NSTextAlignmentCenter;
    title.numberOfLines = 0;

    IMWBarChartView *chart = [[IMWBarChartView alloc] initWithFrame:CGRectZero];
    chart.values = values;
    chart.labels = [formatter.veryShortMonthSymbols subarrayWithRange:NSMakeRange(0, values.count)];
    chart.highlightedIndex = highlightedIndex;
    chart.emptyMessage = self.snapshot.isInProgress
        ? @"No messages yet this year"
        : [NSString stringWithFormat:@"No messages in %ld", (long)self.snapshot.year];
    chart.isAccessibilityElement = YES;
    chart.accessibilityLabel = @"Monthly message totals";
    chart.accessibilityValue = peak ? [descriptions componentsJoinedByString:@", "] : chart.emptyMessage;

    UIStackView *page = [[UIStackView alloc] initWithArrangedSubviews:@[title, chart]];
    page.axis = UILayoutConstraintAxisVertical;
    page.spacing = 20;
    [chart.heightAnchor constraintEqualToConstant:150].active = YES;
    return page;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self _startCounters];
}

- (void)_updateAnimated:(BOOL)animated {
    for (NSUInteger i = 0; i < _pages.count; i++) {
        _pages[i].hidden = i != (NSUInteger)_index;
    }
    [_progressView setProgress:(float)(_index + 1) / _pages.count animated:animated];
    _prevButton.enabled = _index > 0;
    _nextButton.enabled = _index + 1 < (NSInteger)_pages.count;
    if (animated) [self _startCounters];
}

- (void)_prev {
    if (_index == 0) return;
    _index--;
    [self _updateAnimated:YES];
}

- (void)_next {
    if (_index + 1 >= (NSInteger)_pages.count) return;
    _index++;
    [self _updateAnimated:YES];
}

- (void)_close {
    [[[self presentingViewController] presentingViewController] dismissViewControllerAnimated:YES completion:nil];
}

- (void)_startCounters {
    UIView *page = _pages[_index];
    if ([page respondsToSelector:@selector(startCounting)]) {
        [(id)page startCounting];
    }
}

@end