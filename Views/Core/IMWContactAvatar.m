#import "IMWContactAvatar.h"
#import "../../Database/model/IMWContactStats.h"

static UIImage *IMWGenericAvatar(CGFloat diameter) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(diameter, diameter)];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        // Draw in a unit square so the shoulders meet the circular edge at every size.
        CGContextRef cg = context.CGContext;
        CGContextScaleCTM(cg, diameter, diameter);
        CGContextAddEllipseInRect(cg, CGRectMake(0, 0, 1, 1));
        CGContextClip(cg);

        CGFloat colors[] = {0.68, 0.71, 0.76, 1, 0.49, 0.52, 0.58, 1};
        CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColorComponents(rgb, colors, NULL, 2);
        CGContextDrawLinearGradient(cg, gradient, CGPointZero, CGPointMake(0, 1), 0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(rgb);

        CGContextSetFillColorWithColor(cg, [UIColor whiteColor].CGColor);
        CGContextFillEllipseInRect(cg, CGRectMake(0.31, 0.18, 0.38, 0.40));
        CGContextFillEllipseInRect(cg, CGRectMake(0.10, 0.63, 0.80, 0.58));
    }];
}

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
        avatar.backgroundColor = [UIColor clearColor];
        avatar.layer.cornerRadius = 0;
        avatar.image = IMWGenericAvatar(diameter);
        avatar.contentMode = UIViewContentModeScaleAspectFit;
    }
    return avatar;
}
