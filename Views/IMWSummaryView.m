#import "Core/IMWContactAvatar.h"
#import "IMWSummaryView.h"
#import "Core/IMWCounterLabel.h"
#import "../Database/IMWDatabaseSnapshot.h"

static NSString *IMWNumber(NSUInteger count) {
    return [NSNumberFormatter localizedStringFromNumber:@(count) numberStyle:NSNumberFormatterDecimalStyle];
}

static NSString *IMWMessageCount(NSUInteger count) {
    return [NSString stringWithFormat:@"%@ %@", IMWNumber(count), count == 1 ? @"message" : @"messages"];
}

@implementation IMWSummaryView {
    IMWCounterLabel *_total;
}

- (instancetype)initWithSnapshot:(IMWDatabaseSnapshot *)snapshot {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    NSString *heading = [NSString stringWithFormat:@"iMessage Wrapped · %ld%@", (long)snapshot.year,
                         snapshot.isInProgress ? @" SO FAR" : @""];
    UILabel *eyebrow = [self eyebrowLabelWithText:heading];
    eyebrow.adjustsFontSizeToFitWidth = YES;

    IMWMessageStats stats = snapshot.messageStats;
    _total = [[IMWCounterLabel alloc] initWithUpperBound:stats.total];
    _total.font = [UIFont monospacedDigitSystemFontOfSize:56 weight:UIFontWeightHeavy];
    _total.textColor = [UIColor labelColor];
    _total.textAlignment = NSTextAlignmentCenter;
    _total.adjustsFontSizeToFitWidth = YES;
    _total.minimumScaleFactor = 0.4;

    UILabel *caption = [self captionLabelWithText:stats.total == 1 ? @"message" : @"messages"];
    UILabel *split = [self subtitleLabelWithText:[NSString stringWithFormat:@"%@ sent  ·  %@ received",
                                                 IMWNumber(stats.sent), IMWNumber(stats.received)]];
    split.textAlignment = NSTextAlignmentCenter;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[eyebrow, _total, caption, split]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    [stack setCustomSpacing:10 afterView:eyebrow];
    [stack setCustomSpacing:4 afterView:_total];
    [stack setCustomSpacing:4 afterView:caption];
    [stack setCustomSpacing:24 afterView:split];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self _addHighlights:snapshot toStack:stack];

    UIScrollView *scroll = [self cardScrollView];
    [self.contentView addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *content = scroll.contentLayoutGuide;
    UILayoutGuide *frame = scroll.frameLayoutGuide;
    NSLayoutConstraint *fit = [content.heightAnchor constraintEqualToAnchor:frame.heightAnchor];
    fit.priority = UILayoutPriorityDefaultLow;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
        [content.widthAnchor constraintEqualToAnchor:frame.widthAnchor],
        [content.heightAnchor constraintGreaterThanOrEqualToAnchor:frame.heightAnchor],
        fit,
        [stack.centerYAnchor constraintEqualToAnchor:content.centerYAnchor],
        [stack.topAnchor constraintGreaterThanOrEqualToAnchor:content.topAnchor constant:24],
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20]
    ]];
    return self;
}

- (void)_addHighlights:(IMWDatabaseSnapshot *)snapshot toStack:(UIStackView *)stack {
    IMWContactStats *contact = snapshot.topContacts.firstObject;
    if (contact) {
        UIView *avatar = IMWContactAvatar(contact, 44);
        NSString *name = contact.displayName.length ? contact.displayName : contact.contactIdentifier;
        [stack addArrangedSubview:[self _row:@"Top contact" value:name detail:IMWMessageCount(contact.messageStats.total) icon:avatar]];
    }

    IMWEmojiCount *favorite = snapshot.topEmoji.firstObject;
    if (favorite) {
        UILabel *emoji = [UILabel new];
        emoji.font = [UIFont systemFontOfSize:34];
        emoji.textAlignment = NSTextAlignmentCenter;
        emoji.text = favorite.emoji;
        NSString *sent = [NSString stringWithFormat:@"%@ sent", IMWNumber(favorite.count)];
        [stack addArrangedSubview:[self _row:@"Favorite emoji" value:sent detail:nil icon:emoji]];
    }

    NSUInteger peak = 0, month = 0;
    for (NSUInteger i = 0; i < snapshot.monthlyMessageStats.count; i++) {
        IMWMessageStats stats;
        [snapshot.monthlyMessageStats[i] getValue:&stats size:sizeof(stats)];
        if (stats.total > peak) {
            peak = stats.total;
            month = i;
        }
    }
    if (peak) {
        NSString *name = [NSDateFormatter new].standaloneMonthSymbols[month];
        UIImageView *calendar = [self _symbol:@"calendar" color:[UIColor systemPurpleColor]];
        [stack addArrangedSubview:[self _row:@"Busiest month" value:name detail:IMWMessageCount(peak) icon:calendar]];
    }

    IMWContactStreak *streak = snapshot.longestContactStreak;
    if (streak) {
        NSString *days = [NSString stringWithFormat:@"%@ %@", IMWNumber(streak.days), streak.days == 1 ? @"day" : @"days"];
        UIImageView *flame = [self _symbol:@"flame.fill" color:[UIColor systemOrangeColor]];
        [stack addArrangedSubview:[self _row:@"Longest streak" value:days detail:streak.contactName icon:flame]];
    }
}

- (UIImageView *)_symbol:(NSString *)name color:(UIColor *)color {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:26 weight:UIImageSymbolWeightSemibold];
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:config]];
    icon.contentMode = UIViewContentModeCenter;
    icon.tintColor = color;
    icon.backgroundColor = [color colorWithAlphaComponent:0.12];
    icon.layer.cornerRadius = 22;
    return icon;
}

- (UIView *)_row:(NSString *)title value:(NSString *)value detail:(NSString *)detail icon:(UIView *)icon {
    UILabel *label = [self subtitleLabelWithText:title];
    label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    UILabel *primary = [self titleLabelWithText:value];
    primary.font = [UIFont boldSystemFontOfSize:19];
    UIStackView *text = [[UIStackView alloc] initWithArrangedSubviews:@[label, primary]];
    text.axis = UILayoutConstraintAxisVertical;
    text.spacing = 2;
    if (detail.length) {
        UILabel *secondary = [self subtitleLabelWithText:detail];
        secondary.font = [UIFont systemFontOfSize:13];
        secondary.numberOfLines = 1;
        [text addArrangedSubview:secondary];
    }

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[icon, text]];
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 14;
    row.layoutMarginsRelativeArrangement = YES;
    row.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(10, 14, 10, 14);
    row.backgroundColor = [UIColor tertiarySystemGroupedBackgroundColor];
    row.layer.cornerRadius = 18;
    row.layer.cornerCurve = kCACornerCurveContinuous;
    [NSLayoutConstraint activateConstraints:@[
        [icon.widthAnchor constraintEqualToConstant:44],
        [icon.heightAnchor constraintEqualToConstant:44]
    ]];
    return row;
}

- (void)prepareForDisplay {
    [_total reset];
}

- (void)playAnimations {
    [_total startCounting];
}

@end
