#import "IMWMessageTotalsView.h"
#import "IMWCounterLabel.h"

@implementation IMWMessageTotalsView {
    IMWCounterLabel *_counter;
}

- (instancetype)initWithMessageStats:(IMWMessageStats)stats {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _counter = [[IMWCounterLabel alloc] initWithUpperBound:stats.total lowerBound:stats.total / 2];
    _counter.suffix = @" messages";
    _counter.font = [UIFont monospacedDigitSystemFontOfSize:32 weight:UIFontWeightBold];
    _counter.textAlignment = NSTextAlignmentCenter;

    UILabel *bodyLabel = [UILabel new];
    bodyLabel.text = [NSString stringWithFormat:@"%lu sent\n%lu received",
        (unsigned long)stats.sent, (unsigned long)stats.received];
    bodyLabel.font = [UIFont systemFontOfSize:22];
    bodyLabel.textColor = [UIColor secondaryLabelColor];
    bodyLabel.numberOfLines = 0;
    bodyLabel.textAlignment = NSTextAlignmentCenter;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[_counter, bodyLabel]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:self.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor]
    ]];

    return self;
}

- (void)startCounting {
    [_counter startCounting];
}

@end
