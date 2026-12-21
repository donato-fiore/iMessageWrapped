#import "IMWMessageTotalsView.h"
#import "Core/IMWCounterLabel.h"
#import "../Localization/IMWLocalization.h"

@implementation IMWMessageTotalsView {
    IMWCounterLabel *_totalCounter;
    IMWCounterLabel *_sentCounter;
    IMWCounterLabel *_receivedCounter;
}

- (instancetype)initWithMessageStats:(IMWMessageStats)stats year:(NSInteger)year inProgress:(BOOL)inProgress {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    UILabel *eyebrow = [self eyebrowLabelWithText:IMWLocalizedString(@"totals.eyebrow", @"Small label above the message total")];

    _totalCounter = [[IMWCounterLabel alloc] initWithUpperBound:stats.total];
    _totalCounter.font = [UIFont monospacedDigitSystemFontOfSize:64 weight:UIFontWeightHeavy];
    _totalCounter.textColor = [UIColor labelColor];
    _totalCounter.textAlignment = NSTextAlignmentCenter;
    _totalCounter.adjustsFontSizeToFitWidth = YES;
    _totalCounter.minimumScaleFactor = 0.4;

    NSString *captionText = inProgress
        ? IMWLocalizedFormat(@"totals.caption.currentYear", (unsigned long)stats.total)
        : IMWLocalizedFormat(@"totals.caption.year", (unsigned long)stats.total, IMWYearString(year));
    UILabel *caption = [self captionLabelWithText:captionText];

    _sentCounter = [self _statCounterWithUpperBound:stats.sent];
    _receivedCounter = [self _statCounterWithUpperBound:stats.received];
    UIStackView *panels = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self _panelWithTitle:IMWLocalizedString(@"totals.sent", @"Label for messages sent") counter:_sentCounter],
        [self _panelWithTitle:IMWLocalizedString(@"totals.received", @"Label for messages received") counter:_receivedCounter]
    ]];
    panels.axis = UILayoutConstraintAxisHorizontal;
    panels.distribution = UIStackViewDistributionFillEqually;
    panels.spacing = 12;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[eyebrow, _totalCounter, caption, panels]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 4;
    [stack setCustomSpacing:28 afterView:caption];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24],
        [panels.heightAnchor constraintEqualToConstant:96]
    ]];

    return self;
}

- (IMWCounterLabel *)_statCounterWithUpperBound:(NSUInteger)upperBound {
    IMWCounterLabel *counter = [[IMWCounterLabel alloc] initWithUpperBound:upperBound];
    counter.font = [UIFont monospacedDigitSystemFontOfSize:24 weight:UIFontWeightBold];
    counter.textColor = [UIColor labelColor];
    counter.textAlignment = NSTextAlignmentCenter;
    counter.adjustsFontSizeToFitWidth = YES;
    counter.minimumScaleFactor = 0.6;
    return counter;
}

- (UIView *)_panelWithTitle:(NSString *)title counter:(IMWCounterLabel *)counter {
    UILabel *label = [UILabel new];
    label.text = title;
    label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    label.textColor = [UIColor secondaryLabelColor];
    label.textAlignment = NSTextAlignmentCenter;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[label, counter]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 4;
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *panel = [UIView new];
    panel.backgroundColor = [UIColor tertiarySystemGroupedBackgroundColor];
    panel.layer.cornerRadius = 18;
    panel.layer.cornerCurve = kCACornerCurveContinuous;
    [panel addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.centerYAnchor constraintEqualToAnchor:panel.centerYAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:panel.leadingAnchor constant:10],
        [stack.trailingAnchor constraintEqualToAnchor:panel.trailingAnchor constant:-10]
    ]];

    return panel;
}

- (void)prepareForDisplay {
    for (IMWCounterLabel *counter in @[_totalCounter, _sentCounter, _receivedCounter]) {
        [counter reset];
    }
}

- (void)playAnimations {
    for (IMWCounterLabel *counter in @[_totalCounter, _sentCounter, _receivedCounter]) {
        [counter startCounting];
    }
}

@end
