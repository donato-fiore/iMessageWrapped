#import "IMWContactStreakView.h"
#import "../Database/IMWMessageDatabase.h"

@implementation IMWContactStreakView

- (instancetype)initWithStreak:(IMWContactStreak *)streak {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    self.layer.cornerRadius = 28;

    UIView *avatar = [UIView new];
    UIImageView *photo = [[UIImageView alloc] initWithImage:streak.contactImage];
    photo.backgroundColor = UIColor.systemYellowColor;
    photo.contentMode = UIViewContentModeScaleAspectFill;
    photo.layer.cornerRadius = 55;
    photo.clipsToBounds = YES;
    photo.translatesAutoresizingMaskIntoConstraints = NO;
    [avatar addSubview:photo];

    UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:24
                                                                                                 weight:UIImageSymbolWeightSemibold];
    UIImageView *flame = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"flame.fill"
                                                                 withConfiguration:configuration]];
    flame.tintColor = UIColor.systemOrangeColor;
    flame.backgroundColor = UIColor.tertiarySystemGroupedBackgroundColor;
    flame.contentMode = UIViewContentModeCenter;
    flame.layer.cornerRadius = 20;
    flame.translatesAutoresizingMaskIntoConstraints = NO;
    [avatar addSubview:flame];

    UILabel *headline = [UILabel new];
    headline.textAlignment = NSTextAlignmentCenter;
    headline.numberOfLines = 0;
    headline.textColor = UIColor.labelColor;
    headline.font = [UIFont systemFontOfSize:22];
    UILabel *dates = [UILabel new];
    dates.textAlignment = NSTextAlignmentCenter;
    dates.numberOfLines = 0;
    dates.textColor = UIColor.secondaryLabelColor;
    dates.font = [UIFont systemFontOfSize:16];

    if (streak) {
        NSString *dayCount = [NSString localizedStringWithFormat:streak.days == 1 ? @"%lu day" : @"%lu days",
                                                                  (unsigned long)streak.days];
        NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:dayCount
            attributes:@{NSFontAttributeName: [UIFont boldSystemFontOfSize:22]}];
        [text appendAttributedString:[[NSAttributedString alloc] initWithString:
            [NSString stringWithFormat:@" with %@", streak.contactName]]];
        headline.attributedText = text;

        NSDateIntervalFormatter *formatter = [NSDateIntervalFormatter new];
        formatter.dateStyle = NSDateIntervalFormatterMediumStyle;
        formatter.timeStyle = NSDateIntervalFormatterNoStyle;
        dates.text = [formatter stringFromDate:streak.startDate toDate:streak.endDate];
    } else {
        headline.text = @"No message streak this year";
    }

    UIStackView *details = [[UIStackView alloc] initWithArrangedSubviews:streak ? @[headline, dates] : @[headline]];
    details.axis = UILayoutConstraintAxisVertical;
    details.spacing = 8;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[avatar, details]];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentCenter;
    content.spacing = 30;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:content];

    [NSLayoutConstraint activateConstraints:@[
        [avatar.widthAnchor constraintEqualToConstant:110],
        [avatar.heightAnchor constraintEqualToAnchor:avatar.widthAnchor],
        [photo.topAnchor constraintEqualToAnchor:avatar.topAnchor],
        [photo.bottomAnchor constraintEqualToAnchor:avatar.bottomAnchor],
        [photo.leadingAnchor constraintEqualToAnchor:avatar.leadingAnchor],
        [photo.trailingAnchor constraintEqualToAnchor:avatar.trailingAnchor],
        [flame.widthAnchor constraintEqualToConstant:40],
        [flame.heightAnchor constraintEqualToAnchor:flame.widthAnchor],
        [flame.trailingAnchor constraintEqualToAnchor:avatar.trailingAnchor],
        [flame.bottomAnchor constraintEqualToAnchor:avatar.bottomAnchor],
        [content.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [content.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
        [content.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
        [details.widthAnchor constraintEqualToAnchor:content.widthAnchor]
    ]];

    return self;
}

@end
