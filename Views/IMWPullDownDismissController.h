#import <UIKit/UIKit.h>

@protocol IMWPullDownDismissControllerDelegate <NSObject>
- (void)pullDownDismissControllerDidDismiss;
@end

@protocol IMWPullDownDismissControllerDragDelegate <NSObject>
- (BOOL)pullDownDismissControllerShouldBeginWithGesture:(UIPanGestureRecognizer *)gesture;
- (void)pullDownDismissControllerDidBeginDraggingWithGesture:(UIPanGestureRecognizer *)gesture;
- (void)pullDownDismissControllerWillDismiss;
- (void)pullDownDismissControllerDidCancel;
@end

@interface IMWPullDownDismissController : NSObject

- (instancetype)initWithView:(UIView *)view sheet:(UIView *)sheet;

@property (nonatomic, weak) id<IMWPullDownDismissControllerDelegate> delegate;
@property (nonatomic, weak) id<IMWPullDownDismissControllerDragDelegate> dragDelegate;
@property (nonatomic, assign, getter=isEnabled) BOOL enabled;
@property (nonatomic, readonly, getter=isInteracting) BOOL interacting;

@end
