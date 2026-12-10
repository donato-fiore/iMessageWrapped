#import <UIKit/UIKit.h>
#import "../Database/IMWDatabaseSnapshot.h"

@interface IMWContainerViewController : UIViewController

@property (nonatomic, strong) IMWDatabaseSnapshot *snapshot;

@end