#import "IMWYearComparisonView.h"
#import "../Database/IMWDatabaseSnapshot.h"
#import "../Localization/IMWLocalization.h"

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
    NSString *titleText = snapshot.isInProgress
        ? IMWLocalizedFormat(@"yearComparison.title.currentYear", (unsigned long)sent.unsignedLongValue)
        : IMWLocalizedFormat(@"yearComparison.title.year", (unsigned long)sent.unsignedLongValue, IMWYearString(snapshot.year));
    UILabel *title = [self titleLabelWithText:titleText];
    title.numberOfLines = 0;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    if (_counts.count > 1) {
        NSString *prior = snapshot.isInProgress
            ? IMWLocalizedString(@"yearComparison.prior.lastYear", @"Refers to last year in comparison sentences")
            : IMWYearString(snapshot.year - 1);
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
    if (current == previous) return IMWLocalizedFormat(@"yearComparison.same", prior);
    if (!previous) return IMWLocalizedFormat(@"yearComparison.noPrevious", prior);
    double fraction = fabs(current - previous) / previous;
    NSString *change;
    if (fraction < 0.01) {
        change = IMWLocalizedString(@"yearComparison.change.lessThanOnePercent", @"Comparison of less than 1%");
    } else {
        NSNumberFormatter *formatter = [NSNumberFormatter new];
        formatter.locale = [NSLocale currentLocale];
        formatter.numberStyle = NSNumberFormatterPercentStyle;
        formatter.maximumFractionDigits = 0;
        change = [formatter stringFromNumber:@(fraction)];
    }
    if (current > previous) return IMWLocalizedFormat(@"yearComparison.more", change, prior);
    return IMWLocalizedFormat(@"yearComparison.fewer", change, prior);
}

- (UIView *)cardForYear:(NSInteger)year count:(NSNumber *)count highlighted:(BOOL)highlighted {
    UILabel *yearLabel = [self captionLabelWithText:IMWYearString(year)];
    yearLabel.textAlignment = NSTextAlignmentNatural;
    yearLabel.textColor = highlighted ? self.accentColor : [UIColor secondaryLabelColor];
    UILabel *total = [UILabel new];
    total.font = [UIFont monospacedDigitSystemFontOfSize:20 weight:UIFontWeightBold];
    total.text = [NSNumberFormatter localizedStringFromNumber:count numberStyle:NSNumberFormatterDecimalStyle];

    UIProgressView *bar = [UIProgressView new];
    bar.progressTintColor = highlighted ? self.accentColor : [UIColor systemGrayColor];
    bar.trackTintColor = [UIColor quaternarySystemFillColor];
    bar.progress = count.doubleValue / _maximum;
    if ([UIView userInterfaceLayoutDirectionForSemanticContentAttribute:self.semanticContentAttribute] == UIUserInterfaceLayoutDirectionRightToLeft) {
        bar.transform = CGAffineTransformMakeScale(-1, 1);
    }
    [_bars addObject:bar];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[yearLabel, total]];
    row.distribution = UIStackViewDistributionEqualSpacing;
    UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[row, bar]];
    card.axis = UILayoutConstraintAxisVertical;
    card.spacing = 12;
    card.layoutMarginsRelativeArrangement = YES;
    card.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(16, 18, 18, 18);
    card.backgroundColor = [UIColor tertiarySystemGroupedBackgroundColor];
    card.layer.cornerRadius = 18;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.isAccessibilityElement = YES;
    card.accessibilityLabel = IMWLocalizedFormat(@"yearComparison.card.accessibility", yearLabel.text, IMWLocalizedFormat(@"common.sent", (unsigned long)count.unsignedLongValue));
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
