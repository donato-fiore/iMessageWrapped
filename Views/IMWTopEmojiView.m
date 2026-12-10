#import "IMWTopEmojiView.h"
#import "IMWCounterLabel.h"
#import "../Database/IMWMessageDatabase.h"

@implementation IMWTopEmojiView {
    IMWCounterLabel *_totalLabel;
}

- (instancetype)initWithTotal:(NSUInteger)total favorites:(NSArray<IMWEmojiCount *> *)favorites {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    self.layer.cornerRadius = 28;
    self.clipsToBounds = YES;

    UILabel *title = [self _labelWithText:@"Emoji Sent This Year" size:26 weight:UIFontWeightBold];
    _totalLabel = [[IMWCounterLabel alloc] initWithUpperBound:total];
    _totalLabel.font = [UIFont monospacedDigitSystemFontOfSize:56 weight:UIFontWeightHeavy];
    _totalLabel.textColor = UIColor.labelColor;
    _totalLabel.textAlignment = NSTextAlignmentCenter;
    _totalLabel.adjustsFontSizeToFitWidth = YES;
    _totalLabel.minimumScaleFactor = 0.5;

    NSUInteger count = MIN(favorites.count, 5);
    UILabel *subtitle = [self _labelWithText:count ? @"Your Favorites" : @"No favorites this year"
                                       size:17 weight:UIFontWeightSemibold];
    subtitle.textColor = UIColor.secondaryLabelColor;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[title, _totalLabel, subtitle]];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 14;
    for (NSUInteger offset = 0; offset < count; offset += 3) {
        UIStackView *row = [UIStackView new];
        row.spacing = 10;
        for (NSUInteger index = offset; index < MIN(offset + 3, count); index++) {
            IMWEmojiCount *entry = favorites[index];
            UILabel *tile = [self _labelWithText:entry.emoji size:34 weight:UIFontWeightRegular];
            tile.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
            tile.layer.cornerRadius = 16;
            tile.clipsToBounds = YES;
            tile.accessibilityLabel = [NSString stringWithFormat:@"%@, %lu sent", entry.emoji, (unsigned long)entry.count];
            [row addArrangedSubview:tile];
            [tile.widthAnchor constraintEqualToConstant:56].active = YES;
            [tile.heightAnchor constraintEqualToAnchor:tile.widthAnchor].active = YES;
        }
        UIView *rowContainer = [UIView new];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [rowContainer addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [row.centerXAnchor constraintEqualToAnchor:rowContainer.centerXAnchor],
            [row.topAnchor constraintEqualToAnchor:rowContainer.topAnchor],
            [row.bottomAnchor constraintEqualToAnchor:rowContainer.bottomAnchor]
        ]];
        [content addArrangedSubview:rowContainer];
    }

    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:scroll];
    UIView *canvas = [UIView new];
    canvas.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:canvas];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [canvas addSubview:content];

    NSLayoutConstraint *viewportHeight = [canvas.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor];
    viewportHeight.priority = UILayoutPriorityDefaultLow;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [canvas.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [canvas.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [canvas.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [canvas.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [canvas.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
        viewportHeight,
        [content.centerYAnchor constraintEqualToAnchor:canvas.centerYAnchor],
        [content.topAnchor constraintGreaterThanOrEqualToAnchor:canvas.topAnchor constant:20],
        [content.bottomAnchor constraintLessThanOrEqualToAnchor:canvas.bottomAnchor constant:-20],
        [content.leadingAnchor constraintEqualToAnchor:canvas.leadingAnchor constant:16],
        [content.trailingAnchor constraintEqualToAnchor:canvas.trailingAnchor constant:-16]
    ]];

    return self;
}

- (UILabel *)_labelWithText:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = UIColor.labelColor;
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 0;
    return label;
}

- (void)startCounting {
    [_totalLabel startCounting];
}

@end
