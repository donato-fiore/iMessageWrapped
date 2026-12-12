#import <UIKit/UIKit.h>

@interface IMWBarChartView : UIView

@property (nonatomic, copy) NSArray<NSNumber *> *values;
@property (nonatomic, copy) NSArray<NSString *> *labels;
@property (nonatomic) NSInteger highlightedIndex; // -1 for none
@property (nonatomic, copy) NSString *emptyMessage; // Shown when every value is zero

- (void)prepareForDisplay;
- (void)startAnimating;

@end
