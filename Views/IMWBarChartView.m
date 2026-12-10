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

// Keep per-bar labels short enough for a month slot
static NSString *IMWChartValueText(NSNumber *number) {
    double value = number.doubleValue;
    if (value < 1000) {
        return [NSNumberFormatter localizedStringFromNumber:number numberStyle:NSNumberFormatterDecimalStyle];
    }

    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    if (value < 10000) {
        formatter.maximumFractionDigits = 1;
        return [[formatter stringFromNumber:@(value / 1000.0)] stringByAppendingString:@"K"];
    }
    if (value < 1000000) {
        formatter.maximumFractionDigits = 0;
        return [[formatter stringFromNumber:@(value / 1000.0)] stringByAppendingString:@"K"];
    }
    if (value < 10000000) {
        formatter.maximumFractionDigits = 1;
        return [[formatter stringFromNumber:@(value / 1000000.0)] stringByAppendingString:@"M"];
    }
    formatter.maximumFractionDigits = 0;
    return [[formatter stringFromNumber:@(value / 1000000.0)] stringByAppendingString:@"M"];
}

@implementation IMWBarChartView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.contentMode = UIViewContentModeRedraw;
        _highlightedIndex = -1;
        _emptyMessage = @"No data";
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
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat bottomInset = 28;
    CGFloat topInset = 20;
    CGFloat chartHeight = CGRectGetHeight(self.bounds) - bottomInset - topInset;
    if (chartHeight <= 0 || width <= 0) return;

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

    NSDictionary *textAttributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: UIColor.secondaryLabelColor
    };
    CGFloat valueFontSize = MIN(10.0, MAX(8.0, slot * 0.38));
    NSDictionary *valueAttributes = @{
        NSFontAttributeName: [UIFont monospacedDigitSystemFontOfSize:valueFontSize weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: UIColor.secondaryLabelColor
    };
    CGContextRef context = UIGraphicsGetCurrentContext();

    for (NSUInteger index = 0; index < count; index++) {
        CGFloat value = MAX(0, self.values[index].doubleValue);
        CGFloat barHeight = value / maximum * chartHeight;
        CGFloat x = index * slot + (slot - barWidth) / 2;
        CGFloat barY = topInset + chartHeight - barHeight;
        if (barHeight > 0) {
            CGRect bar = CGRectMake(x, barY, barWidth, barHeight);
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

        NSString *valueText = IMWChartValueText(self.values[index]);
        CGSize valueSize = [valueText sizeWithAttributes:valueAttributes];
        [valueText drawAtPoint:CGPointMake(index * slot + (slot - valueSize.width) / 2, barY - valueSize.height - 2) withAttributes:valueAttributes];

        if (index < self.labels.count) {
            NSString *label = self.labels[index];
            CGSize size = [label sizeWithAttributes:textAttributes];
            [label drawAtPoint:CGPointMake(index * slot + (slot - size.width) / 2, topInset + chartHeight + 8)
                withAttributes:textAttributes];
        }
    }
}

- (void)_drawEmptyState {
    NSString *message = self.emptyMessage.length ? self.emptyMessage : @"No data";
    NSDictionary *attributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:16 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: UIColor.secondaryLabelColor
    };
    CGSize size = [message sizeWithAttributes:attributes];
    CGPoint origin = CGPointMake(CGRectGetMidX(self.bounds) - size.width / 2, CGRectGetMidY(self.bounds) - size.height / 2);
    [message drawAtPoint:origin withAttributes:attributes];
}

@end
