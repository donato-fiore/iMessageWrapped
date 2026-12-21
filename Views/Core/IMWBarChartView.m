#import "IMWBarChartView.h"
#import <QuartzCore/QuartzCore.h>
#import "../../Localization/IMWLocalization.h"

@protocol IMWChatKitTheme <NSObject>
@optional
- (id<IMWChatKitTheme>)sharedInstance;
- (NSArray<UIColor *> *)blue_balloonColors;
@end

static CFTimeInterval const kIMWBarAnimationDuration = 0.9;
static CFTimeInterval const kIMWValueFadeDuration = 0.3;
static CGFloat const kIMWBarAreaScale = 0.6;

static NSArray<UIColor *> *IMWBlueBalloonColors(void) {
    Class themeClass = NSClassFromString(@"CKUITheme");
    id<IMWChatKitTheme> themeProvider = (id<IMWChatKitTheme>)themeClass;
    id<IMWChatKitTheme> theme = [themeProvider respondsToSelector:@selector(sharedInstance)] ? [themeProvider sharedInstance] : [themeClass new];

    if ([theme respondsToSelector:@selector(blue_balloonColors)]) {
        NSArray<UIColor *> *colors = [theme blue_balloonColors];
        if ([colors isKindOfClass:NSArray.class] && colors.count >= 2) {
            return colors;
        }
    }

    UIColor *blue = [UIColor systemBlueColor];
    return @[[blue colorWithAlphaComponent:0.55], blue];
}

// Keep per-bar labels short enough for a month slot
static NSString *IMWChartValueText(NSNumber *number) {
    double value = number.doubleValue;
    if (value < 1000) {
        return [NSNumberFormatter localizedStringFromNumber:number numberStyle:NSNumberFormatterDecimalStyle];
    }

    BOOL millions = value >= 1000000;
    BOOL oneDecimal = millions ? value < 10000000 : value < 10000;
    double divisor = millions ? 1000000.0 : 1000.0;

    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.locale = [NSLocale currentLocale];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    formatter.maximumFractionDigits = oneDecimal ? 1 : 0;

    NSString *suffix = millions
        ? IMWLocalizedString(@"chart.compact.millions", @"Shown after large numbers, like 2.5M")
        : IMWLocalizedString(@"chart.compact.thousands", @"Shown after large numbers, like 5K");
    return [[formatter stringFromNumber:@(value / divisor)] stringByAppendingString:suffix];
}

@implementation IMWBarChartView {
    CGFloat _animationProgress;
    CGFloat _valueLabelsAlpha;
    CADisplayLink *_displayLink;
    CFTimeInterval _animationStart;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentMode = UIViewContentModeRedraw;
        _highlightedIndex = -1;
        _emptyMessage = IMWLocalizedString(@"common.noData", @"Shown when a chart has no data");
    }
    return self;
}

- (void)setValues:(NSArray<NSNumber *> *)values {
    _values = [values copy];
    [self setNeedsDisplay];
}

- (void)setLabels:(NSArray<NSString *> *)labels {
    _labels = [labels copy];
    [self setNeedsDisplay];
}

- (void)setHighlightedIndex:(NSInteger)highlightedIndex {
    _highlightedIndex = highlightedIndex;
    [self setNeedsDisplay];
}

- (void)prepareForDisplay {
    [_displayLink invalidate];
    _displayLink = nil;
    _animationProgress = 0;
    _valueLabelsAlpha = 0;
    [self setNeedsDisplay];
}

- (void)startAnimating {
    [self prepareForDisplay];

    _animationStart = CACurrentMediaTime();
    _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(_tickAnimation)];
    [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)_tickAnimation {
    CFTimeInterval elapsed = CACurrentMediaTime() - _animationStart;
    double barProgress = MIN(elapsed / kIMWBarAnimationDuration, 1.0);
    _animationProgress = 1.0 - pow(1.0 - barProgress, 3);

    double labelStart = kIMWBarAnimationDuration - kIMWValueFadeDuration;
    double labelProgress = MIN(MAX((elapsed - labelStart) / kIMWValueFadeDuration, 0.0), 1.0);
    _valueLabelsAlpha = 1.0 - pow(1.0 - labelProgress, 2);

    [self setNeedsDisplay];

    if (elapsed >= kIMWBarAnimationDuration) {
        [_displayLink invalidate];
        _displayLink = nil;
    }
}

- (void)willMoveToWindow:(UIWindow *)window {
    [super willMoveToWindow:window];
    if (!window && _displayLink) {
        [_displayLink invalidate];
        _displayLink = nil;
        _animationProgress = 1;
        _valueLabelsAlpha = 1;
        [self setNeedsDisplay];
    }
}

