#import "Core/IMWPageView.h"
#import "../Database/model/Structs.h"

@interface IMWMessageTotalsView : IMWPageView
- (instancetype)initWithMessageStats:(IMWMessageStats)stats year:(NSInteger)year inProgress:(BOOL)inProgress;
@end
