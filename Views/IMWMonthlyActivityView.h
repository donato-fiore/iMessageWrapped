#import "IMWPageView.h"

@interface IMWMonthlyActivityView : IMWPageView

- (instancetype)initWithMonthlyStats:(NSArray<NSValue *> *)monthlyStats
                                year:(NSInteger)year
                          inProgress:(BOOL)inProgress;

@end
