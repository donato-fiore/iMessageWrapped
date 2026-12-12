#import <UIKit/UIKit.h>

@interface IMWCounterLabel : UILabel
@property (nonatomic, copy) NSString *suffix;

- (instancetype)initWithUpperBound:(NSInteger)upperBound;
- (instancetype)initWithUpperBound:(NSInteger)upperBound lowerBound:(NSInteger)lowerBound;
- (void)reset;
- (void)startCounting;
@end