- (void)drawRect:(CGRect)rect {
    NSUInteger count = self.values.count;
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);
    CGFloat labelSpace = 26;
    CGFloat availableHeight = height - labelSpace;
    if (availableHeight <= 0 || width <= 0) return;

    double maximum = 0;
    for (NSNumber *value in self.values) {
        maximum = MAX(maximum, value.doubleValue);
    }

    if (count == 0 || maximum <= 0) {
        [self _drawEmptyState];
        return;
    }

    CGFloat slot = width / count;
    CGFloat barWidth = slot * 0.7;
    CGFloat barAreaHeight = availableHeight * kIMWBarAreaScale;
    CGFloat blockHeight = barAreaHeight + labelSpace;
    CGFloat barAreaTop = MAX(0, (height - blockHeight) / 2);
    CGFloat barAreaBottom = barAreaTop + barAreaHeight;
    CGFloat labelBaseline = barAreaBottom + 8;

    NSDictionary *textAttributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor secondaryLabelColor]
    };
    CGFloat valueFontSize = MIN(10.0, MAX(8.0, slot * 0.38));
    NSDictionary *valueAttributes = @{
        NSFontAttributeName: [UIFont monospacedDigitSystemFontOfSize:valueFontSize weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [[UIColor secondaryLabelColor] colorWithAlphaComponent:_valueLabelsAlpha]
    };
    CGContextRef context = UIGraphicsGetCurrentContext();
    BOOL rightToLeft = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;

    for (NSUInteger index = 0; index < count; index++) {
        CGFloat value = MAX(0, self.values[index].doubleValue);
        CGFloat fullBarHeight = value / maximum * barAreaHeight;
        CGFloat barHeight = fullBarHeight * _animationProgress;
        CGFloat fullBarY = barAreaBottom - fullBarHeight;
        CGFloat barY = barAreaBottom - barHeight;
        CGFloat slotX = rightToLeft ? width - (index + 1) * slot : index * slot;
        CGFloat x = slotX + (slot - barWidth) / 2;

        if (barHeight > 0) {
            CGRect bar = CGRectMake(x, barY, barWidth, barHeight);
            UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:bar cornerRadius:MIN(barWidth, barHeight) / 2];
            if ((NSInteger)index == self.highlightedIndex) {
                CGContextSaveGState(context);
                [path addClip];
                NSMutableArray *colors = [NSMutableArray array];
                for (UIColor *color in IMWBlueBalloonColors()) {
                    if (![color isKindOfClass:[UIColor class]]) continue;
                    UIColor *resolved = [color resolvedColorWithTraitCollection:self.traitCollection];
                    [colors addObject:(__bridge id)resolved.CGColor];
                }
                CGGradientRef gradient = colors.count >= 2 ? CGGradientCreateWithColors(NULL, (__bridge CFArrayRef)colors, NULL) : NULL;
                if (gradient) {
                    CGContextDrawLinearGradient(context, gradient, CGPointMake(x, CGRectGetMinY(bar)), CGPointMake(x, CGRectGetMaxY(bar)), 0);
                    CGGradientRelease(gradient);
                } else {
                    [[UIColor systemBlueColor] setFill];
                    [path fill];
                }
                CGContextRestoreGState(context);
            } else {
                [[UIColor systemGray3Color] setFill];
                [path fill];
            }
        }

        NSString *valueText = IMWChartValueText(self.values[index]);
        CGSize valueSize = [valueText sizeWithAttributes:valueAttributes];
        CGPoint valuePoint = CGPointMake(slotX + (slot - valueSize.width) / 2, fullBarY - valueSize.height - 2);
        [valueText drawAtPoint:valuePoint withAttributes:valueAttributes];

        if (index < self.labels.count) {
            NSString *label = self.labels[index];
            CGSize size = [label sizeWithAttributes:textAttributes];
            [label drawAtPoint:CGPointMake(slotX + (slot - size.width) / 2, labelBaseline) withAttributes:textAttributes];
        }
    }
}

- (void)_drawEmptyState {
    NSString *message = self.emptyMessage.length ? self.emptyMessage : IMWLocalizedString(@"common.noData", @"Shown when a chart has no data");
    NSDictionary *attributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:16 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor secondaryLabelColor]
    };
    CGSize size = [message sizeWithAttributes:attributes];
    CGPoint origin = CGPointMake(CGRectGetMidX(self.bounds) - size.width / 2, CGRectGetMidY(self.bounds) - size.height / 2);
    [message drawAtPoint:origin withAttributes:attributes];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];

    if (previousTraitCollection.userInterfaceStyle != self.traitCollection.userInterfaceStyle ||
        previousTraitCollection.layoutDirection != self.traitCollection.layoutDirection) {
        [self setNeedsDisplay];
    }
}

@end
