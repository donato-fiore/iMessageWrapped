#import "Core/IMWPageView.h"

@class IMWContactStreak;
@interface IMWContactStreakView : IMWPageView

- (instancetype)initWithStreak:(IMWContactStreak *)streak
                          year:(NSInteger)year
                    inProgress:(BOOL)inProgress;

@end
