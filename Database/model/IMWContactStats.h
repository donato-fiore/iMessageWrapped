#import <UIKit/UIKit.h>
#import <Contacts/Contacts.h>

#import "Structs.h"

@interface IMWContactStats : NSObject

@property (nonatomic, copy, readonly) NSString *contactIdentifier;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, strong, readonly) UIImage *contactImage;
@property (nonatomic, readonly) IMWMessageStats messageStats;

- (instancetype)initWithIdentifier:(NSString *)identifier
                             stats:(IMWMessageStats)stats;

@end
