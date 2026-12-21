#import "IMWMessageDatabase.h"
#import "IMWAttributedBodyDecoder.h"
#import <sqlite3.h>

BOOL g_filterLikelyWordleEmojis = YES;

static BOOL IMWIsSquareEmoji(NSString *emoji) {
    static NSSet<NSString *> *squares;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        squares = [NSSet setWithArray:@[@"🟥", @"🟧", @"🟨", @"🟩", @"🟦", @"🟪", @"🟫",
                                       @"⬛", @"⬜", @"◼", @"◻", @"◾", @"◽", @"▪", @"▫",
                                       @"🔲", @"🔳"]];
    });
    NSString *base = [emoji stringByReplacingOccurrencesOfString:@"\uFE0F" withString:@""];
    return [squares containsObject:base];
}

@interface NSString (EMFEmojiExtras)
- (BOOL)_containsEmoji;
@end

static NSError *IMWError(NSInteger code, NSString *description) {
    return [NSError errorWithDomain:@"com.fiore.iMessageWrapped.database" code:code userInfo:@{NSLocalizedDescriptionKey: description}];
}

static NSString *NSStringForColumn(sqlite3_stmt *stmt, int column) {
    const char *text = (const char *)sqlite3_column_text(stmt, column);
    if (!text) return nil;
    return [NSString stringWithUTF8String:text];
}

@interface IMWEmojiCount ()
- (instancetype)initWithEmoji:(NSString *)emoji count:(NSUInteger)count;
@end

@implementation IMWEmojiCount
- (instancetype)initWithEmoji:(NSString *)emoji count:(NSUInteger)count {
    self = [super init];
    if (self) {
        _emoji = [emoji copy];
        _count = count;
    }
    return self;
}

@end

@interface IMWContactStreak ()
@property (nonatomic, copy, readwrite) NSString *contactName;
@property (nonatomic, strong, readwrite) IMWContactStats *contact;
@property (nonatomic, readwrite) NSUInteger days;
@property (nonatomic, strong, readwrite) NSDate *startDate;
@property (nonatomic, strong, readwrite) NSDate *endDate;
@end

@implementation IMWContactStreak
- (UIImage *)contactImage { return self.contact.contactImage; }
@end

#ifdef IMW_DEMO
static int IMWOpenDemoDatabase(sqlite3 **db) {
    int status = sqlite3_open(":memory:", db);
    if (status != SQLITE_OK) return status;

    // Generate three years of conversations using local dates and Apple's reference epoch.
    const char *sql =
        "CREATE TABLE chat(chat_identifier TEXT, style INTEGER DEFAULT 45);"
        "INSERT INTO chat(chat_identifier) VALUES "
        "('Alex Rivera'),('Sam Chen'),('Maya Brooks'),('Theo Park'),"
        "('Nina Patel'),('Jamie Reed'),('Kai Morgan'),('Ivy Kim'),"
        "('Leo Davis'),('Zoe Bell'),('Ari Shah'),('Noah Gray'),"
        "('Mia Ortiz'),('Finn Lee'),('Luca Rossi'),('Ada West');"
        "CREATE TABLE message(date INTEGER, is_from_me INTEGER, handle_id INTEGER, text TEXT);"
        "CREATE TEMP TABLE calendar AS WITH RECURSIVE days(d) AS ("
        "  SELECT date('now','localtime','start of year','-2 years')"
        "  UNION ALL SELECT date(d,'+1 day') FROM days WHERE d < date('now','localtime')"
        ") SELECT strftime('%s',d,'utc') - 978307200 + 43200 AS noon, "
        "       CAST(strftime('%j',d) AS INTEGER) AS day, CAST(strftime('%Y',d) AS INTEGER) AS year FROM days;"
        "WITH RECURSIVE slots(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM slots WHERE n < 32) "
        "INSERT INTO message "
        "SELECT noon + n * 60, "
        "       (n + day) % 5 < 2, c.rowid, "
        "       CASE (n + day / 5) % 11 WHEN 1 THEN '😂' WHEN 2 THEN '❤️' WHEN 3 THEN '😂🔥' "
        "                   WHEN 4 THEN '✨' WHEN 5 THEN '🥳❤️' ELSE 'Hey' END "
        "FROM calendar CROSS JOIN slots CROSS JOIN chat c "
        "WHERE (day + c.rowid) % (101 / c.rowid) <> 0 "
        "AND (c.rowid = 1 OR (day + c.rowid) % 3 <> 0) "
        "AND n * c.rowid <= 8 + (day / 7 + year * 5) % 25;"
        "CREATE TABLE chat_message_join AS SELECT rowid AS message_id, handle_id AS chat_id FROM message;"
        "CREATE INDEX by_message ON chat_message_join(message_id);";
    return sqlite3_exec(*db, sql, NULL, NULL, NULL);
}
#endif

