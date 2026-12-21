#import <Foundation/Foundation.h>
#import "Database/IMWMessageDatabase.h"

@interface IMWDatabaseSnapshot : NSObject
@property (nonatomic, readonly) NSInteger year;
@property (nonatomic, readonly) IMWMessageStats messageStats;
@property (nonatomic, copy, readonly) NSArray<NSNumber *> *yearlySentCounts; // Selected year first, then up to two earlier years.
@property (nonatomic, copy, readonly) NSArray<NSValue *> *monthlyMessageStats;
@property (nonatomic, copy, readonly) NSArray<IMWContactStats *> *topContacts;
@property (nonatomic, copy, readonly) NSArray<IMWEmojiCount *> *topEmoji;
@property (nonatomic, readonly) NSUInteger totalEmojiSent;
@property (nonatomic, strong, readonly) IMWContactStreak *longestContactStreak;
+ (NSInteger)currentYear;
+ (NSArray<NSNumber *> *)availableYearsWithError:(NSError **)error;
+ (BOOL)isWithinFirstWeekOfJanuary;
+ (BOOL)isWithinWrappedSeason;
+ (NSInteger)wrappedSeasonYear;
+ (instancetype)snapshotForYear:(NSInteger)year error:(NSError **)error;
// if the snapshot's year is the current year
- (BOOL)isInProgress;
@end