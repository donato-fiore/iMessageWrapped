#import "IMWTopContactsView.h"
#import "IMWCounterLabel.h"
#import "../Database/model/IMWContactStats.h"

@implementation IMWTopContactsView {
    NSMutableArray<IMWCounterLabel *> *_counters;
}

- (instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    self.layer.cornerRadius = 28;
    self.clipsToBounds = YES;

    UIScrollView *scrollView = [UIScrollView new];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:scrollView];

    UIStackView *cards = [UIStackView new];
    cards.axis = UILayoutConstraintAxisVertical;
    cards.spacing = 9;
    cards.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:cards];

    _counters = [NSMutableArray array];
    NSUInteger count = MIN(contacts.count, 5);
    for (NSUInteger index = 0; index < count; index++) {
        [cards addArrangedSubview:[self _cardForContact:contacts[index]]];
    }
    if (count == 0) {
        UILabel *emptyLabel = [UILabel new];
        emptyLabel.text = @"No contacts for this year";
        emptyLabel.textColor = UIColor.labelColor;
        emptyLabel.textAlignment = NSTextAlignmentCenter;
        emptyLabel.numberOfLines = 0;
        [cards addArrangedSubview:emptyLabel];
    }

    UILayoutGuide *content = scrollView.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scrollView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [scrollView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [cards.topAnchor constraintEqualToAnchor:content.topAnchor constant:32],
        [cards.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-20],
        [cards.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:12],
        [cards.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-12],
        [cards.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor constant:-24]
    ]];

    return self;
}

- (UIView *)_cardForContact:(IMWContactStats *)contact {
    UIImageView *avatar = [[UIImageView alloc] initWithImage:contact.contactImage];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.backgroundColor = UIColor.systemGray4Color;
    avatar.layer.cornerRadius = 23;

    UILabel *nameLabel = [UILabel new];
    nameLabel.text = contact.displayName.length ? contact.displayName : contact.contactIdentifier;
    nameLabel.font = [UIFont boldSystemFontOfSize:18];
    nameLabel.textColor = UIColor.labelColor;
    nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [nameLabel setContentHuggingPriority:UILayoutPriorityDefaultLow - 1
                                forAxis:UILayoutConstraintAxisHorizontal];
    [nameLabel setContentCompressionResistancePriority:UILayoutPriorityDefaultHigh - 1
                                               forAxis:UILayoutConstraintAxisHorizontal];

    IMWMessageStats stats = contact.messageStats;
    IMWCounterLabel *sent = [[IMWCounterLabel alloc] initWithUpperBound:stats.sent];
    sent.suffix = @" sent";
    IMWCounterLabel *received = [[IMWCounterLabel alloc] initWithUpperBound:stats.received];
    received.suffix = @" received";
    for (IMWCounterLabel *counter in @[sent, received]) {
        counter.font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightRegular];
        counter.textColor = UIColor.secondaryLabelColor;
        counter.textAlignment = NSTextAlignmentRight;
        counter.adjustsFontSizeToFitWidth = YES;
        counter.minimumScaleFactor = 0.75;
        [_counters addObject:counter];
    }

    UIStackView *counts = [[UIStackView alloc] initWithArrangedSubviews:@[sent, received]];
    counts.axis = UILayoutConstraintAxisVertical;
    counts.spacing = 4;

    UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[avatar, nameLabel, counts]];
    card.alignment = UIStackViewAlignmentCenter;
    card.spacing = 10;
    card.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
    card.layer.cornerRadius = 15;
    card.layoutMargins = UIEdgeInsetsMake(10, 10, 10, 12);
    card.layoutMarginsRelativeArrangement = YES;

    [NSLayoutConstraint activateConstraints:@[
        [avatar.widthAnchor constraintEqualToConstant:46],
        [avatar.heightAnchor constraintEqualToAnchor:avatar.widthAnchor]
    ]];

    return card;
}

- (void)startCounting {
    for (IMWCounterLabel *counter in _counters) {
        [counter startCounting];
    }
}

@end
