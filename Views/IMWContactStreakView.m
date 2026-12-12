#import "IMWContactStreakView.h"
#import "../Database/IMWMessageDatabase.h"

static CGFloat const kIMWStreakAvatarSize = 110;

@implementation IMWContactStreakView {
    UIView *_avatar;
    UIImageView *_flame;
}

- (UIColor *)accentColor {
    return UIColor.systemRedColor;
}

- (instancetype)initWithStreak:(IMWContactStreak *)streak {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    UILabel *eyebrow = [self eyebrowLabelWithText:@"LONGEST STREAK"];

    _avatar = [UIView new];

    UIImageView *photo = [[UIImageView alloc] initWithImage:streak.contactImage];
    photo.backgroundColor = streak.contactImage ? UIColor.systemYellowColor : UIColor.tertiarySystemGroupedBackgroundColor;
    photo.contentMode = UIViewContentModeScaleAspectFill;
    photo.layer.cornerRadius = kIMWStreakAvatarSize / 2;
    photo.clipsToBounds = YES;
    photo.translatesAutoresizingMaskIntoConstraints = NO;
    [_avatar addSubview:photo];

    if (!streak.contactImage) {
        NSString *symbol = streak ? @"person.fill" : @"flame";
        UIImageView *placeholder = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
        placeholder.tintColor = UIColor.secondaryLabelColor;
        placeholder.translatesAutoresizingMaskIntoConstraints = NO;
        [photo addSubview:placeholder];
        [NSLayoutConstraint activateConstraints:@[
            [placeholder.centerXAnchor constraintEqualToAnchor:photo.centerXAnchor],
            [placeholder.centerYAnchor constraintEqualToAnchor:photo.centerYAnchor]
        ]];
    }

    UIImageSymbolConfiguration *flameConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:24
                                                                                                    weight:UIImageSymbolWeightSemibold];
    _flame = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"flame.fill"
                                                       withConfiguration:flameConfiguration]];
    _flame.tintColor = UIColor.systemOrangeColor;
    _flame.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
    _flame.contentMode = UIViewContentModeCenter;
    _flame.layer.cornerRadius = 20;
    _flame.translatesAutoresizingMaskIntoConstraints = NO;
    [_avatar addSubview:_flame];

    UILabel *headline = [UILabel new];
    headline.textAlignment = NSTextAlignmentCenter;
    headline.numberOfLines = 0;
    headline.textColor = UIColor.labelColor;

    UILabel *dates = [UILabel new];
    dates.textAlignment = NSTextAlignmentCenter;
    dates.numberOfLines = 0;
    dates.textColor = UIColor.secondaryLabelColor;
    dates.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];

    if (streak) {
        NSString *dayFormat = streak.days == 1 ? @"%lu day" : @"%lu days";
        NSString *dayCount = [NSString localizedStringWithFormat:dayFormat, (unsigned long)streak.days];

        NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:dayCount
                                                                                attributes:@{
            NSFontAttributeName: [UIFont boldSystemFontOfSize:24],
            NSForegroundColorAttributeName: UIColor.labelColor
        }];

        NSString *withName = [NSString stringWithFormat:@" with %@", streak.contactName];
        NSAttributedString *nameText = [[NSAttributedString alloc] initWithString:withName
                                                                      attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:22],
            NSForegroundColorAttributeName: UIColor.labelColor
        }];

        [text appendAttributedString:nameText];
        headline.attributedText = text;

        NSDateIntervalFormatter *formatter = [NSDateIntervalFormatter new];
        formatter.dateStyle = NSDateIntervalFormatterMediumStyle;
        formatter.timeStyle = NSDateIntervalFormatterNoStyle;
        dates.text = [formatter stringFromDate:streak.startDate toDate:streak.endDate];
    } else {
        headline.text = @"No message streak this year";
        headline.font = [UIFont systemFontOfSize:20 weight:UIFontWeightMedium];
    }

    NSArray<UIView *> *detailViews = streak ? @[headline, dates] : @[headline];
    UIStackView *details = [[UIStackView alloc] initWithArrangedSubviews:detailViews];
    details.axis = UILayoutConstraintAxisVertical;
    details.alignment = UIStackViewAlignmentFill;
    details.spacing = 8;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[eyebrow, _avatar, details]];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentCenter;
    content.spacing = 24;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentView addSubview:content];

    [NSLayoutConstraint activateConstraints:@[
        [_avatar.widthAnchor constraintEqualToConstant:kIMWStreakAvatarSize],
        [_avatar.heightAnchor constraintEqualToAnchor:_avatar.widthAnchor],

        [photo.topAnchor constraintEqualToAnchor:_avatar.topAnchor],
        [photo.bottomAnchor constraintEqualToAnchor:_avatar.bottomAnchor],
        [photo.leadingAnchor constraintEqualToAnchor:_avatar.leadingAnchor],
        [photo.trailingAnchor constraintEqualToAnchor:_avatar.trailingAnchor],

        [_flame.widthAnchor constraintEqualToConstant:40],
        [_flame.heightAnchor constraintEqualToAnchor:_flame.widthAnchor],
        [_flame.trailingAnchor constraintEqualToAnchor:_avatar.trailingAnchor],
        [_flame.bottomAnchor constraintEqualToAnchor:_avatar.bottomAnchor],

        [details.widthAnchor constraintLessThanOrEqualToAnchor:content.widthAnchor],

        [content.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        [content.topAnchor constraintGreaterThanOrEqualToAnchor:self.contentView.topAnchor constant:24],
        [content.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-24],
        [content.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:24],
        [content.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-24]
    ]];

    return self;
}

- (void)prepareForDisplay {
    _avatar.transform = CGAffineTransformMakeScale(0.8, 0.8);
    [_flame.layer removeAnimationForKey:@"pulse"];
}

- (void)playAnimations {
    [UIView animateWithDuration:0.6
                          delay:0
         usingSpringWithDamping:0.55
          initialSpringVelocity:0.9
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self->_avatar.transform = CGAffineTransformIdentity;
    } completion:nil];

    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pulse.fromValue = @1.0;
    pulse.toValue = @1.14;
    pulse.duration = 1.0;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;
    pulse.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_flame.layer addAnimation:pulse forKey:@"pulse"];
}

- (void)willMoveToWindow:(UIWindow *)window {
    [super willMoveToWindow:window];
    if (!window) [_flame.layer removeAnimationForKey:@"pulse"];
}

@end
