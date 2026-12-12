#import "IMWPullDownDismissController.h"

static CGFloat const kIMWDismissDistanceThreshold = 120;
static CGFloat const kIMWDismissVelocityProjection = 0.2;
static CGFloat const kIMWDismissUpwardResistance = 0.18;

@interface IMWPullDownDismissController () <UIGestureRecognizerDelegate>
@end

@implementation IMWPullDownDismissController {
    UIView *_view;
    UIView *_sheet;
    UIPanGestureRecognizer *_gesture;
    UIColor *_hostBackgroundColor;
    BOOL _dragging;
    BOOL _settling;
}

- (instancetype)initWithView:(UIView *)view sheet:(UIView *)sheet {
    self = [super init];
    if (!self) return nil;

    _view = view;
    _sheet = sheet;

    CGFloat cornerRadius = [[UIScreen.mainScreen valueForKey:@"_displayCornerRadius"] doubleValue];
    sheet.layer.cornerRadius = cornerRadius;
    sheet.layer.cornerCurve = kCACornerCurveContinuous;
    sheet.clipsToBounds = YES;

    _gesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handlePan:)];
    _gesture.delegate = self;
    _gesture.maximumNumberOfTouches = 1;
    [view addGestureRecognizer:_gesture];

    return self;
}

- (BOOL)isInteracting {
    return _dragging || _settling;
}

- (BOOL)isEnabled {
    return _gesture.enabled;
}

- (void)setEnabled:(BOOL)enabled {
    _gesture.enabled = enabled;
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (_settling) return NO;

    UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
    CGPoint velocity = [pan velocityInView:_view];
    CGPoint translation = [pan translationInView:_view];

    CGFloat horizontal = fabs(velocity.x);
    CGFloat vertical = fabs(velocity.y);
    if (vertical < 1.0 && horizontal < 1.0) {
        horizontal = fabs(translation.x);
        vertical = fabs(translation.y);
    }

    BOOL downward = vertical >= 1.0 ? velocity.y > 0 : translation.y > 0;
    if (!downward || vertical <= horizontal * 1.15) return NO;

    id<IMWPullDownDismissControllerDragDelegate> dragDelegate = self.dragDelegate;
    if (dragDelegate) return [dragDelegate pullDownDismissControllerShouldBeginWithGesture:pan];

    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return [otherGestureRecognizer isKindOfClass:UIPanGestureRecognizer.class] && [otherGestureRecognizer.view isKindOfClass:UIScrollView.class];
}

- (void)_handlePan:(UIPanGestureRecognizer *)gesture {
    switch (gesture.state) {
        case UIGestureRecognizerStateBegan: {
            _dragging = YES;
            _hostBackgroundColor = _view.backgroundColor;
            _view.backgroundColor = UIColor.clearColor;

            id<IMWPullDownDismissControllerDragDelegate> dragDelegate = self.dragDelegate;
            if (dragDelegate) [dragDelegate pullDownDismissControllerDidBeginDraggingWithGesture:gesture];
            break;
        }
        case UIGestureRecognizerStateChanged:
            [self _updateWithTranslation:[gesture translationInView:_view].y];
            break;
        case UIGestureRecognizerStateEnded:
            [self _endWithVelocity:[gesture velocityInView:_view].y];
            break;
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed:
            [self _endWithVelocity:0];
            break;
        default:
            break;
    }
}

- (void)_updateWithTranslation:(CGFloat)translation {
    if (!_dragging) return;

    CGFloat offset = translation;
    if (offset < 0) offset *= kIMWDismissUpwardResistance;

    _sheet.transform = CGAffineTransformMakeTranslation(0, offset);
}

- (void)_endWithVelocity:(CGFloat)velocity {
    if (!_dragging) return;
    _dragging = NO;

    CGFloat height = CGRectGetHeight(_view.bounds);
    CGFloat translation = _sheet.transform.ty;
    CGFloat projected = translation + velocity * kIMWDismissVelocityProjection;
    CGFloat threshold = MAX(kIMWDismissDistanceThreshold, MIN(220.0, height * 0.18));
    CGFloat minimumTravel = MAX(44.0, threshold * 0.35);
    BOOL committed = translation > threshold || (projected > threshold && translation > minimumTravel);

    if (committed) {
        [self _commitWithVelocity:velocity];
    } else {
        [self _cancel];
    }
}

- (void)_commitWithVelocity:(CGFloat)velocity {
    _settling = YES;
    _gesture.enabled = NO;
    _sheet.userInteractionEnabled = NO;

    id<IMWPullDownDismissControllerDragDelegate> dragDelegate = self.dragDelegate;
    if (dragDelegate) [dragDelegate pullDownDismissControllerWillDismiss];

    CGFloat height = CGRectGetHeight(_view.bounds);
    CGFloat translation = _sheet.transform.ty;
    CGFloat remaining = MAX(1.0, height - translation);
    CGFloat springVelocity = MIN(4.0, MAX(0.0, velocity) / remaining);

    [UIView animateWithDuration:0.32
                          delay:0
         usingSpringWithDamping:1.0
          initialSpringVelocity:springVelocity
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self->_sheet.transform = CGAffineTransformMakeTranslation(0, height);
    } completion:^(BOOL finished) {
        self->_settling = NO;

        [self.delegate pullDownDismissControllerDidDismiss];
    }];
}

- (void)_cancel {
    _settling = YES;

    UIViewAnimationOptions options = UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction;
    [UIView animateWithDuration:0.3
                          delay:0
                        options:options
                     animations:^{
        self->_sheet.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        self->_settling = NO;
        self->_view.backgroundColor = self->_hostBackgroundColor;

        id<IMWPullDownDismissControllerDragDelegate> dragDelegate = self.dragDelegate;
        if (dragDelegate) [dragDelegate pullDownDismissControllerDidCancel];
    }];
}

@end
