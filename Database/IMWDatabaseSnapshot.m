#import "IMWDatabaseSnapshot.h"
#import "IMWMessageDatabase.h"

@implementation IMWDatabaseSnapshot

+ (NSInteger)effectiveCurrentYear {
    NSDate *now = [NSDate date];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSInteger year = [calendar component:NSCalendarUnitYear fromDate:now];
    NSInteger month = [calendar component:NSCalendarUnitMonth fromDate:now];
    if (month == 12) return year;

    return year - 1;
}

+ (instancetype)snapshotForYear:(NSInteger)year error:(NSError **)error {
    NSError *local = nil;
    
    IMWMessageDatabase *db = [[IMWMessageDatabase alloc] initWithError:&local];
    IMWMessageStats stats = {0};
    NSArray *contacts = nil, *emoji = nil;

    NSArray<NSValue *> *months = [db getMonthlyMessageStatsForYear:year error:&local];
    for (NSValue *value in months) {
        IMWMessageStats month;
        [value getValue:&month size:sizeof(month)];
        stats.sent += month.sent;
        stats.received += month.received;
        stats.total += month.total;
    }
    if (months) contacts = [db getTopContactsForYear:year limit:5 error:&local];
    NSUInteger totalEmojiSent = 0;
    if (contacts) emoji = [db getTopEmojiCountsForYear:year limit:5 total:&totalEmojiSent error:&local];

    if (!emoji) {
        if (error) *error = local;
        return nil;
    }

    IMWContactStreak *streak = [db getLongestContactStreakForYear:year error:&local];
    if (local) {
        if (error) *error = local;
        return nil;
    }

    IMWDatabaseSnapshot *snapshot = [self new];
    snapshot->_year = year;
    snapshot->_messageStats = stats;
    snapshot->_monthlyMessageStats = [months copy];
    snapshot->_topContacts = [contacts copy];
    snapshot->_topEmoji = [emoji copy];
    snapshot->_totalEmojiSent = totalEmojiSent;
    snapshot->_longestContactStreak = streak;
    return snapshot;
}

@end