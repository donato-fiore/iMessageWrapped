#import "Core/IMWPageView.h"

@class IMWContactStats;

@interface IMWTopContactsView : IMWPageView
- (instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts year:(NSInteger)year inProgress:(BOOL)inProgress;
@end
