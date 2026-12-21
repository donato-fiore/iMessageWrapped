#import "IMWTopEmojiView.h"
#import "Core/IMWCounterLabel.h"
#import "../Database/IMWMessageDatabase.h"
#import "../Localization/IMWLocalization.h"

static NSUInteger const kIMWFavoriteLimit = 5;
static CGFloat const kIMWEmojiTileSize = 56;

@implementation IMWTopEmojiView {
    IMWCounterLabel *_totalCounter;
    NSMutableArray<UIView *> *_tiles;
}

- (UIColor *)accentColor {
    return [UIColor systemOrangeColor];
}

- (instancetype)initWithTotal:(NSUInteger)total favorites:(NSArray<IMWEmojiCount *> *)favorites year:(NSInteger)year inProgress:(BOOL)inProgress {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _tiles = [NSMutableArray array];

    UILabel *eyebrow = [self eyebrowLabelWithText:IMWLocalizedString(@"topEmoji.eyebrow", @"Small label above the emoji count")];

    _totalCounter = [[IMWCounterLabel alloc] initWithUpperBound:total];
    _totalCounter.font = [UIFont monospacedDigitSystemFontOfSize:56 weight:UIFontWeightHeavy];
    _totalCounter.textColor = [UIColor labelColor];
    _totalCounter.textAlignment = NSTextAlignmentCenter;
    _totalCounter.adjustsFontSizeToFitWidth = YES;
    _totalCounter.minimumScaleFactor = 0.4;

    NSString *captionText = inProgress ? IMWLocalizedString(@"topEmoji.caption.currentYear", @"Caption under the emoji total this year") : IMWLocalizedFormat(@"topEmoji.caption.year", IMWYearString(year));
    UILabel *caption = [self captionLabelWithText:captionText];

    NSUInteger count = MIN(favorites.count, kIMWFavoriteLimit);
    NSString *sectionText;
    if (count) {
        sectionText = IMWLocalizedString(@"topEmoji.section.favorites", @"Heading above the favorite emoji");
    } else if (inProgress) {
        sectionText = IMWLocalizedString(@"topEmoji.section.noFavorites.currentYear", @"Shown when there are no favorite emoji yet this year");
    } else {
        sectionText = IMWLocalizedFormat(@"topEmoji.section.noFavorites.year", IMWYearString(year));
    }
    UILabel *section = [self sectionLabelWithText:sectionText];

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[eyebrow, _totalCounter, caption, section]];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = 4;
    [content setCustomSpacing:32 afterView:caption];
    [content setCustomSpacing:16 afterView:section];

    for (NSUInteger offset = 0; offset < count; offset += 3) {
        UIStackView *row = [UIStackView new];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.spacing = 12;
        row.translatesAutoresizingMaskIntoConstraints = NO;

        for (NSUInteger index = offset; index < MIN(offset + 3, count); index++) {
            IMWEmojiCount *entry = favorites[index];
            UIView *tile = [self _tileForEntry:entry];
            [row addArrangedSubview:tile];
            [_tiles addObject:tile];
        }

        UIView *rowContainer = [UIView new];
        [rowContainer addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [row.centerXAnchor constraintEqualToAnchor:rowContainer.centerXAnchor],
            [row.topAnchor constraintEqualToAnchor:rowContainer.topAnchor],
            [row.bottomAnchor constraintEqualToAnchor:rowContainer.bottomAnchor]
        ]];
        [content addArrangedSubview:rowContainer];
        [content setCustomSpacing:12 afterView:rowContainer];
    }

    UIScrollView *scrollView = [self cardScrollView];

    UIView *canvas = [UIView new];
    canvas.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:canvas];

    content.translatesAutoresizingMaskIntoConstraints = NO;
    [canvas addSubview:content];
    [self.contentView addSubview:scrollView];

    NSLayoutConstraint *canvasHeight = [canvas.heightAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.heightAnchor];
    canvasHeight.priority = UILayoutPriorityDefaultLow;

    NSLayoutConstraint *centerY = [content.centerYAnchor constraintEqualToAnchor:canvas.centerYAnchor];
    centerY.priority = UILayoutPriorityDefaultHigh;

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],
        [scrollView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],

        [canvas.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor],
        [canvas.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor],
        [canvas.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor],
        [canvas.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor],
        [canvas.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor],
        canvasHeight,

        [content.topAnchor constraintGreaterThanOrEqualToAnchor:canvas.topAnchor constant:28],
        [content.bottomAnchor constraintLessThanOrEqualToAnchor:canvas.bottomAnchor constant:-28],
        [content.leadingAnchor constraintEqualToAnchor:canvas.leadingAnchor constant:28],
        [content.trailingAnchor constraintEqualToAnchor:canvas.trailingAnchor constant:-28],
        centerY
    ]];

    return self;
}

- (UIView *)_tileForEntry:(IMWEmojiCount *)entry {
    UILabel *emoji = [UILabel new];
    emoji.text = entry.emoji;
    emoji.font = [UIFont systemFontOfSize:34];
    emoji.textAlignment = NSTextAlignmentCenter;
    emoji.backgroundColor = [UIColor tertiarySystemGroupedBackgroundColor];
    emoji.layer.cornerRadius = 18;
    emoji.layer.cornerCurve = kCACornerCurveContinuous;
    emoji.clipsToBounds = YES;
    emoji.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *count = [UILabel new];
    count.text = [NSNumberFormatter localizedStringFromNumber:@(entry.count) numberStyle:NSNumberFormatterDecimalStyle];
    count.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
    count.textColor = [UIColor secondaryLabelColor];
    count.textAlignment = NSTextAlignmentCenter;
    count.adjustsFontSizeToFitWidth = YES;
    count.minimumScaleFactor = 0.7;
    count.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *tile = [UIView new];
    [tile addSubview:emoji];
    [tile addSubview:count];

    [NSLayoutConstraint activateConstraints:@[
        [emoji.topAnchor constraintEqualToAnchor:tile.topAnchor],
        [emoji.leadingAnchor constraintEqualToAnchor:tile.leadingAnchor],
        [emoji.trailingAnchor constraintEqualToAnchor:tile.trailingAnchor],
        [emoji.widthAnchor constraintEqualToConstant:kIMWEmojiTileSize],
        [emoji.heightAnchor constraintEqualToAnchor:emoji.widthAnchor],
        [count.topAnchor constraintEqualToAnchor:emoji.bottomAnchor constant:6],
        [count.leadingAnchor constraintEqualToAnchor:tile.leadingAnchor],
        [count.trailingAnchor constraintEqualToAnchor:tile.trailingAnchor],
        [count.bottomAnchor constraintEqualToAnchor:tile.bottomAnchor]
    ]];

    tile.isAccessibilityElement = YES;
    tile.accessibilityLabel = IMWLocalizedFormat(@"topEmoji.tile.accessibility", entry.emoji, IMWLocalizedFormat(@"common.sent", (unsigned long)entry.count));

    return tile;
}

- (void)prepareForDisplay {
    [_totalCounter reset];
    for (UIView *tile in _tiles) {
        tile.transform = CGAffineTransformConcat(CGAffineTransformMakeScale(0.7, 0.7), CGAffineTransformMakeRotation(-0.12));
    }
}

- (void)playAnimations {
    [_totalCounter startCounting];

    UIViewAnimationOptions options = UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction;
    [_tiles enumerateObjectsUsingBlock:^(UIView *tile, NSUInteger index, BOOL *stop) {
        [UIView animateWithDuration:0.5 delay:index * 0.04 usingSpringWithDamping:0.6 initialSpringVelocity:0.8 options:options animations:^{
            tile.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

@end