@implementation IMWMessageDatabase {
    sqlite3 *_db;
    NSString *_messageSource;
    NSString *_messageSourceWithAttributedBody;
}

- (instancetype)initWithError:(NSError **)error {
    self = [super init];

    if (self) {
#ifdef IMW_DEMO
        int status = IMWOpenDemoDatabase(&_db);
        if (status != SQLITE_OK) {
            if (error) *error = IMWError(1001, @"Failed to create demo data.");
            return nil;
        }
#else
        int status = sqlite3_open_v2(SMS_DB_PATH, &_db, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, NULL);
        if (status != SQLITE_OK) {
            if (error) *error = IMWError(1001, @"Failed to open sms.db.");
            sqlite3_close(_db);

            return nil;
        }
#endif
        sqlite3_busy_timeout(_db, 3000);

        NSMutableSet<NSString *> *columns = [NSMutableSet set];
        if (![self _executeQuery:@"PRAGMA table_info(message)" bindings:nil rowHandler:^BOOL(sqlite3_stmt *stmt) {
            NSString *name = NSStringForColumn(stmt, 1);
            if (name) [columns addObject:[name lowercaseString]];
            return YES;
        } error:error]) return nil;

        _messageSource = [self _messageSourceForColumns:columns includeAttributedBody:NO];
        if ([columns containsObject:@"attributedbody"]) {
            _messageSourceWithAttributedBody = [self _messageSourceForColumns:columns includeAttributedBody:YES];
        }
    }

    return self;
}

- (void)dealloc {
    if (_db) sqlite3_close(_db);
}

- (IMWMessageStats)getMessageStatsForYear:(NSInteger)year error:(NSError **)error {
    NSArray<NSNumber *> *bounds = [self _boundsForYear:year error:error];
    if (!bounds) {
        if (error) *error = IMWError(1004, @"Invalid year bounds.");
        return (IMWMessageStats){0, 0, 0};
    }

    NSString *query = [NSString stringWithFormat:
        @"SELECT "
        "COUNT(CASE WHEN is_from_me = 1 THEN 1 END), COUNT(*) "
        "FROM (%@) WHERE seconds >= ?1 AND seconds < ?2",
        _messageSource];

    __block IMWMessageStats stats = {0, 0, 0};
    if (![self _executeQuery:query bindings:bounds rowHandler:^BOOL(sqlite3_stmt *stmt) {
        stats.sent = (NSUInteger)sqlite3_column_int64(stmt, 0);
        stats.total = (NSUInteger)sqlite3_column_int64(stmt, 1);
        stats.received = stats.total - stats.sent;
        return YES;
    } error:error]) {
        return (IMWMessageStats){0, 0, 0};
    }

    return stats;
}

