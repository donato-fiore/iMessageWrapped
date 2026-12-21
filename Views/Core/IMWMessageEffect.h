#import <UIKit/UIKit.h>

@interface IMWMessageEffect : NSObject
+ (instancetype)playSparklesBehindContentInView:(UIView *)host;
+ (instancetype)playConfettiBehindContentInView:(UIView *)host;
- (void)stop;
@end
