#import "IMWPageProgressView.h"
#import "../../Localization/IMWLocalization.h"

static CGFloat const kIMWProgressLineWidth = 4;
static CGFloat const kIMWProgressSpacing = 6;

@interface IMWProgressSegmentView : UIView
@property (nonatomic, strong) UIColor *fillColor;
@property (nonatomic) CGFloat progress;
@end

@implementation IMWProgressSegmentView {
    CAShapeLayer *_trackLayer;
    CAShapeLayer *_fillLayer;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    _trackLayer = [CAShapeLayer layer];
    _trackLayer.lineWidth = kIMWProgressLineWidth;
    _trackLayer.lineCap = kCALineCapRound;
    _trackLayer.fillColor = [UIColor clearColor].CGColor;

    _fillLayer = [CAShapeLayer layer];
    _fillLayer.lineWidth = kIMWProgressLineWidth;
    _fillLayer.lineCap = kCALineCapRound;
    _fillLayer.fillColor = [UIColor clearColor].CGColor;

    [self.layer addSublayer:_trackLayer];
    [self.layer addSublayer:_fillLayer];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat inset = kIMWProgressLineWidth / 2;
    CGFloat midY = CGRectGetMidY(self.bounds);
    BOOL rightToLeft = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat startX = rightToLeft ? CGRectGetMaxX(self.bounds) - inset : inset;
    CGFloat endX = rightToLeft ? inset : CGRectGetMaxX(self.bounds) - inset;
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(startX, midY)];
    [path addLineToPoint:CGPointMake(endX, midY)];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _trackLayer.frame = self.bounds;
    _fillLayer.frame = self.bounds;
    _trackLayer.path = path.CGPath;
    _fillLayer.path = path.CGPath;
    _fillLayer.strokeEnd = _progress;
    [CATransaction commit];
}

- (void)setProgress:(CGFloat)progress {
    _progress = MAX(0, MIN(1, progress));
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fillLayer.strokeEnd = _progress;
    [CATransaction commit];
}

- (void)setFillColor:(UIColor *)fillColor {
    _fillColor = fillColor;
    [self _applyColors];
}

- (void)_applyColors {
    UIColor *fill = [_fillColor resolvedColorWithTraitCollection:self.traitCollection];
    UIColor *track = [[[UIColor labelColor] colorWithAlphaComponent:0.15] resolvedColorWithTraitCollection:self.traitCollection];
    _fillLayer.strokeColor = fill.CGColor;
    _trackLayer.strokeColor = track.CGColor;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self _applyColors];
}

@end

@implementation IMWPageProgressView {
    NSArray<IMWProgressSegmentView *> *_segments;
    NSUInteger _currentPage;
}

- (instancetype)initWithColors:(NSArray<UIColor *> *)colors {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.distribution = UIStackViewDistributionFillEqually;
    stack.spacing = kIMWProgressSpacing;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:stack];

    NSMutableArray<IMWProgressSegmentView *> *segments = [NSMutableArray arrayWithCapacity:colors.count];
    for (UIColor *color in colors) {
        IMWProgressSegmentView *segment = [IMWProgressSegmentView new];
        segment.fillColor = color;
        [stack addArrangedSubview:segment];
        [segments addObject:segment];
    }
    _segments = segments;

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [stack.heightAnchor constraintEqualToConstant:kIMWProgressLineWidth]
    ]];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(_handleTap:)];
    [self addGestureRecognizer:tap];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitAdjustable;
    self.accessibilityLabel = IMWLocalizedString(@"progress.accessibilityLabel", @"Accessibility label for the page indicator");

    return self;
}

- (void)setPage:(CGFloat)page {
    if (_segments.count == 0) return;

    NSUInteger pageIndex = MIN((NSUInteger)lround(MAX(0, page)), _segments.count - 1);
    _currentPage = pageIndex;

    self.accessibilityValue = IMWLocalizedFormat(@"progress.accessibilityValue", (unsigned long)(_currentPage + 1), (unsigned long)_segments.count);

    [_segments enumerateObjectsUsingBlock:^(IMWProgressSegmentView *segment, NSUInteger index, BOOL *stop) {
        segment.progress = page - (CGFloat)index + 1;
    }];
}

- (void)accessibilityIncrement {
    if (_currentPage + 1 < _segments.count && self.pageSelectedHandler) {
        self.pageSelectedHandler(_currentPage + 1);
    }
}

- (void)accessibilityDecrement {
    if (_currentPage > 0 && self.pageSelectedHandler) {
        self.pageSelectedHandler(_currentPage - 1);
    }
}

- (void)_handleTap:(UITapGestureRecognizer *)tap {
    CGFloat x = [tap locationInView:self].x;
    for (NSUInteger index = 0; index < _segments.count; index++) {
        CGRect frame = _segments[index].frame;
        if (x >= CGRectGetMinX(frame) && x <= CGRectGetMaxX(frame)) {
            if (self.pageSelectedHandler) self.pageSelectedHandler(index);
            return;
        }
    }
}

@end