- (NSArray<NSValue *> *)getMonthlyMessageStatsForYear:(NSInteger)year error:(NSError **)error {
    NSArray<NSNumber *> *yearBounds = [self _boundsForYear:year error:error];
    if (!yearBounds) return nil;

    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSDate *january = [NSDate dateWithTimeIntervalSinceReferenceDate:yearBounds[0].doubleValue];
    NSMutableArray<NSNumber *> *bounds = [NSMutableArray arrayWithObject:yearBounds[0]];
    NSMutableArray<NSString *> *months = [NSMutableArray arrayWithCapacity:12];
    for (NSInteger month = 0; month < 12; month++) {
        NSDate *nextMonth = [calendar dateByAddingUnit:NSCalendarUnitMonth value:month + 1 toDate:january options:0];
        [bounds addObject:@((sqlite3_int64)nextMonth.timeIntervalSinceReferenceDate)];
        [months addObject:[NSString stringWithFormat:@"(%ld, ?%ld, ?%ld)", (long)month, (long)month + 1, (long)month + 2]];
    }

    NSString *query = [NSString stringWithFormat:
        @"WITH months(month_index, start_seconds, end_seconds) AS (VALUES %@), messages AS (%@) "
         "SELECT COUNT(CASE WHEN messages.is_from_me = 1 THEN 1 END), COUNT(messages.is_from_me) "
         "FROM months LEFT JOIN messages ON messages.seconds >= months.start_seconds "
         "AND messages.seconds < months.end_seconds "
         "GROUP BY months.month_index ORDER BY months.month_index",
        [months componentsJoinedByString:@", "], _messageSource];

    NSMutableArray<NSValue *> *results = [NSMutableArray arrayWithCapacity:12];
    BOOL success = [self _executeQuery:query bindings:bounds rowHandler:^BOOL(sqlite3_stmt *stmt) {
        NSUInteger sent = (NSUInteger)sqlite3_column_int64(stmt, 0);
        NSUInteger total = (NSUInteger)sqlite3_column_int64(stmt, 1);
        IMWMessageStats stats = {sent, total - sent, total};
        [results addObject:[NSValue valueWithBytes:&stats objCType:@encode(IMWMessageStats)]];
        return YES;
    } error:error];
    return success ? [results copy] : nil;
}

- (NSArray<IMWContactStats *> *)getTopContactsForYear:(NSInteger)year limit:(NSUInteger)limit error:(NSError **)error {
    NSArray<NSNumber *> *bounds = [self _boundsForYear:year error:error];
    if (!bounds) {
        if (error) *error = IMWError(1004, @"Invalid year bounds.");
        return nil;
    }

    NSString *sql = [NSString stringWithFormat:
        @"%@, "
         "counts AS (SELECT contact, "
         "COUNT(CASE WHEN is_from_me = 1 THEN 1 END) AS sent, "
         "COUNT(CASE WHEN is_from_me = 0 THEN 1 END) AS received "
         "FROM interactions WHERE contact <> '' AND seconds >= ?1 AND seconds < ?2 GROUP BY contact) "
         "SELECT contact, sent, received FROM counts WHERE sent + received > 0 "
         "ORDER BY sent + received DESC, contact COLLATE BINARY ASC LIMIT ?3",
         [self _contactInteractionsCTE]];

    NSMutableArray<IMWContactStats *> *results = [NSMutableArray array];
    NSArray<NSNumber *> *bindings = @[bounds[0], bounds[1], @(limit)];
    if (![self _executeQuery:sql bindings:bindings rowHandler:^BOOL(sqlite3_stmt *stmt) {
        NSString *identifier = NSStringForColumn(stmt, 0);
        if (!identifier) return YES;

        NSUInteger sent = (NSUInteger)sqlite3_column_int64(stmt, 1);
        NSUInteger received = (NSUInteger)sqlite3_column_int64(stmt, 2);

        IMWMessageStats stats = {sent, received, sent + received};
        IMWContactStats *contactStats = [[IMWContactStats alloc] initWithIdentifier:identifier stats:stats];
        [results addObject:contactStats];
        return YES;
    } error:error]) {
        return nil;
    }

    return [results copy];
}

