#import "IMWMonthlyActivityView.h"
#import "Core/IMWBarChartView.h"
#import "../Database/model/Structs.h"
#import "../Localization/IMWLocalization.h"

@implementation IMWMonthlyActivityView {
    IMWBarChartView *_chart;
}

- (UIColor *)accentColor {
    return [UIColor systemPurpleColor];
}

- (instancetype)initWithMonthlyStats:(NSArray<NSValue *> *)monthlyStats year:(NSInteger)year inProgress:(BOOL)inProgress {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = [NSLocale currentLocale];
    formatter.calendar = calendar;
    NSArray<NSString *> *monthNames = formatter.monthSymbols;

    NSUInteger monthsToShow = monthlyStats.count;
    if (inProgress) {
        NSInteger elapsedMonths = [calendar component:NSCalendarUnitMonth fromDate:[NSDate date]];
        monthsToShow = MIN(monthsToShow, (NSUInteger)elapsedMonths);
    }
    monthsToShow = MIN(monthsToShow, monthNames.count);

    NSMutableArray<NSNumber *> *values = [NSMutableArray arrayWithCapacity:monthsToShow];
    NSMutableArray<NSString *> *descriptions = [NSMutableArray arrayWithCapacity:monthsToShow];
    NSUInteger peak = 0;
    NSInteger highlightedIndex = -1;

    for (NSUInteger index = 0; index < monthsToShow; index++) {
        IMWMessageStats month;
        [monthlyStats[index] getValue:&month size:sizeof(month)];
        [values addObject:@(month.total)];

        NSString *total = [NSNumberFormatter localizedStringFromNumber:@(month.total) numberStyle:NSNumberFormatterDecimalStyle];
        [descriptions addObject:IMWLocalizedFormat(@"monthly.month.accessibilityEntry", monthNames[index], total)];

        if (month.total > peak) {
            peak = month.total;
            highlightedIndex = (NSInteger)index;
        }
    }

    UILabel *title = [self titleLabelWithText:IMWLocalizedString(@"monthly.title", @"Monthly activity page title")];
    UILabel *subtitle = [self subtitleLabelWithText:IMWLocalizedString(@"monthly.subtitle", @"Monthly activity page subtitle")];

    _chart = [IMWBarChartView new];
    _chart.translatesAutoresizingMaskIntoConstraints = NO;
    _chart.values = values;
    _chart.labels = [self _monthLabelsFromFormatter:formatter count:values.count];
    _chart.highlightedIndex = highlightedIndex;
    _chart.emptyMessage = inProgress
        ? IMWLocalizedString(@"monthly.empty.currentYear", @"Shown when there are no messages yet this year")
        : IMWLocalizedFormat(@"monthly.empty.year", IMWYearString(year));
    _chart.isAccessibilityElement = YES;
    _chart.accessibilityLabel = IMWLocalizedString(@"monthly.chart.accessibilityLabel", @"Accessibility label for the monthly bar chart");
    NSListFormatter *listFormatter = [NSListFormatter new];
    listFormatter.locale = [NSLocale currentLocale];
    _chart.accessibilityValue = peak ? [listFormatter stringFromItems:descriptions] : _chart.emptyMessage;

    [self.contentView addSubview:title];
    [self.contentView addSubview:subtitle];
    [self.contentView addSubview:_chart];

    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:24],
        [title.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [title.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24],

        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:4],
        [subtitle.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [subtitle.trailingAnchor constraintEqualToAnchor:title.trailingAnchor],

        [_chart.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:16],
        [_chart.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-16],
        [_chart.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:20],
        [_chart.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-20]
    ]];

    return self;
}

- (NSArray<NSString *> *)_monthLabelsFromFormatter:(NSDateFormatter *)formatter count:(NSUInteger)count {
    NSArray<NSString *> *labels = formatter.veryShortMonthSymbols;
    if (labels.count < count) labels = formatter.shortMonthSymbols;
    if (labels.count < count) return @[];

    return [labels subarrayWithRange:NSMakeRange(0, count)];
}

- (void)prepareForDisplay {
    [_chart prepareForDisplay];
}

- (void)playAnimations {
    [_chart startAnimating];
}

@end
