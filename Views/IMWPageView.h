#import <UIKit/UIKit.h>

@interface IMWPageView : UIView

@property (nonatomic, strong, readonly) UIView *contentView;
@property (nonatomic, strong, readonly) UIColor *accentColor;

- (void)prepareForDisplay;
- (void)playAnimations;

- (UILabel *)eyebrowLabelWithText:(NSString *)text;
- (UILabel *)titleLabelWithText:(NSString *)text;
- (UILabel *)subtitleLabelWithText:(NSString *)text;
- (UILabel *)sectionLabelWithText:(NSString *)text;
- (UILabel *)captionLabelWithText:(NSString *)text;
- (UIScrollView *)cardScrollView;

@end