- (IMWContactStreak *)getLongestContactStreakForYear:(NSInteger)year error:(NSError **)error {
    NSArray<NSNumber *> *bounds = [self _boundsForYear:year error:error];
    if (!bounds) return nil;

    NSString *query = [NSString stringWithFormat:
        @"%@ SELECT DISTINCT contact, seconds FROM interactions "
         "WHERE contact <> '' AND seconds >= ?1 AND seconds < ?2 "
         "ORDER BY contact COLLATE BINARY, seconds",
        [self _contactInteractionsCTE]];
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    IMWContactStreak *best = [IMWContactStreak new];
    __block NSString *winner = nil;
    __block NSString *previousContact = nil;
    __block NSDate *previousDay = nil;
    __block NSDate *startDay = nil;
    __block NSUInteger days = 0;

    BOOL success = [self _executeQuery:query bindings:bounds rowHandler:^BOOL(sqlite3_stmt *stmt) {
        NSString *contact = NSStringForColumn(stmt, 0);
        if (!contact) return YES;

        NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:sqlite3_column_int64(stmt, 1)];
        NSDate *day = [calendar startOfDayForDate:date];
        BOOL sameContact = [contact isEqualToString:previousContact];
        if (sameContact && [day isEqualToDate:previousDay]) return YES;

        NSDate *nextDay = sameContact ? [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:previousDay options:0] : nil;
        if (nextDay && [calendar isDate:day inSameDayAsDate:nextDay]) {
            days++;
        } else {
            days = 1;
            startDay = day;
        }
        if (days > best.days) {
            winner = contact;
            best.days = days;
            best.startDate = startDay;
            best.endDate = day;
        }
        previousContact = contact;
        previousDay = day;
        return YES;
    } error:error];

    if (!success || !winner) return nil;

    NSDate *yearEnd = [NSDate dateWithTimeIntervalSinceReferenceDate:bounds[1].doubleValue];
    NSDate *dayAfterStreak = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:best.endDate options:0];
    if ([calendar isDate:dayAfterStreak inSameDayAsDate:yearEnd]) {
        NSString *continuationQuery = [NSString stringWithFormat:
            @"%@ SELECT DISTINCT seconds FROM interactions WHERE contact = ?1 AND seconds >= ?2 ORDER BY seconds",
            [self _contactInteractionsCTE]];
        __block NSDate *nextDay = [calendar startOfDayForDate:yearEnd];
        BOOL extended = [self _executeQuery:continuationQuery bindings:@[winner, bounds[1]] rowHandler:^BOOL(sqlite3_stmt *stmt) {
            if (!nextDay) return YES;

            NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:sqlite3_column_int64(stmt, 0)];
            NSDate *day = [calendar startOfDayForDate:date];
            if ([day isEqualToDate:best.endDate]) return YES;
            if (![calendar isDate:day inSameDayAsDate:nextDay]) {
                nextDay = nil;
                return YES;
            }

            best.days++;
            best.endDate = day;
            nextDay = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:day options:0];
            return YES;
        } error:error];
        if (!extended) return nil;
    }

    IMWContactStats *contact = [[IMWContactStats alloc] initWithIdentifier:winner stats:(IMWMessageStats){0}];
    best.contactName = contact.displayName.length ? contact.displayName : winner;
    best.contact = contact;
    return best;
}

- (NSNumber *)getLongestDailyStreakForContact:(NSString *)contactIdentifier error:(NSError **)error {
    if (contactIdentifier.length == 0) {
        if (error) *error = IMWError(1008, @"Expected a contact identifier.");
        return nil;
    }

    NSString *query = [NSString stringWithFormat:
        @"%@ SELECT DISTINCT seconds FROM interactions WHERE contact = ?1 ORDER BY seconds",
        [self _contactInteractionsCTE]];
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    __block NSDate *previousDay = nil;
    __block NSUInteger current = 0;
    __block NSUInteger longest = 0;
    BOOL success = [self _executeQuery:query bindings:@[contactIdentifier] rowHandler:^BOOL(sqlite3_stmt *stmt) {
        NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:sqlite3_column_int64(stmt, 0)];
        NSDate *day = [calendar startOfDayForDate:date];
        if ([day isEqualToDate:previousDay]) return YES;

        NSDate *nextDay = previousDay ? [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:previousDay options:0] : nil;
        current = nextDay && [calendar isDate:day inSameDayAsDate:nextDay] ? current + 1 : 1;
        longest = MAX(longest, current);
        previousDay = day;
        return YES;
    } error:error];
    return success ? @(longest) : nil;
}

