#import "Core/IMWPageView.h"

@class IMWEmojiCount;

@interface IMWTopEmojiView : IMWPageView
- (instancetype)initWithTotal:(NSUInteger)total favorites:(NSArray<IMWEmojiCount *> *)favorites year:(NSInteger)year inProgress:(BOOL)inProgress;
@end
