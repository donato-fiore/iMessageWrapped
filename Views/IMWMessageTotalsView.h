#import <UIKit/UIKit.h>
#import "../Database/model/Structs.h"

@interface IMWMessageTotalsView : UIView

- (instancetype)initWithMessageStats:(IMWMessageStats)stats;

- (void)startCounting;

@end
