#import "IMWDatabaseSnapshot.h"

@implementation IMWDatabaseSnapshot
+ (NSInteger)currentYear {
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    return [calendar component:NSCalendarUnitYear fromDate:[NSDate date]];
}

+ (NSArray<NSNumber *> *)availableYearsWithError:(NSError **)error {
    NSError *local = nil;
    IMWMessageDatabase *db = [[IMWMessageDatabase alloc] initWithError:&local];
    if (!db) {
        if (error) *error = local;
        return nil;
    }
    return [db getAvailableYearsWithError:error];
}

+ (BOOL)isWithinFirstWeekOfJanuary {
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSDateComponents *components = [calendar components:NSCalendarUnitMonth | NSCalendarUnitDay fromDate:[NSDate date]];
    return components.month == 1 && components.day <= 7;
}

+ (BOOL)isWithinWrappedSeason {
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSDateComponents *components = [calendar components:NSCalendarUnitMonth | NSCalendarUnitDay fromDate:[NSDate date]];
    return components.month == 12 || (components.month == 1 && components.day <= 7);
}

+ (NSInteger)wrappedSeasonYear {
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSDateComponents *components = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth fromDate:[NSDate date]];
    return components.month == 1 ? components.year - 1 : components.year;
}

- (BOOL)isInProgress {
    return self.year == [[self class] currentYear];
}

+ (instancetype)snapshotForYear:(NSInteger)year error:(NSError **)error {
    NSError *local = nil;

    IMWMessageDatabase *db = [[IMWMessageDatabase alloc] initWithError:&local];
    IMWMessageStats stats = {0};
    NSArray<IMWContactStats *> *contacts = nil;
    NSArray<IMWEmojiCount *> *emoji = nil;

    NSArray<NSValue *> *months = [db getMonthlyMessageStatsForYear:year error:&local];
    for (NSValue *value in months) {
        IMWMessageStats month;
        [value getValue:&month size:sizeof(month)];
        stats.sent += month.sent;
        stats.received += month.received;
        stats.total += month.total;
    }

    if (months) contacts = [db getTopContactsForYear:year limit:16 error:&local];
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

    NSMutableArray<NSNumber *> *counts = [NSMutableArray arrayWithObject:@(stats.sent)];
    for (NSInteger prior = year - 1; prior >= MAX(2001, year - 2); prior--) {
        IMWMessageStats previous = [db getMessageStatsForYear:prior error:&local];
        if (local) {
            if (error) *error = local;
            return nil;
        }
        [counts addObject:@(previous.sent)];
    }

    IMWDatabaseSnapshot *snapshot = [self new];
    snapshot->_year = year;
    snapshot->_yearlySentCounts = [counts copy];
    snapshot->_messageStats = stats;
    snapshot->_monthlyMessageStats = [months copy];
    snapshot->_topContacts = [contacts copy];
    snapshot->_topEmoji = [emoji copy];
    snapshot->_totalEmojiSent = totalEmojiSent;
    snapshot->_longestContactStreak = streak;
    return snapshot;
}

@end