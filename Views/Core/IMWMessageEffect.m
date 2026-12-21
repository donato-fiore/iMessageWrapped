#import "IMWMessageEffect.h"

@protocol IMWMessageEffectLayer <NSObject>
- (void)setZIndex:(NSInteger)index;
- (void)startAnimation;
@optional
- (void)stopAnimation;
@end

@implementation IMWMessageEffect {
    NSArray<UIView<IMWMessageEffectLayer> *> *_layers;
    UIView *_scrim;
}

+ (instancetype)playSparklesBehindContentInView:(UIView *)host {
    return [self play:@"CKSparklesEffect" inView:host duration:5 foreground:NO];
}

+ (instancetype)playConfettiInView:(UIView *)host {
    return [self play:@"CKConfettiEffect" inView:host duration:6 foreground:YES];
}

+ (instancetype)play:(NSString *)name inView:(UIView *)host duration:(NSTimeInterval)duration foreground:(BOOL)foreground {
    if (UIAccessibilityIsReduceMotionEnabled() || CGRectIsEmpty(host.bounds)) return nil;

    NSString *className = [name stringByAppendingString:@"View"];
    Class cls = NSClassFromString(className);
    if (!cls) {
        NSString *path = [NSString stringWithFormat:@"/System/Library/Messages/iMessageEffects/%@.bundle", name];
        if (![[NSBundle bundleWithPath:path] load]) return nil;
        cls = NSClassFromString(className);
    }
    if (![cls isSubclassOfClass:UIView.class] ||
        ![cls instancesRespondToSelector:@selector(setZIndex:)] ||
        ![cls instancesRespondToSelector:@selector(startAnimation)]) return nil;

    IMWMessageEffect *effect = [self new];
    UIView<IMWMessageEffectLayer> *back = [[cls alloc] initWithFrame:host.bounds];
    if (!back) return nil;
    [back setZIndex:0];
    [host insertSubview:back atIndex:0];
    effect->_layers = @[back];

    // Keep background effects from washing out content
    if (!foreground) {
        UIColor *background = [host.backgroundColor ?: [UIColor systemBackgroundColor] resolvedColorWithTraitCollection:host.traitCollection];
        UIView *scrim = [[UIView alloc] initWithFrame:host.bounds];
        scrim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        scrim.userInteractionEnabled = NO;
        scrim.backgroundColor = [background colorWithAlphaComponent:0.65];
        [host insertSubview:scrim atIndex:1];
        effect->_scrim = scrim;
    }

    // ChatKit places the top layer above the transcript, separate from the background.
    if (foreground) {
        UIView<IMWMessageEffectLayer> *front = [[cls alloc] initWithFrame:host.bounds];
        if (front) {
            [front setZIndex:3];
            [host addSubview:front];
            effect->_layers = @[back, front];
        }
    }
    for (UIView<IMWMessageEffectLayer> *view in effect->_layers) {
        view.userInteractionEnabled = NO;
        view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [view startAnimation];
    }

    __weak IMWMessageEffect *weakEffect = effect;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(duration * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakEffect stop];
    });
    return effect;
}

- (void)stop {
    for (UIView<IMWMessageEffectLayer> *view in _layers) {
        if ([view respondsToSelector:@selector(stopAnimation)]) [view stopAnimation];
        [view removeFromSuperview];
    }
    _layers = nil;
    [_scrim removeFromSuperview];
    _scrim = nil;
}

@end
