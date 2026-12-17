#import <UIKit/UIKit.h>

@interface IMWMessageEffect : NSObject
+ (instancetype)playSparklesBehindContentInView:(UIView *)host;
+ (instancetype)playConfettiInView:(UIView *)host;
- (void)stop;
@end
