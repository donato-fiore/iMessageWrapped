#import <UIKit/UIKit.h>

@class IMWEmojiCount;

@interface IMWTopEmojiView : UIView

- (instancetype)initWithTotal:(NSUInteger)total favorites:(NSArray<IMWEmojiCount *> *)favorites;

- (void)startCounting;

@end
