#import <UIKit/UIKit.h>

@interface IMWPageProgressView : UIView

@property (nonatomic, copy) void (^pageSelectedHandler)(NSUInteger page);

- (instancetype)initWithColors:(NSArray<UIColor *> *)colors;
- (void)setPage:(CGFloat)page;

@end