- (NSString *)_messageSourceForColumns:(NSSet<NSString *> *)columns includeAttributedBody:(BOOL)includeAttributedBody {
    NSMutableString *source = [NSMutableString stringWithString:@"SELECT rowid AS message_id, is_from_me, handle_id, text"];
    if (includeAttributedBody) [source appendString:@", attributedBody"];
    [source appendString:
        @", CASE WHEN date >= 1000000000000 THEN date / 1000000000 ELSE date END AS seconds "
         "FROM message WHERE date > 0 AND is_from_me IN (0,1)"];
    if ([columns containsObject:@"associated_message_type"]) {
        [source appendString:@" AND COALESCE(associated_message_type, 0) = 0"];
    }
    if ([columns containsObject:@"item_type"]) {
        [source appendString:@" AND COALESCE(item_type, 0) = 0"];
    }
    // exclude (what seems to be) imessage business accounts from results
    [source appendString:
        @" AND NOT EXISTS (SELECT 1 FROM chat_message_join cm JOIN chat c ON c.rowid = cm.chat_id "
         "WHERE cm.message_id = message.rowid AND c.chat_identifier LIKE 'urn:biz:%')"];
    return source;
}

- (NSString *)_contactInteractionsCTE {
    return [NSString stringWithFormat:
        @"WITH messages AS (%@), interactions AS ("
         "SELECT DISTINCT m.message_id, m.seconds, m.is_from_me, c.chat_identifier AS contact "
         "FROM messages m JOIN chat_message_join cm ON cm.message_id = m.message_id "
         "JOIN chat c ON c.rowid = cm.chat_id WHERE c.style = 45)",
         _messageSource];
}

- (NSArray<IMWEmojiCount *> *)getTopEmojiCountsForYear:(NSInteger)year limit:(NSUInteger)limit error:(NSError **)error {
    return [self getTopEmojiCountsForYear:year limit:limit total:NULL error:error];
}

- (NSArray<IMWEmojiCount *> *)getTopEmojiCountsForYear:(NSInteger)year limit:(NSUInteger)limit total:(NSUInteger *)total error:(NSError **)error {
    NSArray<NSNumber *> *bounds = [self _boundsForYear:year error:error];
    if (!bounds) {
        return nil;
    }

    if (limit == 0 && !total) return @[];

    BOOL includeAttributedBody = _messageSourceWithAttributedBody != nil;
    NSString *source = includeAttributedBody ? _messageSourceWithAttributedBody : _messageSource;
    NSString *query = [NSString stringWithFormat:
        @"SELECT text%@ FROM (%@) "
         "WHERE is_from_me = 1 AND seconds >= ?1 AND seconds < ?2",
        includeAttributedBody ? @", attributedBody" : @"", source];
    NSMutableDictionary<NSString *, NSNumber *> *emojiCounts = [NSMutableDictionary dictionary];

    __block NSUInteger totalCount = 0;
    BOOL success = [self _executeQuery:query bindings:bounds rowHandler:^BOOL(sqlite3_stmt *stmt) {
        NSString *text = NSStringForColumn(stmt, 0);
        if (text.length == 0 && includeAttributedBody) {
            const void *blob = sqlite3_column_blob(stmt, 1);
            int blobLength = sqlite3_column_bytes(stmt, 1);
            if (blob && blobLength > 0) {
                NSData *body = [NSData dataWithBytes:blob length:(NSUInteger)blobLength];
                text = [IMWAttributedBodyDecoder textFromAttributedBody:body];
            }
        }
        if (!text) return YES;

        [text enumerateSubstringsInRange:NSMakeRange(0, text.length) options:NSStringEnumerationByComposedCharacterSequences usingBlock:^(NSString *substring, NSRange substringRange, NSRange enclosingRange, BOOL *stop) {
            if (![substring respondsToSelector:@selector(_containsEmoji)]) {
                return;
            }

            if ([substring _containsEmoji]) {
                totalCount++;
                if (limit == 0 || (g_filterLikelyWordleEmojis && IMWIsSquareEmoji(substring))) return;
                NSNumber *count = emojiCounts[substring];
                emojiCounts[substring] = @([count integerValue] + 1);
            }
        }];
        return YES;
    } error:error];

    if (!success) return nil;
    if (total) *total = totalCount;

    NSArray<NSString *> *rankedEmojis = [emojiCounts.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *left, NSString *right) {
        NSComparisonResult order = [emojiCounts[right] compare:emojiCounts[left]];
        return order == NSOrderedSame ? [left compare:right options:NSLiteralSearch] : order;
    }];
    NSUInteger resultCount = MIN(limit, rankedEmojis.count);
    NSMutableArray<IMWEmojiCount *> *topCounts = [NSMutableArray arrayWithCapacity:resultCount];
    for (NSUInteger index = 0; index < resultCount; index++) {
        NSString *emoji = rankedEmojis[index];
        [topCounts addObject:[[IMWEmojiCount alloc] initWithEmoji:emoji count:emojiCounts[emoji].unsignedIntegerValue]];
    }
    return [topCounts copy];
}

