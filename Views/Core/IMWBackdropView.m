#import "IMWBackdropView.h"

@implementation IMWBackdropView {
    CAGradientLayer *_gradientLayer;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.userInteractionEnabled = NO;
    // Opaque base for the translucent gradient.
    self.backgroundColor = [UIColor systemBackgroundColor];

    _gradientLayer = [CAGradientLayer layer];
    _gradientLayer.startPoint = CGPointMake(0.5, 0);
    _gradientLayer.endPoint = CGPointMake(0.5, 1);
    [self.layer addSublayer:_gradientLayer];

    _accentColor = [UIColor systemBlueColor];
    [self _applyAccentColor];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradientLayer.frame = self.bounds;
    [CATransaction commit];
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    [self _applyAccentColor];
}

- (void)_applyAccentColor {
    UIColor *resolved = [_accentColor resolvedColorWithTraitCollection:self.traitCollection];
    UIColor *top = [resolved colorWithAlphaComponent:0.24];
    UIColor *bottom = [resolved colorWithAlphaComponent:0.03];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradientLayer.colors = @[(__bridge id)top.CGColor, (__bridge id)bottom.CGColor];
    [CATransaction commit];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self _applyAccentColor];
}

@end
