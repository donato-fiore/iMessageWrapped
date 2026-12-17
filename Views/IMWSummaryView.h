#import "Core/IMWPageView.h"

@class IMWDatabaseSnapshot;

@interface IMWSummaryView : IMWPageView
- (instancetype)initWithSnapshot:(IMWDatabaseSnapshot *)snapshot;
@end
