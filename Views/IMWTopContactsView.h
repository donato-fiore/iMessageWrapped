#import <UIKit/UIKit.h>

@class IMWContactStats;

@interface IMWTopContactsView : UIView

- (instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts;

- (void)startCounting;

@end
