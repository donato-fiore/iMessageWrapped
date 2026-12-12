#import "IMWPageView.h"
#import "../Database/model/Structs.h"

@interface IMWMessageTotalsView : IMWPageView

- (instancetype)initWithMessageStats:(IMWMessageStats)stats;

@end
