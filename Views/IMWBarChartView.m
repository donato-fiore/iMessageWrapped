#import "IMWBarChartView.h"

@protocol IMWChatKitTheme <NSObject>
@optional
- (id<IMWChatKitTheme>)sharedInstance;
- (NSArray<UIColor *> *)blue_balloonColors;
@end

static NSArray<UIColor *> *IMWBlueBalloonColors(void) {
    Class themeClass = NSClassFromString(@"CKUITheme");
    id<IMWChatKitTheme> themeProvider = (id<IMWChatKitTheme>)themeClass;
    id<IMWChatKitTheme> theme = [themeProvider respondsToSelector:@selector(sharedInstance)]
        ? [themeProvider sharedInstance] : [themeClass new];
    if ([theme respondsToSelector:@selector(blue_balloonColors)]) {
        NSArray<UIColor *> *colors = [theme blue_balloonColors];
        if ([colors isKindOfClass:NSArray.class] && colors.count >= 2) {
            return colors;
        }
    }

    UIColor *blue = UIColor.systemBlueColor;
    return @[[blue colorWithAlphaComponent:0.55], blue];
}

@implementation IMWBarChartView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.contentMode = UIViewContentModeRedraw;
        _highlightedIndex = -1;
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

- (void)drawRect:(CGRect)rect {
    NSUInteger count = self.values.count;
    CGFloat height = CGRectGetHeight(self.bounds) - 28;
    CGFloat width = CGRectGetWidth(self.bounds);
    if (count == 0 || height <= 0 || width <= 0) return;

    CGFloat slot = width / count;
    CGFloat barWidth = slot * 0.7;
    double maximum = 1;
    for (NSNumber *value in self.values) {
        maximum = MAX(maximum, value.doubleValue);
    }

    NSDictionary *textAttributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: UIColor.secondaryLabelColor
    };
    CGContextRef context = UIGraphicsGetCurrentContext();

    for (NSUInteger index = 0; index < count; index++) {
        CGFloat barHeight = MAX(0, self.values[index].doubleValue) / maximum * height;
        CGFloat x = index * slot + (slot - barWidth) / 2;
        if (barHeight > 0) {
            CGRect bar = CGRectMake(x, height - barHeight, barWidth, barHeight);
            UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:bar
                                                          cornerRadius:MIN(barWidth, barHeight) / 2];
            if ((NSInteger)index == self.highlightedIndex) {
                CGContextSaveGState(context);
                [path addClip];
                NSMutableArray *colors = [NSMutableArray array];
                for (UIColor *color in IMWBlueBalloonColors()) {
                    if (![color isKindOfClass:UIColor.class]) continue;
                    UIColor *resolved = [color resolvedColorWithTraitCollection:self.traitCollection];
                    [colors addObject:(__bridge id)resolved.CGColor];
                }
                CGGradientRef gradient = CGGradientCreateWithColors(NULL, (__bridge CFArrayRef)colors, NULL);
                if (gradient) {
                    CGContextDrawLinearGradient(context, gradient, CGPointMake(x, CGRectGetMinY(bar)),
                                                CGPointMake(x, CGRectGetMaxY(bar)), 0);
                    CGGradientRelease(gradient);
                } else {
                    [UIColor.systemBlueColor setFill];
                    [path fill];
                }
                CGContextRestoreGState(context);
            } else {
                [UIColor.systemGray3Color setFill];
                [path fill];
            }
        }

        if (index < self.labels.count) {
            NSString *label = self.labels[index];
            CGSize size = [label sizeWithAttributes:textAttributes];
            [label drawAtPoint:CGPointMake(index * slot + (slot - size.width) / 2, height + 8)
                withAttributes:textAttributes];
        }
    }
}

@end
