#import "IMWContactAvatar.h"
#import "../../Database/model/IMWContactStats.h"

UIView *IMWContactAvatar(IMWContactStats *contact, CGFloat diameter) {
    UIImageView *avatar = [[UIImageView alloc] initWithImage:contact.contactImage];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.layer.cornerRadius = diameter / 2;
    avatar.translatesAutoresizingMaskIntoConstraints = NO;
    if (contact.contactImage) return avatar;

    avatar.backgroundColor = [UIColor systemGrayColor];
    NSString *name = [contact.displayName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (name.length && ![name isEqualToString:contact.contactIdentifier] &&
        ![name containsString:@"@"] && [name rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet]].location == 0) {
        UILabel *initial = [UILabel new];
        initial.text = [[name substringWithRange:[name rangeOfComposedCharacterSequenceAtIndex:0]] localizedUppercaseString];
        initial.font = [UIFont systemFontOfSize:diameter * 0.46 weight:UIFontWeightMedium];
        initial.textColor = [UIColor whiteColor];
        initial.textAlignment = NSTextAlignmentCenter;
        initial.adjustsFontSizeToFitWidth = YES;
        initial.frame = avatar.bounds;
        initial.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [avatar addSubview:initial];
    } else {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:diameter * 0.5];
        avatar.image = [UIImage systemImageNamed:@"person.fill" withConfiguration:config];
        avatar.contentMode = UIViewContentModeCenter;
        avatar.tintColor = [UIColor whiteColor];
    }
    return avatar;
}
