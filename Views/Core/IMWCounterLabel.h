#import <UIKit/UIKit.h>

@interface IMWCounterLabel : UILabel
// Formats the displayed value. Defaults to the localized decimal representation.
@property (nonatomic, copy) NSString *(^valueFormatter)(NSInteger value);
- (instancetype)initWithUpperBound:(NSInteger)upperBound;
- (instancetype)initWithUpperBound:(NSInteger)upperBound lowerBound:(NSInteger)lowerBound;
- (void)reset;
- (void)startCounting;
@end