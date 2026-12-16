#import "IMWTopContactsView.h"
#import "IMWCounterLabel.h"
#import "../Database/model/IMWContactStats.h"

static NSUInteger const kIMWContactLimit = 5;

@implementation IMWTopContactsView {
    NSMutableArray<IMWCounterLabel *> *_counters;
    NSMutableArray<UIView *> *_cards;
}

-(UIColor *)accentColor {
    return UIColor.systemGreenColor;
}

-(instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts year:(NSInteger)year inProgress:(BOOL)inProgress {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _counters = [NSMutableArray array];
    _cards = [NSMutableArray array];

    UILabel *title = [self titleLabelWithText:@"Top Contacts"];
    UILabel *subtitle = [self subtitleLabelWithText:@"The people you talked to most"];

    UIScrollView *scrollView = [self cardScrollView];

    UIStackView *cards = [UIStackView new];
    cards.axis = UILayoutConstraintAxisVertical;
    cards.spacing = 10;
    cards.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:cards];

    NSUInteger count = MIN(contacts.count, kIMWContactLimit);
    for (NSUInteger index = 0; index < count; index++) {
        UIView *card = [self _cardForContact:contacts[index]];
        [cards addArrangedSubview:card];
        [_cards addObject:card];
    }

    if (count == 0) {
        NSString *emptyText = inProgress ? @"No contacts for this year" : [NSString stringWithFormat:@"No contacts in %ld", (long)year];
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

        [cards.topAnchor constraintEqualToAnchor:content.topAnchor constant:4],
        [cards.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-20],
        [cards.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [cards.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [cards.widthAnchor constraintEqualToAnchor:frame.widthAnchor constant:-40]
    ]];

    return self;
}

-(UIView *)_cardForContact:(IMWContactStats *)contact {
    UIImageView *avatar = [[UIImageView alloc] initWithImage:contact.contactImage];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.backgroundColor = UIColor.systemGray4Color;
    avatar.layer.cornerRadius = 24;
    avatar.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *name = [UILabel new];
    name.text = contact.displayName.length ? contact.displayName : contact.contactIdentifier;
    name.font = [UIFont boldSystemFontOfSize:17];
    name.textColor = UIColor.labelColor;
    name.lineBreakMode = NSLineBreakByTruncatingTail;
    [name setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    IMWMessageStats stats = contact.messageStats;
    IMWCounterLabel *sent = [[IMWCounterLabel alloc] initWithUpperBound:stats.sent];
    sent.suffix = @" sent";
    IMWCounterLabel *received = [[IMWCounterLabel alloc] initWithUpperBound:stats.received];
    received.suffix = @" received";

    for (IMWCounterLabel *counter in @[sent, received]) {
        counter.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
        counter.textColor = UIColor.secondaryLabelColor;
        counter.adjustsFontSizeToFitWidth = YES;
        counter.minimumScaleFactor = 0.8;
        [_counters addObject:counter];
    }

    UILabel *dot = [UILabel new];
    dot.text = @"·";
    dot.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    dot.textColor = UIColor.tertiaryLabelColor;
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
    card.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layoutMargins = UIEdgeInsetsMake(10, 10, 10, 14);
    card.layoutMarginsRelativeArrangement = YES;

    [NSLayoutConstraint activateConstraints:@[
        [avatar.widthAnchor constraintEqualToConstant:48],
        [avatar.heightAnchor constraintEqualToAnchor:avatar.widthAnchor]
    ]];

    return card;
}

-(void)prepareForDisplay {
    for (IMWCounterLabel *counter in _counters) {
        [counter reset];
    }
    for (UIView *card in _cards) {
        card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    }
}

-(void)playAnimations {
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
