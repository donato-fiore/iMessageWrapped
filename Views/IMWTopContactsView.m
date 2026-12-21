#import "Core/IMWContactAvatar.h"
#import "IMWTopContactsView.h"
#import "Core/IMWCounterLabel.h"
#import "../Database/model/IMWContactStats.h"
#import "../Localization/IMWLocalization.h"

static CGFloat const kIMWContactCardSpacing = 10;
static CGFloat const kIMWContactCardTopPadding = 4;
static CGFloat const kIMWContactCardBottomPadding = 20;

@implementation IMWTopContactsView {
    NSMutableArray<IMWCounterLabel *> *_counters;
    NSMutableArray<UIView *> *_cards;
    NSUInteger _visibleCardCount;
    CGFloat _headerHeight;
    UILabel *_subtitleLabel;
}

- (UIColor *)accentColor {
    return [UIColor systemGreenColor];
}

- (instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts year:(NSInteger)year inProgress:(BOOL)inProgress {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _counters = [NSMutableArray array];
    _cards = [NSMutableArray array];
    _visibleCardCount = NSUIntegerMax;

    UILabel *title = [self titleLabelWithText:IMWLocalizedString(@"topContacts.title", @"Top contacts page title")];
    UILabel *subtitle = [self subtitleLabelWithText:IMWLocalizedString(@"topContacts.subtitle", @"Top contacts page subtitle")];
    _subtitleLabel = subtitle;

    UIScrollView *scrollView = [self cardScrollView];

    UIStackView *cards = [UIStackView new];
    cards.axis = UILayoutConstraintAxisVertical;
    cards.spacing = kIMWContactCardSpacing;
    cards.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:cards];

    for (IMWContactStats *contact in contacts) {
        UIView *card = [self _cardForContact:contact];
        [cards addArrangedSubview:card];
        [_cards addObject:card];
    }

    if (contacts.count == 0) {
        NSString *emptyText = inProgress
            ? IMWLocalizedString(@"topContacts.empty.currentYear", @"Shown when there are no contacts this year")
            : IMWLocalizedFormat(@"topContacts.empty.year", IMWYearString(year));
        UILabel *empty = [self captionLabelWithText:emptyText];
        empty.numberOfLines = 0;
        [cards addArrangedSubview:empty];
    }

    [self.contentView addSubview:title];
    [self.contentView addSubview:subtitle];
    [self.contentView addSubview:scrollView];

    UILayoutGuide *content = scrollView.contentLayoutGuide;
    UILayoutGuide *frame = scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:24],
        [title.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [title.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24],

        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:4],
        [subtitle.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [subtitle.trailingAnchor constraintEqualToAnchor:title.trailingAnchor],

        [scrollView.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:16],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],
        [scrollView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],

        [cards.topAnchor constraintEqualToAnchor:content.topAnchor constant:kIMWContactCardTopPadding],
        [cards.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-kIMWContactCardBottomPadding],
        [cards.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [cards.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [cards.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-40]
    ]];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self.contentView layoutIfNeeded];
    _headerHeight = CGRectGetMaxY(_subtitleLabel.frame) + 16;
    [self _updateVisibleCards];
}

- (void)_updateVisibleCards {
    if (_cards.count == 0) return;

    CGFloat height = CGRectGetHeight(self.bounds) - _headerHeight;
    if (height <= 0) return;

    CGFloat padding = kIMWContactCardTopPadding + kIMWContactCardBottomPadding;
    NSInteger fit = (NSInteger)floor((height - padding + kIMWContactCardSpacing) / (68 + kIMWContactCardSpacing));
    NSUInteger visible = (NSUInteger)MAX(1, MIN((NSInteger)_cards.count, fit));

    if (visible == _visibleCardCount) return;
    _visibleCardCount = visible;

    [_cards enumerateObjectsUsingBlock:^(UIView *card, NSUInteger index, BOOL *stop) {
        card.hidden = index >= visible;
    }];
}

- (UIView *)_cardForContact:(IMWContactStats *)contact {
    UIView *avatar = IMWContactAvatar(contact, 48);

    UILabel *name = [UILabel new];
    name.text = contact.displayName.length ? contact.displayName : contact.contactIdentifier;
    name.font = [UIFont boldSystemFontOfSize:17];
    name.textColor = [UIColor labelColor];
    name.lineBreakMode = NSLineBreakByTruncatingTail;
    [name setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    IMWMessageStats stats = contact.messageStats;
    IMWCounterLabel *sent = [[IMWCounterLabel alloc] initWithUpperBound:stats.sent];
    sent.valueFormatter = ^NSString *(NSInteger value) {
        return IMWLocalizedFormat(@"common.sent", (unsigned long)value);
    };
    IMWCounterLabel *received = [[IMWCounterLabel alloc] initWithUpperBound:stats.received];
    received.valueFormatter = ^NSString *(NSInteger value) {
        return IMWLocalizedFormat(@"common.received", (unsigned long)value);
    };

    for (IMWCounterLabel *counter in @[sent, received]) {
        counter.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
        counter.textColor = [UIColor secondaryLabelColor];
        counter.adjustsFontSizeToFitWidth = YES;
        counter.minimumScaleFactor = 0.8;
        [_counters addObject:counter];
    }

    UILabel *dot = [UILabel new];
    dot.text = @"·";
    dot.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    dot.textColor = [UIColor tertiaryLabelColor];
    dot.isAccessibilityElement = NO;

    UIStackView *counts = [[UIStackView alloc] initWithArrangedSubviews:@[sent, dot, received]];
    counts.axis = UILayoutConstraintAxisHorizontal;
    counts.alignment = UIStackViewAlignmentCenter;
    counts.spacing = 6;

    UIStackView *details = [[UIStackView alloc] initWithArrangedSubviews:@[name, counts]];
    details.axis = UILayoutConstraintAxisVertical;
    details.alignment = UIStackViewAlignmentLeading;
    details.spacing = 2;

    UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[avatar, details]];
    card.axis = UILayoutConstraintAxisHorizontal;
    card.alignment = UIStackViewAlignmentCenter;
    card.spacing = 12;
    card.backgroundColor = [UIColor tertiarySystemGroupedBackgroundColor];
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(10, 10, 10, 14);
    card.layoutMarginsRelativeArrangement = YES;

    [NSLayoutConstraint activateConstraints:@[
        [avatar.widthAnchor constraintEqualToConstant:48],
        [avatar.heightAnchor constraintEqualToAnchor:avatar.widthAnchor],
        [card.heightAnchor constraintEqualToConstant:68]
    ]];

    return card;
}

- (void)prepareForDisplay {
    for (IMWCounterLabel *counter in _counters) {
        [counter reset];
    }
    for (UIView *card in _cards) {
        card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    }
}

- (void)playAnimations {
    for (IMWCounterLabel *counter in _counters) {
        [counter startCounting];
    }

    UIViewAnimationOptions options = UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction;
    [_cards enumerateObjectsUsingBlock:^(UIView *card, NSUInteger index, BOOL *stop) {
        [UIView animateWithDuration:0.9 delay:index * 0.1 usingSpringWithDamping:0.7 initialSpringVelocity:0.5 options:options animations:^{
            card.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

@end
