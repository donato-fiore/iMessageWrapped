#import "IMWCounterLabel.h"
#import <QuartzCore/QuartzCore.h>

static const CFTimeInterval kIMWCountDuration = 1.75;

@implementation IMWCounterLabel {
    NSInteger _lowerBound;
    NSInteger _upperBound;
    CADisplayLink *_displayLink;
    CFTimeInterval _startTime;
}

- (instancetype)initWithUpperBound:(NSInteger)upperBound {
    return [self initWithUpperBound:upperBound lowerBound:0];
}

- (instancetype)initWithUpperBound:(NSInteger)upperBound lowerBound:(NSInteger)lowerBound {
    if ((self = [super initWithFrame:CGRectZero])) {
        _upperBound = upperBound;
        _lowerBound = lowerBound;
        [self _showValue:lowerBound];
    }
    return self;
}

- (void)reset {
    [_displayLink invalidate];
    _displayLink = nil;
    [self _showValue:_lowerBound];
}

- (void)startCounting {
    [self reset];
    _startTime = CACurrentMediaTime();
    _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(_tick)];
    [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)_tick {
    double t = MIN((CACurrentMediaTime() - _startTime) / kIMWCountDuration, 1.0);
    double eased = 1.0 - pow(1.0 - t, 3);
    [self _showValue:_lowerBound + llround((_upperBound - _lowerBound) * eased)];

    if (t >= 1.0) {
        [_displayLink invalidate];
        _displayLink = nil;
    }
}

- (void)_showValue:(NSInteger)value {
    if (self.valueFormatter) {
        self.text = self.valueFormatter(value);
        return;
    }
    self.text = [NSNumberFormatter localizedStringFromNumber:@(value) numberStyle:NSNumberFormatterDecimalStyle];
}

- (void)setValueFormatter:(NSString *(^)(NSInteger))valueFormatter {
    _valueFormatter = [valueFormatter copy];
    [self _showValue:_lowerBound];
}

// The display link retains its target, so stop it when leaving the screen
- (void)willMoveToWindow:(UIWindow *)window {
    [super willMoveToWindow:window];
    if (!window && _displayLink) {
        [_displayLink invalidate];
        _displayLink = nil;
        [self _showValue:_upperBound];
    }
}

@end