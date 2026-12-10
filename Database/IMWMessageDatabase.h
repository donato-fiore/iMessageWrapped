#import <Foundation/Foundation.h>
#import "model/Structs.h"
#import "model/IMWContactStats.h"

#define SMS_DB_PATH "/var/mobile/Library/SMS/sms.db"

// Remove square emojis (used by Wordle) from the favorites ranking. They still count toward totals
FOUNDATION_EXPORT BOOL g_filterLikelyWordleEmojis;

@interface IMWEmojiCount : NSObject
@property (nonatomic, copy, readonly) NSString *emoji;
@property (nonatomic, readonly) NSUInteger count;
@end

@interface IMWContactStreak : NSObject
@property (nonatomic, copy, readonly) NSString *contactName;
@property (nonatomic, strong, readonly) UIImage *contactImage;
@property (nonatomic, readonly) NSUInteger days;
@property (nonatomic, strong, readonly) NSDate *startDate;
@property (nonatomic, strong, readonly) NSDate *endDate;
@end

@interface IMWMessageDatabase : NSObject

- (instancetype)initWithError:(NSError **)error;

- (IMWMessageStats)getMessageStatsForYear:(NSInteger)year
                                    error:(NSError **)error;

// Returns 12 boxed IMWMessageStats values, from January (0) to December (11).
- (NSArray<NSValue *> *)getMonthlyMessageStatsForYear:(NSInteger)year error:(NSError **)error;

- (NSArray<IMWContactStats *> *)getTopContactsForYear:(NSInteger)year
                                    limit:(NSUInteger)limit
                                    error:(NSError **)error;

// Ranks streaks within the year, then extends the winner past year-end if it continues.
// Returns nil when the year has no contact activity or the query fails.
- (IMWContactStreak *)getLongestContactStreakForYear:(NSInteger)year error:(NSError **)error;

// Returns the longest streak across all available history, or zero for no messages.
- (NSNumber *)getLongestDailyStreakForContact:(NSString *)contactIdentifier error:(NSError **)error;

- (NSArray<IMWEmojiCount *> *)getTopEmojiCountsForYear:(NSInteger)year
                                              limit:(NSUInteger)limit
                                              error:(NSError **)error;

// The total includes all detected outgoing emoji before the favorites filter.
- (NSArray<IMWEmojiCount *> *)getTopEmojiCountsForYear:(NSInteger)year
                                              limit:(NSUInteger)limit
                                              total:(NSUInteger *)total
                                              error:(NSError **)error;

@end
