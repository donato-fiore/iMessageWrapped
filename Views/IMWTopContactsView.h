#import "IMWPageView.h"

@class IMWContactStats;

@interface IMWTopContactsView : IMWPageView

- (instancetype)initWithContacts:(NSArray<IMWContactStats *> *)contacts;

@end
