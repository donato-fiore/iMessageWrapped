#import "IMWYearComparisonView.h"
#import "../Database/IMWDatabaseSnapshot.h"

@implementation IMWYearComparisonView {
    NSMutableArray<UIProgressView *> *_bars;
    NSArray<NSNumber *> *_counts;
    double _maximum;
}

- (instancetype)initWithSnapshot:(IMWDatabaseSnapshot *)snapshot {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _counts = snapshot.yearlySentCounts;
    _bars = [NSMutableArray array];
    _maximum = MAX(1, [[_counts valueForKeyPath:@"@max.self"] doubleValue]);

    NSNumber *sent = _counts.firstObject;
    NSString *period = snapshot.isInProgress ? @"this year" : @(snapshot.year).stringValue;
    if (!snapshot.isInProgress) period = [@"in " stringByAppendingString:period];
    UILabel *title = [self titleLabelWithText:[NSString stringWithFormat:@"You sent %@ %@ %@",
        [NSNumberFormatter localizedStringFromNumber:sent numberStyle:NSNumberFormatterDecimalStyle],
        sent.integerValue == 1 ? @"message" : @"messages", period]];
    title.numberOfLines = 0;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    if (_counts.count > 1) {
        NSString *prior = snapshot.isInProgress ? @"last year" : @(snapshot.year - 1).stringValue;
        UILabel *subtitle = [self subtitleLabelWithText:[self comparisonWithPeriod:prior]];
        [stack addArrangedSubview:subtitle];
        [stack setCustomSpacing:6 afterView:title];
        [stack setCustomSpacing:24 afterView:subtitle];
    }

    for (NSInteger i = 0; i < (NSInteger)_counts.count; i++) {
        [stack addArrangedSubview:[self cardForYear:snapshot.year - i count:_counts[i] highlighted:i == 0]];
    }
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24]
    ]];
    return self;
}

- (UIColor *)accentColor {
    return [UIColor systemYellowColor];
}

- (NSString *)comparisonWithPeriod:(NSString *)prior {
    double current = _counts[0].doubleValue;
    double previous = _counts[1].doubleValue;
    if (current == previous) return [NSString stringWithFormat:@"That’s the same as %@.", prior];
    if (!previous) return [NSString stringWithFormat:@"No sent messages recorded for %@.", prior];
    double percent = fabs(current - previous) * 100 / previous;
    NSString *change = percent < 1 ? @"less than 1%" : [NSString stringWithFormat:@"%.0f%%", percent];
    return [NSString stringWithFormat:@"That’s %@ %@ than %@.", change, current > previous ? @"more" : @"fewer", prior];
}

- (UIView *)cardForYear:(NSInteger)year count:(NSNumber *)count highlighted:(BOOL)highlighted {
    UILabel *yearLabel = [self captionLabelWithText:@(year).stringValue];
    yearLabel.textAlignment = NSTextAlignmentLeft;
    yearLabel.textColor = highlighted ? self.accentColor : UIColor.secondaryLabelColor;
    UILabel *total = [UILabel new];
    total.font = [UIFont monospacedDigitSystemFontOfSize:20 weight:UIFontWeightBold];
    total.text = [NSNumberFormatter localizedStringFromNumber:count numberStyle:NSNumberFormatterDecimalStyle];

    UIProgressView *bar = [UIProgressView new];
    bar.progressTintColor = highlighted ? self.accentColor : UIColor.systemGrayColor;
    bar.trackTintColor = UIColor.quaternarySystemFillColor;
    bar.progress = count.doubleValue / _maximum;
    [_bars addObject:bar];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[yearLabel, total]];
    row.distribution = UIStackViewDistributionEqualSpacing;
    UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[row, bar]];
    card.axis = UILayoutConstraintAxisVertical;
    card.spacing = 12;
    card.layoutMarginsRelativeArrangement = YES;
    card.layoutMargins = UIEdgeInsetsMake(16, 18, 18, 18);
    card.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.isAccessibilityElement = YES;
    card.accessibilityLabel = [NSString stringWithFormat:@"%@, %@ sent", yearLabel.text, total.text];
    return card;
}

- (void)prepareForDisplay {
    for (UIProgressView *bar in _bars) bar.progress = 0;
}

- (void)playAnimations {
    for (NSUInteger i = 0; i < _bars.count; i++) {
        [_bars[i] setProgress:_counts[i].doubleValue / _maximum animated:!UIAccessibilityIsReduceMotionEnabled()];
    }
}

@end