- (NSArray<NSNumber *> *)getAvailableYearsWithError:(NSError **)error {
    NSString *query = [NSString stringWithFormat:
        @"SELECT DISTINCT CAST(strftime('%%Y', seconds + 978307200, 'unixepoch', 'localtime') AS INTEGER) AS year "
         "FROM (%@) ORDER BY year DESC",
        _messageSource];
    NSMutableArray<NSNumber *> *years = [NSMutableArray array];
    BOOL success = [self _executeQuery:query bindings:nil rowHandler:^BOOL(sqlite3_stmt *stmt) {
        sqlite3_int64 year = sqlite3_column_int64(stmt, 0);
        if (year >= 2001 && year <= 9999) [years addObject:@(year)];
        return YES;
    } error:error];
    return success ? [years copy] : nil;
}

- (NSArray<NSNumber *> *)_boundsForYear:(NSInteger)year error:(NSError **)error {
    if (year < 2001 || year > 9999) {
        if (error) *error = IMWError(1003, @"Year must be between 2001 and 9999.");
        return nil;
    }

    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = [NSTimeZone localTimeZone];

    NSDateComponents *parts = [[NSDateComponents alloc] init];
    parts.year = year;
    parts.month = 1;
    parts.day = 1;

    NSDate *startDate = [calendar dateFromComponents:parts];
    NSDate *endDate = [calendar dateByAddingUnit:NSCalendarUnitYear value:1 toDate:startDate options:0];

    sqlite3_int64 lowerBound = (sqlite3_int64)[startDate timeIntervalSinceReferenceDate];
    sqlite3_int64 upperBound = (sqlite3_int64)[endDate timeIntervalSinceReferenceDate];

    return @[@(lowerBound), @(upperBound)];
}

- (BOOL)_executeQuery:(NSString *)query bindings:(NSArray *)bindings rowHandler:(BOOL (^)(sqlite3_stmt *stmt))rowHandler error:(NSError **)error {
    @synchronized (self) {
        sqlite3_stmt *stmt = NULL;
        BOOL stopped = NO;
        int status = sqlite3_prepare_v2(_db, [query UTF8String], -1, &stmt, NULL);
        if (status == SQLITE_OK) {
            for (NSUInteger i = 0; i < [bindings count] && status == SQLITE_OK; i++) {
                id value = bindings[i];
                int index = (int)(i + 1);
                if ([value isKindOfClass:NSString.class]) {
                    status = sqlite3_bind_text(stmt, index, [value UTF8String], -1, SQLITE_TRANSIENT);
                } else {
                    status = sqlite3_bind_int64(stmt, index, [value longLongValue]);
                }
            }

            if (status == SQLITE_OK) {
                while ((status = sqlite3_step(stmt)) == SQLITE_ROW) {
                    if (rowHandler && !rowHandler(stmt)) {
                        stopped = YES;
                        break;
                    }
                }
            }
        }

        if (!stopped && status != SQLITE_DONE) {
            if (error) {
                const char *msg = sqlite3_errmsg(_db);
                *error = IMWError(1002, [NSString stringWithUTF8String:msg]);
            }
        }
        sqlite3_finalize(stmt);
        return !stopped && status == SQLITE_DONE;
    }
}

@end
